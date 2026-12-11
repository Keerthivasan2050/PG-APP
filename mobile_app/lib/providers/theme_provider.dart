import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';

class ThemeProvider extends ChangeNotifier {
  static const _themeKey = 'pg_finder_theme_mode';
  static const _langKey = 'pg_finder_language';
  static const _onboardingKey = 'pg_finder_onboarding_complete';
  static const _apiUrlKey = 'pg_finder_api_url';

  ThemeMode _themeMode = ThemeMode.system;
  String _language = 'en';
  bool _onboardingCompleted = false;
  bool _loaded = false;

  ThemeMode get themeMode => _themeMode;
  String get language => _language;
  bool get onboardingCompleted => _onboardingCompleted;
  bool get isLoaded => _loaded;
  Locale get locale => Locale(_language);
  String get activeApiBaseUrl => AppConfig.apiBaseUrl;

  Future<void> loadPreferences() async {
    await AppConfig.detectRuntimePlatform();
    final prefs = await SharedPreferences.getInstance();
    final modeStr = prefs.getString(_themeKey) ?? 'system';
    _themeMode = modeStr == 'dark'
        ? ThemeMode.dark
        : modeStr == 'light'
            ? ThemeMode.light
            : ThemeMode.system;
    _language = prefs.getString(_langKey) ?? 'en';
    _onboardingCompleted = prefs.getBool(_onboardingKey) ?? false;

    final savedApi = prefs.getString(_apiUrlKey);
    if (savedApi != null && savedApi.trim().isNotEmpty) {
      final parsedSavedUri = Uri.tryParse(savedApi.trim());
      final isStaleEmulatorHostOnPhone = AppConfig.isPhysicalAndroidDevice &&
          parsedSavedUri?.host == '10.0.2.2';
      final validationError = AppConfig.validateApiUrl(savedApi);
      if (validationError == null && !isStaleEmulatorHostOnPhone) {
        AppConfig.setRuntimeApiUrl(savedApi);
      } else {
        AppConfig.setRuntimeApiUrl(null);
        await prefs.remove(_apiUrlKey);
      }
    } else {
      AppConfig.setRuntimeApiUrl(null);
    }

    if (prefs.containsKey('pg_finder_google_server_client_id')) {
      await prefs.remove('pg_finder_google_server_client_id');
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _themeKey,
      mode == ThemeMode.dark
          ? 'dark'
          : mode == ThemeMode.light
              ? 'light'
              : 'system',
    );
  }

  Future<void> setLanguage(String lang) async {
    if (lang != 'en' && lang != 'ta') return;
    _language = lang;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_langKey, lang);
  }

  Future<void> completeOnboarding() async {
    _onboardingCompleted = true;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, true);
  }

  Future<void> setApiBaseUrl(String? url) async {
    final normalized = AppConfig.normalizeApiUrl(url);
    final useDefault =
        normalized == null || normalized.isEmpty || normalized == AppConfig.defaultApiBaseUrl;
    AppConfig.setRuntimeApiUrl(useDefault ? null : normalized);
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    if (useDefault) {
      await prefs.remove(_apiUrlKey);
    } else {
      await prefs.setString(_apiUrlKey, normalized);
    }
  }
}
