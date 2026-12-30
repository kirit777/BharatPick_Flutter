import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'models/product_model.dart';
import 'providers/locale_provider.dart';
import 'providers/product_provider.dart';
import 'providers/saved_swaps_provider.dart';
import 'screens/alternatives/indian_alternatives_screen.dart';
import 'screens/comparison/comparison_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/saved/saved_swaps_screen.dart';
import 'screens/scanner/check_origin_screen.dart';
import 'screens/settings/settings_screen.dart';
import 'screens/shell/main_shell.dart';
import 'screens/splash/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );

  final localeProvider = LocaleProvider();
  final savedSwapsProvider = SavedSwapsProvider();

  await Future.wait([
    localeProvider.load(),
    savedSwapsProvider.load(),
  ]);

  runApp(
    BharatPickApp(
      localeProvider: localeProvider,
      savedSwapsProvider: savedSwapsProvider,
    ),
  );
}

class BharatPickApp extends StatelessWidget {
  final LocaleProvider? localeProvider;
  final SavedSwapsProvider? savedSwapsProvider;

  const BharatPickApp({
    super.key,
    this.localeProvider,
    this.savedSwapsProvider,
  });

  Route<dynamic> _animatedRoute(Widget page, RouteSettings settings) {
    return PageRouteBuilder<dynamic>(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 300),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<LocaleProvider>.value(
          value: localeProvider ?? LocaleProvider(),
        ),
        ChangeNotifierProvider<SavedSwapsProvider>.value(
          value: savedSwapsProvider ?? SavedSwapsProvider(),
        ),
        ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider(),
        ),
      ],
      child: MaterialApp(
        title: 'BharatPick',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        initialRoute: AppRoutes.splash,
        onGenerateRoute: (settings) {
          switch (settings.name) {
            case AppRoutes.splash:
              return _animatedRoute(const SplashScreen(), settings);
            case AppRoutes.onboarding:
              return _animatedRoute(const OnboardingScreen(), settings);
            case AppRoutes.home:
              return _animatedRoute(
                MainShell(
                  scanTabBuilder: (mode) => CheckOriginScreen(
                    initialMode: mode,
                    showBackButton: false,
                  ),
                ),
                settings,
              );
            case AppRoutes.scanner:
              final mode = settings.arguments is int
                  ? settings.arguments as int
                  : 0;
              return _animatedRoute(
                CheckOriginScreen(
                  initialMode: mode,
                  showBackButton: true,
                ),
                settings,
              );
            case AppRoutes.alternatives:
              final product = settings.arguments as ProductModel;
              return _animatedRoute(
                IndianAlternativesScreen(baseProduct: product),
                settings,
              );
            case AppRoutes.comparison:
              final pair = settings.arguments as ProductComparisonPair;
              return _animatedRoute(
                ComparisonScreen(pair: pair),
                settings,
              );
            case AppRoutes.saved:
              return _animatedRoute(const SavedSwapsScreen(), settings);
            case AppRoutes.settings:
              return _animatedRoute(const SettingsScreen(), settings);
            default:
              return _animatedRoute(const SplashScreen(), settings);
          }
        },
      ),
    );
  }
}
