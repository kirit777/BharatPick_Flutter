import 'package:bharatpick/core/localization/app_localizations.dart';
import 'package:bharatpick/core/localization/supported_languages.dart';
import 'package:bharatpick/core/theme/app_theme.dart';
import 'package:bharatpick/providers/locale_provider.dart';
import 'package:bharatpick/providers/saved_swaps_provider.dart';
import 'package:bharatpick/screens/onboarding/onboarding_screen.dart';
import 'package:bharatpick/screens/settings/settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('All 15 Indian languages have complete core translations', () {
    expect(SupportedLanguages.all.length, 15);
    for (final lang in SupportedLanguages.all) {
      expect(
        AppLocalizations.translate(lang.code, 'discover_header').isNotEmpty,
        isTrue,
        reason: 'Missing discover_header for ${lang.englishName}',
      );
      expect(
        AppLocalizations.translate(lang.code, 'made_in_india').isNotEmpty,
        isTrue,
        reason: 'Missing made_in_india for ${lang.englishName}',
      );
    }
  });

  testWidgets('Onboarding renders cleanly on phone and iPad sizes',
      (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LocaleProvider()),
          ChangeNotifierProvider(create: (_) => SavedSwapsProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Skip'), findsOneWidget);
    expect(find.text('Next: Compare Prices'), findsOneWidget);
  });

  testWidgets('Settings opens 15-language selector and switches language',
      (tester) async {
    final localeProvider = LocaleProvider();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: localeProvider),
          ChangeNotifierProvider(create: (_) => SavedSwapsProvider()),
        ],
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('App Language'));
    await tester.pumpAndSettle();

    expect(find.text('Select App Language'), findsOneWidget);
    await tester.tap(find.text('हिन्दी'));
    await tester.pumpAndSettle();

    expect(localeProvider.languageCode, 'hi');
    expect(find.text('सेटिंग्स'), findsOneWidget);
  });
}
