import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/i18n.dart';
import '../../core/session.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _update(WidgetRef ref, Map<String, Object> fields) async {
    final me = await ref.read(apiProvider).updateProfileFields(fields);
    ref.read(sessionProvider.notifier).setMe(me);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(tProvider);
    final lang = ref.watch(localeProvider);
    final mode = ref.watch(themeModeProvider);
    final p = ref.watch(sessionProvider).valueOrNull?.profile;

    return ListView(padding: const EdgeInsets.all(20), children: [
      Text(t('settings.title'), style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 20),
      Text(t('settings.language'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<String>(
        segments: const [ButtonSegment(value: 'en', label: Text('English')), ButtonSegment(value: 'bn', label: Text('বাংলা'))],
        selected: {lang},
        onSelectionChanged: (s) {
          ref.read(localeProvider.notifier).set(s.first);
          _update(ref, {'language': s.first});
        },
      ),
      const SizedBox(height: 20),
      Text(t('settings.theme'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      SegmentedButton<ThemeMode>(
        segments: [
          ButtonSegment(value: ThemeMode.light, label: Text(t('settings.light'))),
          ButtonSegment(value: ThemeMode.dark, label: Text(t('settings.dark'))),
          ButtonSegment(value: ThemeMode.system, label: Text(t('settings.system'))),
        ],
        selected: {mode},
        onSelectionChanged: (s) => ref.read(themeModeProvider.notifier).set(s.first),
      ),
      const SizedBox(height: 20),
      Text(t('settings.consent'), style: Theme.of(context).textTheme.titleMedium),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t('onboarding.consentVoice')),
        value: p?.consentStoreVoice ?? false,
        onChanged: (v) => _update(ref, {'consentStoreVoice': v}),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t('onboarding.consentCounselor')),
        value: p?.consentShareCounsel ?? false,
        onChanged: (v) => _update(ref, {'consentShareCounsel': v}),
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(t('onboarding.consentAnalytics')),
        value: p?.consentAnalytics ?? false,
        onChanged: (v) => _update(ref, {'consentAnalytics': v}),
      ),
      const SizedBox(height: 16),
      const Disclaimer(),
      const SizedBox(height: 24),
      OutlinedButton(
        style: OutlinedButton.styleFrom(foregroundColor: MpColors.rose),
        onPressed: () => ref.read(sessionProvider.notifier).signOut(),
        child: Text(t('common.signOut')),
      ),
    ]);
  }
}
