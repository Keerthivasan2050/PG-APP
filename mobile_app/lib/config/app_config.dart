import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb, visibleForTesting;
import 'package:flutter/services.dart' show MethodChannel;

class AppConfig {
  static const String appName = 'PG App';
  static const String appVersion = '1.0.0+1';
  static const String androidPackageName = 'com.pgi.pgfinder.pg_finder';
  static const String tagline = 'Find your perfect place to stay';
  static const String companyName = 'Plant Green Inertia Private Limited (PGI)';
  static const double defaultNearbyRadiusKm = 5.0;

  static const MethodChannel _deviceInfoChannel =
      MethodChannel('com.pgi.pgfinder.pg_finder/device_info');

  static const String _envApiUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static const String _productionApiUrl = String.fromEnvironment(
    'PRODUCTION_API_URL',
    defaultValue: '',
  );

  static String? _runtimeOverrideUrl;
  static bool? _isAndroidEmulator;

  static Future<void> detectRuntimePlatform() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final isEmu = await _deviceInfoChannel.invokeMethod<bool>('isEmulator');
      if (isEmu != null) {
        _isAndroidEmulator = isEmu;
      }
    } catch (_) {
      // Safe fallback in widget tests or environments without platform channel
    }
  }

  static bool get isAndroidEmulator =>
      !kIsWeb && Platform.isAndroid && (_isAndroidEmulator ?? true);

  static bool get isPhysicalAndroidDevice =>
      !kIsWeb && Platform.isAndroid && _isAndroidEmulator == false;

  static bool get hasCustomApiOverride =>
      (_runtimeOverrideUrl != null && _runtimeOverrideUrl!.isNotEmpty) ||
      _envApiUrl.trim().isNotEmpty;

  static bool get hasProductionDefault =>
      normalizeApiUrl(_productionApiUrl)?.startsWith('https://') == true;

  static String? get productionApiBaseUrl =>
      hasProductionDefault ? normalizeApiUrl(_productionApiUrl) : null;

  static bool get isPhysicalAndroidWithoutOverride =>
      isPhysicalAndroidDevice &&
      !hasCustomApiOverride &&
      !defaultApiBaseUrl.startsWith('https://');

  static String get platformLabel {
    if (kIsWeb) return 'Web Browser';
    if (Platform.isAndroid) {
      return isPhysicalAndroidDevice
          ? 'Physical Android Device'
          : 'Android Emulator';
    }
    if (Platform.isWindows) return 'Windows Desktop';
    if (Platform.isIOS) return 'iOS Device';
    if (Platform.isMacOS) return 'macOS Desktop';
    if (Platform.isLinux) return 'Linux Desktop';
    return 'Mobile Device';
  }

  static String? validateApiUrl(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) {
      return 'Backend URL cannot be empty.';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return 'Enter a valid full URL including http:// or https:// (e.g. http://10.0.2.2:5050/api).';
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return 'URL must start with http:// or https://.';
    }
    if (!kDebugMode && scheme != 'https') {
      return 'Production builds require an https:// backend URL.';
    }
    return null;
  }

  static String? normalizeApiUrl(String? raw) {
    final trimmed = (raw ?? '').trim();
    if (trimmed.isEmpty) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) {
      return trimmed.replaceAll(RegExp(r'/+$'), '');
    }
    var path = uri.path.replaceAll(RegExp(r'/+$'), '');
    if (path.isEmpty) {
      path = '/api';
    }
    return uri.replace(path: path).toString().replaceAll(RegExp(r'/+$'), '');
  }

  static void setRuntimeApiUrl(String? url) {
    final normalized = normalizeApiUrl(url);
    if (normalized != null && normalized.isNotEmpty) {
      _runtimeOverrideUrl = normalized;
    } else {
      _runtimeOverrideUrl = null;
    }
  }

  static String get defaultApiBaseUrl {
    if (_envApiUrl.trim().isNotEmpty) {
      return normalizeApiUrl(_envApiUrl)!;
    }
    if (!kDebugMode && hasProductionDefault) {
      return productionApiBaseUrl!;
    }
    return resolveDefaultApiBaseUrl(
      isWeb: kIsWeb,
      isAndroid: Platform.isAndroid,
      isAndroidEmulator: _isAndroidEmulator,
    );
  }

  /// Resolves the platform-appropriate local development API URL.
  @visibleForTesting
  static String resolveDefaultApiBaseUrl({
    required bool isWeb,
    required bool isAndroid,
    bool? isAndroidEmulator,
  }) {
    if (isWeb) {
      return 'http://127.0.0.1:5050/api';
    }
    if (isAndroid) {
      // Physical Android devices cannot reach 10.0.2.2 (emulator-only alias);
      // default to loopback, which works over USB (`adb reverse tcp:5050 tcp:5050`).
      return isAndroidEmulator == false
          ? 'http://127.0.0.1:5050/api'
          : 'http://10.0.2.2:5050/api';
    }
    return 'http://127.0.0.1:5050/api';
  }

  static String get apiBaseUrl {
    if (_runtimeOverrideUrl != null && _runtimeOverrideUrl!.isNotEmpty) {
      return _runtimeOverrideUrl!;
    }
    return defaultApiBaseUrl;
  }

  static String get serverRootUrl {
    return apiBaseUrl.replaceFirst(RegExp(r'/api$'), '');
  }

  /// Resolves relative `/uploads/...` paths and rewrites local development upload
  /// hosts (`127.0.0.1`, `10.0.2.2`, LAN IPv4) to match the active server root.
  static String resolveMediaUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('/')) {
      return '$serverRootUrl$trimmed';
    }
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.hasScheme) return trimmed;
    final host = uri.host.toLowerCase();
    final isLocalUploadHost = host == '127.0.0.1' ||
        host == 'localhost' ||
        host == '10.0.2.2' ||
        host.startsWith('192.168.') ||
        host.startsWith('10.') ||
        RegExp(r'^172\.(1[6-9]|2\d|3[01])\.').hasMatch(host);
    if (isLocalUploadHost && uri.path.startsWith('/uploads/')) {
      return '$serverRootUrl${uri.path}';
    }
    return trimmed;
  }
}
