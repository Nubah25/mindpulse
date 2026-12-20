import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Strings come from the same en.json / bn.json files as the web portal
/// (synced into assets/i18n by `npm run sync:i18n`), so both clients say the same thing.
class I18n {
  I18n._(this._tables);
  final Map<String, Map<String, dynamic>> _tables;

  static Future<I18n> load() async {
    final tables = <String, Map<String, dynamic>>{};
    for (final lang in const ['en', 'bn']) {
      tables[lang] = jsonDecode(await rootBundle.loadString('assets/i18n/$lang.json')) as Map<String, dynamic>;
    }
    return I18n._(tables);
  }

  /// For tests.
  factory I18n.fromTables(Map<String, Map<String, dynamic>> tables) => I18n._(tables);

  String lookup(String lang, String key, [Map<String, Object?> params = const {}]) {
    String? find(String l, [String? k]) {
      dynamic node = _tables[l];
      for (final part in (k ?? key).split('.')) {
        if (node is Map<String, dynamic>) {
          node = node[part];
        } else {
          return null;
        }
      }
      return node is String ? node : null;
    }

    // Plurals as on the web (i18next): with a numeric `count`, `key_one` / `key_other` (Bangla: 0 and 1 are "one").
    final count = params['count'];
    String? plural(String l) {
      if (count is! num) return null;
      final one = count == 1 || (l == 'bn' && count == 0);
      return find(l, one ? '${key}_one' : '${key}_other') ?? find(l, '${key}_other');
    }

    var s = find(lang) ?? plural(lang) ?? find('en') ?? plural('en') ?? key;
    params.forEach((k, v) => s = s.replaceAll('{{$k}}', '$v'));
    return s;
  }
}

final i18nProvider = Provider<I18n>((_) => throw UnimplementedError('Override in main()'));
final prefsProvider = Provider<SharedPreferences>((_) => throw UnimplementedError('Override in main()'));

class LocaleNotifier extends Notifier<String> {
  @override
  String build() => ref.read(prefsProvider).getString('mp.lang') ?? 'en';

  void set(String lang) {
    state = lang;
    ref.read(prefsProvider).setString('mp.lang', lang);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, String>(LocaleNotifier.new);

typedef Translate = String Function(String key, [Map<String, Object?> params]);

/// `final t = ref.watch(tProvider); t('auth.signIn')`
final tProvider = Provider<Translate>((ref) {
  final i18n = ref.watch(i18nProvider);
  final lang = ref.watch(localeProvider);
  return (key, [params = const {}]) => i18n.lookup(lang, key, params);
});
