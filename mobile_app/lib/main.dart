import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalCupertinoLocalizations, GlobalMaterialLocalizations;
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/owner_provider.dart';
import 'providers/pg_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/common/pg_details_screen.dart';
import 'screens/common/splash_screen.dart';
import 'services/api_client.dart';
import 'services/auth_service.dart';
import 'services/home_widget_service.dart';
import 'services/location_service.dart';
import 'services/notification_service.dart';
import 'services/pg_service.dart';
import 'themes/app_theme.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  PaintingBinding.instance.imageCache.maximumSize = 50;
  PaintingBinding.instance.imageCache.maximumSizeBytes = 32 * 1024 * 1024;

  NotificationService.instance.setPgNavigationCallback((pgId) {
    navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => PgDetailsScreen(pgId: pgId),
      ),
    );
  });

  final apiClient = ApiClient();
  final authService = AuthService(apiClient);
  final pgService = PgService(apiClient);
  final locationService = LocationService();
  final homeWidgetService = HomeWidgetService();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(authService, pgService),
        ),
        ChangeNotifierProvider(
          create: (_) => PgProvider(pgService, locationService, homeWidgetService),
        ),
        ChangeNotifierProvider(create: (_) => OwnerProvider(pgService)),
      ],
      child: const PgApp(),
    ),
  );

  // Initialize notifications & Android home widget after initial UI frames render
  WidgetsBinding.instance.addPostFrameCallback((_) {
    Future.delayed(const Duration(milliseconds: 900), () {
      unawaited(NotificationService.instance.initialize());
      unawaited(homeWidgetService.syncDailyQuote());
    });
  });
}

class PgApp extends StatelessWidget {
  const PgApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProv = context.watch<ThemeProvider>();

    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'PG App',
      debugShowCheckedModeBanner: false,
      themeMode: themeProv.themeMode,
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      locale: themeProv.locale,
      supportedLocales: const [Locale('en'), Locale('ta')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const SplashScreen(),
      builder: (context, child) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
