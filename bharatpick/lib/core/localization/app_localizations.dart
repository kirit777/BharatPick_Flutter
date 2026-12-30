import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/locale_provider.dart';
import 'translations_part1.dart';
import 'translations_part2.dart';

class AppLocalizations {
  AppLocalizations._();

  static final Map<String, Map<String, String>> _all = {
    ...translationsPart1,
    ...translationsPart2,
  };

  static String translate(String langCode, String key) {
    final map = _all[langCode];
    if (map != null && map.containsKey(key)) {
      return map[key]!;
    }
    return _all['en']?[key] ?? key;
  }
}

extension LocalizationContext on BuildContext {
  String tr(String key) {
    final code = watch<LocaleProvider>().languageCode;
    return AppLocalizations.translate(code, key);
  }

  String trRead(String key) {
    final code = read<LocaleProvider>().languageCode;
    return AppLocalizations.translate(code, key);
  }
}
