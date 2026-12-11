import 'package:flutter/foundation.dart' show compute;
import '../config/app_config.dart';
import '../constants/daily_quotes.dart';
import '../models/notification_model.dart';
import '../models/pg_listing_model.dart';
import 'api_client.dart';

List<PgListing> _parsePgListingsInIsolate(List<dynamic> rawList) {
  return rawList
      .map((e) => PgListing.fromJson(e as Map<String, dynamic>))
      .toList();
}

class BackendHealthResult {
  final bool healthy;
  final String checkedUrl;
  final String? service;
  final bool databaseConnected;
  final String? databaseState;
  final int latencyMs;
  final String? errorMessage;

  const BackendHealthResult({
    required this.healthy,
    required this.checkedUrl,
    this.service,
    this.databaseConnected = false,
    this.databaseState,
    this.latencyMs = 0,
    this.errorMessage,
  });
}

class PgFilterParams {
  final String search;
  final String location;
  final String district;
  final int? minRent;
  final int? maxRent;
  final String? gender;
  final String? roomType;
  final bool? foodAvailable;
  final List<String> sharingTypes;
  final List<String> amenities;
  final double? lat;
  final double? lng;
  final double? radiusKm;
  final String sort;

  const PgFilterParams({
    this.search = '',
    this.location = '',
    this.district = '',
    this.minRent,
    this.maxRent,
    this.gender,
    this.roomType,
    this.foodAvailable,
    this.sharingTypes = const [],
    this.amenities = const [],
    this.lat,
    this.lng,
    this.radiusKm,
    this.sort = 'distance',
  });

  bool get hasActiveFilters =>
      search.isNotEmpty ||
      location.isNotEmpty ||
      district.isNotEmpty ||
      minRent != null ||
      maxRent != null ||
      gender != null ||
      roomType != null ||
      foodAvailable != null ||
      sharingTypes.isNotEmpty ||
      amenities.isNotEmpty ||
      radiusKm != null;

  Map<String, String> toQueryMap({int page = 1, int limit = 12}) {
    final map = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
      'sort': sort,
    };
    if (search.trim().isNotEmpty) map['q'] = search.trim();
    if (location.trim().isNotEmpty) map['location'] = location.trim();
    if (district.trim().isNotEmpty) map['district'] = district.trim();
    if (minRent != null) map['minRent'] = minRent.toString();
    if (maxRent != null) map['maxRent'] = maxRent.toString();
    if (gender != null && gender!.isNotEmpty) map['gender'] = gender!;
    if (roomType != null && roomType!.isNotEmpty) map['roomType'] = roomType!;
    if (foodAvailable != null) map['foodAvailable'] = foodAvailable.toString();
    if (sharingTypes.isNotEmpty) map['sharingType'] = sharingTypes.join(',');
    if (amenities.isNotEmpty) map['amenities'] = amenities.join(',');
    if (lat != null && lng != null) {
      map['lat'] = lat!.toString();
      map['lng'] = lng!.toString();
    }
    if (radiusKm != null) map['radiusKm'] = radiusKm!.toString();
    return map;
  }
}

class PgService {
  final ApiClient _client;

  PgService(this._client);

  void clearCache() => _client.clearCache();

  Future<({bool healthy, String? message})> checkHealth() async {
    final detailed = await checkHealthDetailed();
    if (!detailed.healthy) {
      throw ApiException(
        detailed.errorMessage ?? 'Backend health check failed',
        isNetworkError: true,
      );
    }
    return (
      healthy: detailed.healthy,
      message: detailed.service,
    );
  }

  Future<BackendHealthResult> checkHealthDetailed() async {
    final checkedUrl = '${AppConfig.apiBaseUrl}/health';
    final sw = Stopwatch()..start();
    try {
      final res = await _client.get(
        '/health',
        timeoutOverride: checkedUrl.startsWith('https://')
            ? const Duration(seconds: 60)
            : const Duration(seconds: 8),
        forceRefresh: true,
      );
      sw.stop();
      final db = res['database'] as Map<String, dynamic>? ?? {};
      final dbConnected = db['connected'] == true;
      final healthy = res['success'] == true && dbConnected;
      return BackendHealthResult(
        healthy: healthy,
        checkedUrl: checkedUrl,
        service: res['service'] as String?,
        databaseConnected: dbConnected,
        databaseState: db['state'] as String?,
        latencyMs: sw.elapsedMilliseconds,
        errorMessage: healthy
            ? null
            : 'Backend responded, but MongoDB is ${db['state'] ?? 'disconnected'}.',
      );
    } on ApiException catch (e) {
      sw.stop();
      return BackendHealthResult(
        healthy: false,
        checkedUrl: checkedUrl,
        latencyMs: sw.elapsedMilliseconds,
        errorMessage: e.message,
      );
    } catch (e) {
      sw.stop();
      return BackendHealthResult(
        healthy: false,
        checkedUrl: checkedUrl,
        latencyMs: sw.elapsedMilliseconds,
        errorMessage: 'Connection test failed: $e',
      );
    }
  }

