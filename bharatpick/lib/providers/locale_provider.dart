import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/localization/supported_languages.dart';

class LocaleProvider extends ChangeNotifier {
  static const String _prefKey = 'bharatpick_language_code';
  String _languageCode = 'en';

  String get languageCode => _languageCode;
  AppLanguage get currentLanguage => SupportedLanguages.byCode(_languageCode);

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKey);
    if (saved != null && SupportedLanguages.all.any((l) => l.code == saved)) {
      _languageCode = saved;
      notifyListeners();
    }
  }

  Future<void> setLanguage(String code) async {
    if (_languageCode == code) return;
    _languageCode = code;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKey, code);
  }
}
