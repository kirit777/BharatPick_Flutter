class AppLanguage {
  final String code;
  final String englishName;
  final String nativeName;

  const AppLanguage({
    required this.code,
    required this.englishName,
    required this.nativeName,
  });
}

class SupportedLanguages {
  SupportedLanguages._();

  static const List<AppLanguage> all = [
    AppLanguage(code: 'en', englishName: 'English', nativeName: 'English'),
    AppLanguage(code: 'hi', englishName: 'Hindi', nativeName: 'हिन्दी'),
    AppLanguage(code: 'gu', englishName: 'Gujarati', nativeName: 'ગુજરાતી'),
    AppLanguage(code: 'te', englishName: 'Telugu', nativeName: 'తెలుగు'),
    AppLanguage(code: 'ta', englishName: 'Tamil', nativeName: 'தமிழ்'),
    AppLanguage(code: 'kn', englishName: 'Kannada', nativeName: 'ಕನ್ನಡ'),
    AppLanguage(code: 'ml', englishName: 'Malayalam', nativeName: 'മലയാളം'),
    AppLanguage(code: 'mr', englishName: 'Marathi', nativeName: 'मराठी'),
    AppLanguage(code: 'bn', englishName: 'Bengali', nativeName: 'বাংলা'),
    AppLanguage(code: 'as', englishName: 'Assamese', nativeName: 'অসমীয়া'),
    AppLanguage(code: 'or', englishName: 'Odia', nativeName: 'ଓଡ଼ିଆ'),
    AppLanguage(code: 'pa', englishName: 'Punjabi', nativeName: 'ਪੰਜਾਬੀ'),
    AppLanguage(code: 'ne', englishName: 'Nepali', nativeName: 'नेपाली'),
    AppLanguage(code: 'mni', englishName: 'Meitei (Manipuri)', nativeName: 'ꯃꯩꯇꯩꯂꯣꯟ'),
    AppLanguage(code: 'lus', englishName: 'Mizo', nativeName: 'Mizo ṭawng'),
  ];

  static AppLanguage byCode(String code) {
    return all.firstWhere(
      (lang) => lang.code == code,
      orElse: () => all.first,
    );
  }
}