  Future<List<PgListing>> _decodePgList(List<dynamic> rawList) {
    if (rawList.length >= 16) {
      return compute(_parsePgListingsInIsolate, rawList);
    }
    return Future.value(
      rawList
          .map((e) => PgListing.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<({List<PgListing> pgs, int total, bool hasMore, String? emptyMessage})>
      fetchPgs({
    PgFilterParams filters = const PgFilterParams(),
    int page = 1,
    int limit = 12,
    bool forceRefresh = false,
  }) async {
    final res = await _client.get(
      '/pgs',
      queryParams: filters.toQueryMap(page: page, limit: limit),
      cacheTtl: const Duration(seconds: 20),
      forceRefresh: forceRefresh,
    );
    final rawList = res['pgs'] as List<dynamic>? ?? [];
    final pagination = res['pagination'] as Map<String, dynamic>? ?? {};
    return (
      pgs: await _decodePgList(rawList),
      total: (pagination['total'] as num?)?.toInt() ?? rawList.length,
      hasMore: pagination['hasMore'] as bool? ?? false,
      emptyMessage: res['emptyMessage'] as String?,
    );
  }

  Future<({List<PgListing> pgs, String? emptyMessage})> fetchNearbyPgs({
    required double lat,
    required double lng,
    double radiusKm = 5.0,
    bool forceRefresh = false,
  }) async {
    final res = await _client.get(
      '/pgs/nearby',
      queryParams: {
        'lat': lat.toString(),
        'lng': lng.toString(),
        'radiusKm': radiusKm.toString(),
      },
      cacheTtl: const Duration(seconds: 20),
      forceRefresh: forceRefresh,
    );
    final rawList = res['pgs'] as List<dynamic>? ?? [];
    return (
      pgs: await _decodePgList(rawList),
      emptyMessage: res['emptyMessage'] as String?,
    );
  }

  Future<PgListing> fetchPgById(String id, {double? lat, double? lng}) async {
    final query = <String, String>{};
    if (lat != null && lng != null) {
      query['lat'] = lat.toString();
      query['lng'] = lng.toString();
    }
    final res = await _client.get(
      '/pgs/$id',
      queryParams: query,
      cacheTtl: const Duration(seconds: 15),
    );
    return PgListing.fromJson(res['pg'] as Map<String, dynamic>);
  }

  Future<List<PgListing>> fetchFavourites({bool forceRefresh = false}) async {
    final res = await _client.get(
      '/favourites',
      cacheTtl: const Duration(seconds: 15),
      forceRefresh: forceRefresh,
    );
    final raw = res['favourites'] as List<dynamic>? ?? [];
    return _decodePgList(raw);
  }

  Future<int> addFavourite(String pgId) async {
    final res = await _client.post('/favourites/$pgId');
    return (res['favouriteCount'] as num?)?.toInt() ?? 0;
  }

  Future<int> removeFavourite(String pgId) async {
    final res = await _client.delete('/favourites/$pgId');
    return (res['favouriteCount'] as num?)?.toInt() ?? 0;
  }

  Future<List<Map<String, dynamic>>> comparePgs(
    List<String> pgIds, {
    double? lat,
    double? lng,
  }) async {
    final res = await _client.post('/pgs/compare', body: {
      'pgIds': pgIds,
      'lat': ?lat,
      'lng': ?lng,
    });
    final list = res['comparison'] as List<dynamic>? ?? [];
    return list.cast<Map<String, dynamic>>();
  }

  Future<List<PgListing>> fetchSmartMatch(Map<String, dynamic> prefs) async {
    final res = await _client.post('/recommendations/match', body: prefs);
    final raw = res['recommendations'] as List<dynamic>? ?? [];
    return raw
        .map((e) => PgListing.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<PgListing>> fetchOwnerPgs() async {
    final res = await _client.get('/owners/pgs');
    final raw = res['pgs'] as List<dynamic>? ?? [];
    return raw
        .map((e) => PgListing.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<int> fetchOwnerPgFavouriteCount(String pgId) async {
    final res = await _client.get('/owners/pgs/$pgId/favourite-count');
    return (res['favouriteCount'] as num?)?.toInt() ?? 0;
  }

  Future<PgListing> createPg(Map<String, dynamic> payload) async {
    final res = await _client.post('/pgs', body: payload);
    return PgListing.fromJson(res['pg'] as Map<String, dynamic>);
  }

  Future<PgListing> updatePg(String pgId, Map<String, dynamic> updates) async {
    final res = await _client.patch('/pgs/$pgId', body: updates);
    return PgListing.fromJson(res['pg'] as Map<String, dynamic>);
  }

  Future<void> deletePg(String pgId) async {
    await _client.delete('/pgs/$pgId');
  }

  Future<List<Map<String, dynamic>>> uploadPgImages(
    List<String> paths, {
    void Function(double progress)? onProgress,
    bool Function()? isCancelled,
  }) {
    return _client.uploadImages(
      paths,
      onProgress: onProgress,
      isCancelled: isCancelled,
    );
  }

  Future<void> deleteUploadedImage(String publicId) async {
    await _client.deleteWithBody(
      '/uploads/images',
      body: {'publicId': publicId},
    );
  }

  Future<void> reportPg({
    required String pgId,
    required String reason,
    String details = '',
  }) async {
    await _client.post('/pgs/$pgId/report', body: {
      'reason': reason,
      'details': details,
    });
  }

  Future<DailyQuote> fetchTodayQuote() async {
    try {
      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final res = await _client.get(
        '/quotes/today',
        queryParams: {'date': dateStr},
        cacheTtl: const Duration(minutes: 10),
      );
      return DailyQuote.fromJson(res['quote'] as Map<String, dynamic>);
    } catch (_) {
      return getLocalQuoteForDate();
    }
  }

  Future<List<AppNotificationModel>> fetchNotifications(
      {bool forceRefresh = false}) async {
    final res = await _client.get(
      '/notifications',
      cacheTtl: const Duration(seconds: 20),
      forceRefresh: forceRefresh,
    );
    final raw = res['notifications'] as List<dynamic>? ?? [];
    return raw
        .map((e) => AppNotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> registerDeviceToken(String token, {String platform = 'android'}) async {
    await _client.post('/notifications/register-device', body: {
      'token': token,
      'platform': platform,
    });
  }
}
