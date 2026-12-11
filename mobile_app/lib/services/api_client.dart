import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import '../config/app_config.dart';

Map<String, dynamic> _decodeJsonMapInIsolate(String raw) {
  return jsonDecode(raw) as Map<String, dynamic>;
}

class _CachedGetEntry {
  final Map<String, dynamic> data;
  final DateTime expiresAt;

  const _CachedGetEntry(this.data, this.expiresAt);
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  final bool isNetworkError;
  final String? code;
  final Map<String, dynamic>? payload;

  const ApiException(
    this.message, {
    this.statusCode = 500,
    this.isNetworkError = false,
    this.code,
    this.payload,
  });

  @override
  String toString() => message;
}

class ApiClient {
  static const _tokenKey = 'pg_finder_jwt_token';
  static const int _maxCacheEntries = 24;
  static const int _isolateJsonThresholdBytes = 32768;

  final http.Client _http;
  final FlutterSecureStorage _storage = const FlutterSecureStorage();
  final Duration _localTimeout = const Duration(seconds: 20);
  final Duration _cloudTimeout = const Duration(seconds: 65);

  final Map<String, Future<Map<String, dynamic>>> _inFlightGets = {};
  final Map<String, _CachedGetEntry> _getCache = {};
  bool? _cachedOnline;
  DateTime? _connectivityCheckedAt;

  ApiClient({http.Client? httpClient}) : _http = httpClient ?? http.Client();

  Duration get _timeout =>
      AppConfig.apiBaseUrl.startsWith('https://') ? _cloudTimeout : _localTimeout;

  void clearCache() {
    _getCache.clear();
  }

