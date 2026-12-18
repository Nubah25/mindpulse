import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/dial.dart';
import '../../../core/i18n.dart';
import '../../../core/session.dart';
import '../../../core/theme.dart';
import '../../../core/widgets.dart';

/// Where the last helpline list that loaded is kept, so the sheet is never empty offline.
const helplinesCacheKey = 'mp.helplines';

/// One helpline as the sheet shows it.
class HelplineEntry {
  const HelplineEntry(this.name, this.phone, this.hours);
  final String name, phone, hours;
  Map<String, String> toJson() => {'name': name, 'phone': phone, 'hours': hours};
}

/// If nothing has ever loaded: Bangladesh's national emergency number.
const defaultHelplines = [HelplineEntry('National Emergency Service', '999', '24/7')];

class _SheetData {
  const _SheetData(this.helplines, this.contactName, this.contactPhone, {this.offline = false});
  final List<HelplineEntry> helplines;
  final String? contactName, contactPhone;
  final bool offline;
}

/// The helplines from the admin crisis settings, plus the person's trusted contact (fresh each time the sheet opens).
final _helplineSheetProvider = FutureProvider.autoDispose<_SheetData>((ref) async {
  final prefs = ref.read(prefsProvider);
  try {
    final s = (await ref.read(apiProvider).support.getEmergencySupport())!;
    final list = [for (final h in s.helplines) HelplineEntry(h.name, h.phone, h.hours)];
    if (list.isNotEmpty) await prefs.setString(helplinesCacheKey, jsonEncode([for (final h in list) h.toJson()]));
    final c = s.emergencyContacts.isEmpty ? null : s.emergencyContacts.first;
    return _SheetData(list.isEmpty ? defaultHelplines : list, c?.name, c?.phone);
  } catch (_) {
    // Offline or the server is down: the last list seen, or the national emergency number — never an empty sheet.
    List<HelplineEntry> saved = const [];
    try {
      saved = [
        for (final m in (jsonDecode(prefs.getString(helplinesCacheKey) ?? '[]') as List).cast<Map<String, dynamic>>())
          HelplineEntry(m['name'] as String, m['phone'] as String, m['hours'] as String),
      ];
    } catch (_) {}
    return _SheetData(saved.isEmpty ? defaultHelplines : saved, null, null, offline: true);
  }
});

/// "Talk to a Helpline": a bottom sheet with rounded top corners, a drag handle, a kind line, helpline cards
/// with Call buttons, the trusted contact and a way to the full Emergency Support screen.
Future<void> showHelplineSheet(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true, // this sheet is itself a support surface, so it may sit over the top bar
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (_) => const HelplineSheet(),
    );

class HelplineSheet extends ConsumerWidget {
  const HelplineSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final data = ref.watch(_helplineSheetProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = Theme.of(context).textTheme;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      child: ListView(shrinkWrap: true, padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + sheetBottomInset(context)), children: [
        Row(children: [
          Expanded(child: Semantics(header: true, child: Text(t('chat.helplines.title'), style: text.titleLarge?.copyWith(fontWeight: FontWeight.w600)))),
          IconButton(tooltip: t('chat.helplines.close'), onPressed: () => Navigator.of(context).pop(), icon: const Icon(Icons.close)),
        ]),
        Text(t('chat.helplines.body'), style: text.bodyLarge),
        const SizedBox(height: 16),
        ...data.when(
          loading: () => const [Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))],
          error: (_, __) => const <Widget>[], // never happens: the provider always falls back
          data: (d) => [
            if (d.offline) Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(t('chat.helplines.offline'), style: text.bodySmall)),
            for (final h in d.helplines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: dark ? MpColors.helplineTintDark : MpColors.helplineTint,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                    child: Row(children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(h.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                          const SizedBox(height: 2),
                          Text('${h.phone} · ${h.hours}', style: text.bodyMedium),
                        ]),
                      ),
                      const SizedBox(width: 8),
                      Semantics(
                        container: true, // its own TalkBack item, not merged into the card
                        button: true,
                        label: t('chat.helplines.callAria', {'name': h.name}),
                        excludeSemantics: true,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(minimumSize: const Size(48, 48), padding: const EdgeInsets.symmetric(horizontal: 16)),
                          onPressed: () => dial(context, h.phone),
                          icon: const Icon(Icons.call, size: 18),
                          label: Text(t('chat.helplines.call')),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            const SizedBox(height: 8),
            if (d.contactPhone != null)
              FilledButton.icon(
                onPressed: () => dial(context, d.contactPhone!),
                icon: const Icon(Icons.favorite_border),
                label: Text(t('emergency.callTrusted', {'name': d.contactName ?? ''}), textAlign: TextAlign.center),
              ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () {
                final router = GoRouter.of(context); // the sheet's context is gone once it closes
                Navigator.of(context).pop();
                router.push('/support');
              },
              child: Text(t('chat.helplines.openSupport')),
            ),
          ],
        ),
      ]),
    );
  }
}