  void dispose() {
    _inFlightGets.clear();
    _getCache.clear();
    _http.close();
  }

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);

  Uri _buildUri(String path, [Map<String, String>? queryParams]) {
    final base = AppConfig.apiBaseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$base$cleanPath');
    if (queryParams != null && queryParams.isNotEmpty) {
      return uri.replace(queryParameters: queryParams);
    }
    return uri;
  }

  Future<Map<String, String>> _headers({bool jsonBody = true}) async {
    final token = await getToken();
    return {
      if (jsonBody) 'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<bool> _hasNetworkConnection({bool forceCheck = false}) async {
    final now = DateTime.now();
    if (!forceCheck &&
        _cachedOnline != null &&
        _connectivityCheckedAt != null &&
        now.difference(_connectivityCheckedAt!) < const Duration(seconds: 2)) {
      return _cachedOnline!;
    }
    try {
      final results = await Connectivity().checkConnectivity();
      _cachedOnline = !results.contains(ConnectivityResult.none);
      _connectivityCheckedAt = now;
      return _cachedOnline!;
    } catch (_) {
      // Fallback safely when running in unit/widget tests without platform plugins
      return true;
    }
  }

  Future<ApiException> _mapNetworkError(Object error, String action) async {
    final activeUrl = AppConfig.apiBaseUrl;
    if (error is HandshakeException || error is TlsException) {
      return ApiException(
        'Secure HTTPS connection failed for $activeUrl. Verify the server SSL certificate or Server Settings.',
        statusCode: 0,
        isNetworkError: true,
      );
    }
    if (error is SocketException) {
      final online = await _hasNetworkConnection(forceCheck: true);
      if (!online) {
        return const ApiException(
          'No internet connection detected. Turn on Wi-Fi or mobile data and retry.',
          statusCode: 0,
          isNetworkError: true,
        );
      }
      final hint = AppConfig.isPhysicalAndroidDevice
          ? 'If using USB debug, run "adb reverse tcp:5050 tcp:5050" or tap Server Settings (<..>) to set your laptop LAN IPv4 / HTTPS URL.'
          : 'Make sure the PG App backend server is running and reachable.';
      return ApiException(
        'Unable to reach PG App server ($activeUrl). $hint',
        statusCode: 0,
        isNetworkError: true,
      );
    }
    if (error is TimeoutException) {
      final isHttps = activeUrl.startsWith('https://');
      final hint = isHttps
          ? 'The cloud server may be waking up from sleep. Please retry in a few seconds.'
          : AppConfig.isPhysicalAndroidDevice
              ? 'On a physical phone, verify USB "adb reverse tcp:5050 tcp:5050" is active or tap Server Settings (<..>) to enter your laptop LAN IPv4 / HTTPS URL.'
              : 'Please verify the backend server is reachable and retry.';
      return ApiException(
        'Connection to PG App server ($activeUrl) timed out while $action. $hint',
        statusCode: 408,
        isNetworkError: true,
      );
    }
    if (error is FormatException) {
      return ApiException(
        'Invalid backend API URL ($activeUrl). Open Server Settings to enter a valid URL.',
        statusCode: 0,
        isNetworkError: true,
      );
    }
    return ApiException(
      'Network error while $action ($activeUrl): $error',
      isNetworkError: true,
    );
  }

  /// Idempotent GET helper with in-flight deduplication, optional bounded TTL
  /// caching, connectivity check, and 1 safe retry on transient cold-start
  /// failures. Mutating requests never auto-retry.
  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, String>? queryParams,
    Duration? timeoutOverride,
    Duration? cacheTtl,
    bool forceRefresh = false,
  }) async {
    final uri = _buildUri(path, queryParams);
    final headers = await _headers(jsonBody: false);
    final authScope = headers.containsKey('Authorization') ? 'auth' : 'anon';
    final cacheKey = '$authScope:$uri';

    if (!forceRefresh && cacheTtl != null) {
      final cached = _getCache[cacheKey];
      if (cached != null) {
        if (DateTime.now().isBefore(cached.expiresAt)) {
          return cached.data;
        }
        _getCache.remove(cacheKey);
      }
    }

    final existing = _inFlightGets[cacheKey];
    if (existing != null) {
      return existing;
    }

    final future = _executeGet(
      uri: uri,
      headers: headers,
      timeoutOverride: timeoutOverride,
      cacheKey: cacheKey,
      cacheTtl: cacheTtl,
    );
    _inFlightGets[cacheKey] = future;
    try {
      return await future;
    } finally {
      _inFlightGets.remove(cacheKey);
    }
  }

  Future<Map<String, dynamic>> _executeGet({
    required Uri uri,
    required Map<String, String> headers,
    required String cacheKey,
    Duration? timeoutOverride,
    Duration? cacheTtl,
  }) async {
    if (!await _hasNetworkConnection()) {
      throw const ApiException(
        'No internet connection detected. Turn on Wi-Fi or mobile data and retry.',
        statusCode: 0,
        isNetworkError: true,
      );
    }

    const maxAttempts = 2;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final response = await _http
            .get(uri, headers: headers)
            .timeout(timeoutOverride ?? _timeout);
        if (attempt < maxAttempts &&
            const {502, 503, 504}.contains(response.statusCode)) {
          await Future<void>.delayed(const Duration(seconds: 2));
          continue;
        }
        final decoded = await _decodeResponseAsync(response);
        if (cacheTtl != null) {
          if (_getCache.length >= _maxCacheEntries) {
            _getCache.remove(_getCache.keys.first);
          }
          _getCache[cacheKey] =
              _CachedGetEntry(decoded, DateTime.now().add(cacheTtl));
        }
        return decoded;
      } on ApiException {
        rethrow;
      } catch (e) {
        final canRetry = attempt < maxAttempts &&
            (e is TimeoutException || e is SocketException);
        if (canRetry) {
          await Future<void>.delayed(const Duration(seconds: 2));
          continue;
        }
        throw await _mapNetworkError(e, 'loading data');
      }
    }
    throw const ApiException('Failed to load data.', isNetworkError: true);
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _http
          .post(
            _buildUri(path),
            headers: await _headers(),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_timeout);
      final data = await _decodeResponseAsync(response);
      clearCache();
      return data;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw await _mapNetworkError(e, 'sending request');
    }
  }

  Future<Map<String, dynamic>> patch(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _http
          .patch(
            _buildUri(path),
            headers: await _headers(),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_timeout);
      final data = await _decodeResponseAsync(response);
      clearCache();
      return data;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw await _mapNetworkError(e, 'updating data');
    }
  }

  Future<Map<String, dynamic>> delete(String path) async {
    try {
      final response = await _http
          .delete(_buildUri(path), headers: await _headers(jsonBody: false))
          .timeout(_timeout);
      final data = await _decodeResponseAsync(response);
      clearCache();
      return data;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw await _mapNetworkError(e, 'deleting item');
    }
  }

  Future<List<Map<String, dynamic>>> uploadImages(
    List<String> filePaths, {
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) async {
    try {
      if (filePaths.isEmpty) return [];
      final token = await getToken();
      final uploadTimeout = AppConfig.apiBaseUrl.startsWith('https://')
          ? const Duration(seconds: 60)
          : const Duration(seconds: 30);

      final uploaded = <Map<String, dynamic>>[];
      for (var i = 0; i < filePaths.length; i++) {
        if (isCancelled != null && isCancelled()) {
          throw const ApiException('Image upload cancelled.', statusCode: 499);
        }
        final request = http.MultipartRequest('POST', _buildUri('/uploads/images'));
        if (token != null && token.isNotEmpty) {
          request.headers['Authorization'] = 'Bearer $token';
        }
        final filePath = filePaths[i];
        final lower = filePath.toLowerCase();
        final subtype = lower.endsWith('.png')
            ? 'png'
            : lower.endsWith('.webp')
                ? 'webp'
                : 'jpeg';
        request.files.add(
          await http.MultipartFile.fromPath(
            'images',
            filePath,
            contentType: MediaType('image', subtype),
          ),
        );
        final streamed = await request.send().timeout(uploadTimeout);
        final response = await http.Response.fromStream(streamed);
        final data = _decodeResponse(response);
        final photos = data['photos'] as List<dynamic>? ?? [];
        for (final p in photos) {
          if (p is Map<String, dynamic>) {
            uploaded.add({...p, 'order': uploaded.length});
          }
        }
        onProgress?.call((i + 1) / filePaths.length);
      }
      return uploaded;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw await _mapNetworkError(e, 'uploading images');
    }
  }

  Future<Map<String, dynamic>> deleteWithBody(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final response = await _http
          .delete(
            _buildUri(path),
            headers: await _headers(),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_timeout);
      final data = await _decodeResponseAsync(response);
      clearCache();
      return data;
    } on ApiException {
      rethrow;
    } catch (e) {
      throw await _mapNetworkError(e, 'deleting item');
    }
  }

  Future<Map<String, dynamic>> _decodeResponseAsync(
      http.Response response) async {
    Map<String, dynamic> data;
    try {
      if (response.bodyBytes.length > _isolateJsonThresholdBytes) {
        data = await compute(_decodeJsonMapInIsolate, response.body);
      } else {
        data = jsonDecode(response.body) as Map<String, dynamic>;
      }
    } catch (_) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true};
      }
      throw ApiException(
        'Unexpected server response (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    final message = data['message'] as String? ??
        'Request failed with status ${response.statusCode}';
    throw ApiException(
      message,
      statusCode: response.statusCode,
      code: data['code'] as String?,
      payload: data,
    );
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'success': true};
      }
      throw ApiException(
        'Unexpected server response (${response.statusCode})',
        statusCode: response.statusCode,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return data;
    }

    final message = data['message'] as String? ??
        'Request failed with status ${response.statusCode}';
    throw ApiException(
      message,
      statusCode: response.statusCode,
      code: data['code'] as String?,
      payload: data,
    );
  }
}
