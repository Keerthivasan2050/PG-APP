import 'dart:async';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config/app_config.dart';
import '../constants/daily_quotes.dart';
import '../models/notification_model.dart';
import '../models/pg_listing_model.dart';
import '../services/api_client.dart';
import '../services/home_widget_service.dart';
import '../services/location_service.dart';
import '../services/pg_service.dart';

class PgProvider extends ChangeNotifier {
  static const _recentlyViewedKey = 'pg_finder_recently_viewed';
  static const List<double> supportedRadiiKm = [1, 2, 5, 10, 20, 50, 100];

  final PgService _pgService;
  final LocationService _locationService;
  final HomeWidgetService _widgetService;

  PgProvider(this._pgService, this._locationService, this._widgetService);

  // Location state (no hardcoded Velachery / Chennai defaults)
  double? _latitude;
  double? _longitude;
  String _locationLabel = 'Detecting location...';
  String _locality = '';
  String _city = '';
  String _district = '';
  String _state = 'Tamil Nadu';
  LocationStatus _locationStatus = LocationStatus.unavailable;
  bool _isPreciseLocation = true;
  bool _isDetectingLocation = false;
  bool _autoFollowGps = true;
  String? _locationWarning;
  double _nearbyRadiusKm = AppConfig.defaultNearbyRadiusKm;
  StreamSubscription<Position>? _positionSub;
  DateTime? _lastGpsStreamUpdateAt;
  DateTime? _lastFavouritesLoadedAt;
  bool _gpsPausedForLifecycle = false;
  int _allPgsRequestEpoch = 0;

  // Home data
  List<PgListing> _nearbyPgs = [];
  List<PgListing> _recommendedPgs = [];
  List<PgListing> _smartMatchPgs = [];
  List<PgListing> _recentlyViewed = [];
  DailyQuote _dailyQuote = getLocalQuoteForDate();

  // All PGs & Filtering
  List<PgListing> _allPgs = [];
  PgFilterParams _filters = const PgFilterParams();
  int _page = 1;
  int _totalPgs = 0;
  bool _hasMore = false;
  bool _isGridView = false;
  Timer? _searchDebounce;

  // Favourites & Compare
  List<PgListing> _favourites = [];
  final Set<String> _compareIds = {};
  List<Map<String, dynamic>> _comparisonData = [];

  // Notifications
  List<AppNotificationModel> _notifications = [];

  // Loading & Error flags
  bool _loadingHome = false;
  bool _loadingAll = false;
  bool _loadingMore = false;
  bool _loadingFavourites = false;
  bool _loadingSmartMatch = false;
  String? _homeError;
  String? _allError;
  String? _favouritesError;
  String? _smartMatchError;
  String? _nearbyEmptyMessage;

  double? get latitude => _latitude;
  double? get longitude => _longitude;
  bool get hasLocation => _latitude != null && _longitude != null;
  String get locationLabel => _locationLabel;
  String get locality => _locality;
  String get city => _city;
  String get district => _district;
  String get state => _state;
  LocationStatus get locationStatus => _locationStatus;
  bool get isPreciseLocation => _isPreciseLocation;
  bool get isDetectingLocation => _isDetectingLocation;
  bool get isGpsAvailable =>
      _locationStatus == LocationStatus.acquired && hasLocation;
  String? get locationWarning => _locationWarning;
  double get nearbyRadiusKm => _nearbyRadiusKm;

  double? get nextLargerRadiusKm {
    for (final r in supportedRadiiKm) {
      if (r > _nearbyRadiusKm) return r;
    }
    return null;
  }

  List<PgListing> get nearbyPgs => _nearbyPgs;
  List<PgListing> get recommendedPgs => _recommendedPgs;
  List<PgListing> get smartMatchPgs => _smartMatchPgs;
  List<PgListing> get recentlyViewed => _recentlyViewed;
  DailyQuote get dailyQuote => _dailyQuote;

  List<PgListing> get allPgs => _allPgs;
  PgFilterParams get filters => _filters;
  int get totalPgs => _totalPgs;
  bool get hasMore => _hasMore;
  bool get isGridView => _isGridView;

  List<PgListing> get favourites => _favourites;
  Set<String> get compareIds => _compareIds;
  List<PgListing> get compareSelectedPgs {
    final all = <String, PgListing>{};
    for (final p in [
      ..._favourites,
      ..._allPgs,
      ..._nearbyPgs,
      ..._recommendedPgs,
      ..._smartMatchPgs,
      ..._recentlyViewed,
    ]) {
      all[p.id] = p;
    }
    return _compareIds.map((id) => all[id]).whereType<PgListing>().toList();
  }

  List<Map<String, dynamic>> get comparisonData => _comparisonData;
  List<AppNotificationModel> get notifications => _notifications;

  bool get loadingHome => _loadingHome;
  bool get loadingAll => _loadingAll;
  bool get loadingMore => _loadingMore;
  bool get loadingFavourites => _loadingFavourites;
  bool get loadingSmartMatch => _loadingSmartMatch;
  String? get homeError => _homeError;
  String? get allError => _allError;
  String? get favouritesError => _favouritesError;
  String? get smartMatchError => _smartMatchError;
  String? get nearbyEmptyMessage => _nearbyEmptyMessage;

  Future<void> initializeHome({
    bool detectLocation = true,
    bool forceRefresh = false,
  }) async {
    if (_loadingHome && !forceRefresh) return;
    _loadingHome = true;
    _homeError = null;
    if (detectLocation) {
      _isDetectingLocation = true;
      _autoFollowGps = true;
    }
    notifyListeners();

    await Future.wait([
      loadRecentlyViewed(),
      loadDailyQuote(),
    ]);

    if (detectLocation) {
      await _detectAndApplyGps(forceRefresh: forceRefresh);
    }

    await Future.wait([
      refreshNearbyPgs(forceRefresh: forceRefresh, notify: false),
      _loadRecommended(forceRefresh: forceRefresh),
      loadAllPgs(reset: true, forceRefresh: forceRefresh, notifyStart: false),
    ]);

    _loadingHome = false;
    _isDetectingLocation = false;
    notifyListeners();
  }

  Future<void> refreshGpsLocation() async {
    if (_isDetectingLocation) return;
    _isDetectingLocation = true;
    _autoFollowGps = true;
    _homeError = null;
    notifyListeners();

    await _detectAndApplyGps(forceRefresh: true);

    await Future.wait([
      refreshNearbyPgs(forceRefresh: true, notify: false),
      _loadRecommended(forceRefresh: true),
      loadAllPgs(reset: true, forceRefresh: true, notifyStart: false),
    ]);

    _isDetectingLocation = false;
    notifyListeners();
  }

  Future<void> _detectAndApplyGps({bool forceRefresh = false}) async {
    final loc =
        await _locationService.detectCurrentLocation(forceRefresh: forceRefresh);
    _locationStatus = loc.status;
    _isPreciseLocation = loc.isPrecise;
    _locationWarning = loc.warningMessage;

    if (loc.hasCoordinates) {
      _latitude = loc.latitude;
      _longitude = loc.longitude;
      _locationLabel = loc.label;
      _locality = loc.locality;
      _city = loc.city;
      _district = loc.district;
      _state = loc.state.isNotEmpty ? loc.state : 'Tamil Nadu';
      _startForegroundGpsListener();
    } else {
      // Do not replace a previously chosen manual location with null if user just hit refresh unless clearing;
      // If no location was ever chosen, keep coords null and clearly indicate GPS is unavailable.
      if (!hasLocation || _autoFollowGps) {
        _latitude = null;
        _longitude = null;
        _locality = '';
        _city = '';
        _district = '';
        _locationLabel = loc.label;
      }
      await _stopForegroundGpsListener();
    }
  }

  void _startForegroundGpsListener() {
    if (_gpsPausedForLifecycle || !_autoFollowGps) return;
    _positionSub?.cancel();
    _positionSub = _locationService
        .watchForegroundPosition(
          isPrecise: _isPreciseLocation,
          distanceFilterMeters: 300,
        )
        .listen((pos) async {
      if (!_autoFollowGps || _gpsPausedForLifecycle) return;
      final now = DateTime.now();
      if (_lastGpsStreamUpdateAt != null &&
          now.difference(_lastGpsStreamUpdateAt!) < const Duration(seconds: 45)) {
        return;
      }
      if (_latitude != null && _longitude != null) {
        final movedMeters = Geolocator.distanceBetween(
          _latitude!,
          _longitude!,
          pos.latitude,
          pos.longitude,
        );
        if (movedMeters < 300) return;
      }
      _lastGpsStreamUpdateAt = now;

      _latitude = pos.latitude;
      _longitude = pos.longitude;
      final info = await _locationService.reverseGeocodeDetailed(
        pos.latitude,
        pos.longitude,
      );
      if (!_autoFollowGps || _gpsPausedForLifecycle) return;
      _locationLabel = info.label;
      _locality = info.locality;
      _city = info.city;
      _district = info.district;
      _state = info.state.isNotEmpty ? info.state : 'Tamil Nadu';
      _locationStatus = LocationStatus.acquired;
      notifyListeners();

      await Future.wait([
        refreshNearbyPgs(notify: false),
        _loadRecommended(),
        loadAllPgs(reset: true, notifyStart: false),
      ]);
      notifyListeners();
    }, onError: (_) {});
  }

  Future<void> _stopForegroundGpsListener() async {
    await _positionSub?.cancel();
    _positionSub = null;
  }

  Future<void> pauseGpsUpdates() async {
    _gpsPausedForLifecycle = true;
    await _stopForegroundGpsListener();
  }

  void resumeGpsUpdates() {
    if (!_gpsPausedForLifecycle) return;
    _gpsPausedForLifecycle = false;
    if (_autoFollowGps && hasLocation) {
      _startForegroundGpsListener();
    }
  }

  Future<void> clearSessionData() async {
    _searchDebounce?.cancel();
    await _stopForegroundGpsListener();
    _pgService.clearCache();
    _gpsPausedForLifecycle = false;
    _lastGpsStreamUpdateAt = null;
    _lastFavouritesLoadedAt = null;
    _favourites = [];
    _compareIds.clear();
    _comparisonData = [];
    _notifications = [];
    _smartMatchPgs = [];
    _loadingHome = false;
    _loadingAll = false;
    _loadingMore = false;
    _loadingFavourites = false;
    _loadingSmartMatch = false;
    _isDetectingLocation = false;
    _favouritesError = null;
    _smartMatchError = null;
    notifyListeners();
  }

  Future<void> openLocationSettings() => _locationService.openLocationSettings();

  Future<void> openAppSettings() => _locationService.openAppSettings();

  Future<void> loadDailyQuote() async {
    _dailyQuote = await _pgService.fetchTodayQuote();
    await _widgetService.syncDailyQuote(_dailyQuote);
    notifyListeners();
  }

  Future<void> setManualLocation({
    required double lat,
    required double lng,
    required String label,
    String locality = '',
    String city = '',
    String district = '',
  }) async {
    _autoFollowGps = false;
    await _stopForegroundGpsListener();

    _latitude = lat;
    _longitude = lng;
    _locationLabel = label;
    _locality = locality;
    _city = city;
    _district = district;
    _state = 'Tamil Nadu';
    _locationStatus = LocationStatus.manualSelected;
    _locationWarning = null;
    notifyListeners();

    await Future.wait([
      refreshNearbyPgs(),
      _loadRecommended(),
      loadAllPgs(reset: true),
    ]);
  }

  Future<void> setNearbyRadius(double km) async {
    _nearbyRadiusKm = km;
    notifyListeners();
    await Future.wait([
      refreshNearbyPgs(),
      _loadRecommended(),
      loadAllPgs(reset: true),
    ]);
  }

  Future<bool> increaseNearbyRadius() async {
    final next = nextLargerRadiusKm;
    if (next == null) return false;
    await setNearbyRadius(next);
    return true;
  }

  Future<void> refreshNearbyPgs({
    bool forceRefresh = false,
    bool notify = true,
  }) async {
    if (!hasLocation) {
      _nearbyPgs = [];
      _nearbyEmptyMessage = 'No PGs available near your location';
      _homeError = null;
      if (notify) notifyListeners();
      return;
    }

    try {
      final res = await _pgService.fetchNearbyPgs(
        lat: _latitude!,
        lng: _longitude!,
        radiusKm: _nearbyRadiusKm,
        forceRefresh: forceRefresh,
      );
      _nearbyPgs = res.pgs;
      _nearbyEmptyMessage = res.emptyMessage;
      _homeError = null;
    } on ApiException catch (e) {
      _homeError = e.message;
    } catch (e) {
      _homeError = e.toString();
    }
    if (notify) notifyListeners();
  }

  Future<void> _loadRecommended({bool forceRefresh = false}) async {
    if (!hasLocation) {
      _recommendedPgs = [];
      return;
    }
    try {
      final recRadius = _nearbyRadiusKm >= 20 ? _nearbyRadiusKm : 20.0;
      final res = await _pgService.fetchPgs(
        filters: PgFilterParams(
          lat: _latitude,
          lng: _longitude,
          radiusKm: recRadius,
          sort: 'popular',
        ),
        page: 1,
        limit: 8,
        forceRefresh: forceRefresh,
      );
      _recommendedPgs = res.pgs;
    } catch (_) {}
  }

  Future<void> loadAllPgs({
    bool reset = true,
    bool forceRefresh = false,
    bool notifyStart = true,
  }) async {
    final requestEpoch = ++_allPgsRequestEpoch;
    if (reset) {
      _page = 1;
      _loadingAll = true;
      _allError = null;
    } else {
      if (!_hasMore || _loadingMore) return;
      _page += 1;
      _loadingMore = true;
    }
    if (notifyStart) notifyListeners();

    try {
      final effectiveLat = _filters.lat ?? _latitude;
      final effectiveLng = _filters.lng ?? _longitude;
      final hasCoords = effectiveLat != null && effectiveLng != null;

      // Keep radius-based filtering active when a user location is set and no explicit cross-state text/district search overrides it
      final hasTextOrDistrictFilter =
          _filters.district.isNotEmpty || _filters.location.isNotEmpty;
      final effectiveRadius = _filters.radiusKm ??
          ((hasCoords && !hasTextOrDistrictFilter) ? _nearbyRadiusKm : null);
      final effectiveSort = !hasCoords && _filters.sort == 'distance'
          ? 'latest'
          : _filters.sort;

      final effectiveFilters = PgFilterParams(
        search: _filters.search,
        location: _filters.location,
        district: _filters.district,
        minRent: _filters.minRent,
        maxRent: _filters.maxRent,
        gender: _filters.gender,
        roomType: _filters.roomType,
        foodAvailable: _filters.foodAvailable,
        sharingTypes: _filters.sharingTypes,
        amenities: _filters.amenities,
        lat: effectiveLat,
        lng: effectiveLng,
        radiusKm: effectiveRadius,
        sort: effectiveSort,
      );

      final res = await _pgService.fetchPgs(
        filters: effectiveFilters,
        page: _page,
        limit: 12,
        forceRefresh: forceRefresh,
      );

      if (requestEpoch != _allPgsRequestEpoch) return;

      if (reset) {
        _allPgs = res.pgs;
      } else {
        _allPgs = [..._allPgs, ...res.pgs];
      }
      _totalPgs = res.total;
      _hasMore = res.hasMore;
      _allError = null;
    } on ApiException catch (e) {
      if (requestEpoch != _allPgsRequestEpoch) return;
      _allError = e.message;
    } catch (e) {
      if (requestEpoch != _allPgsRequestEpoch) return;
      _allError = e.toString();
    } finally {
      if (requestEpoch == _allPgsRequestEpoch) {
        _loadingAll = false;
        _loadingMore = false;
        notifyListeners();
      }
    }
  }

  void updateSearchDebounced(String query) {
    _searchDebounce?.cancel();
    _filters = PgFilterParams(
      search: query,
      location: _filters.location,
      district: _filters.district,
      minRent: _filters.minRent,
      maxRent: _filters.maxRent,
      gender: _filters.gender,
      roomType: _filters.roomType,
      foodAvailable: _filters.foodAvailable,
      sharingTypes: _filters.sharingTypes,
      amenities: _filters.amenities,
      lat: _filters.lat,
      lng: _filters.lng,
      radiusKm: _filters.radiusKm,
      sort: _filters.sort,
    );
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      loadAllPgs(reset: true);
    });
  }

  Future<void> applyFilters(PgFilterParams newFilters) async {
    _filters = newFilters;
    await loadAllPgs(reset: true);
  }

  Future<void> clearFilters() async {
    _filters = const PgFilterParams();
    await loadAllPgs(reset: true);
  }

  void toggleGridView() {
    _isGridView = !_isGridView;
    notifyListeners();
  }

  Future<void> loadFavourites({bool forceRefresh = false}) async {
    if (_loadingFavourites) return;
    final now = DateTime.now();
    if (!forceRefresh &&
        _lastFavouritesLoadedAt != null &&
        now.difference(_lastFavouritesLoadedAt!) < const Duration(seconds: 10)) {
      return;
    }
    _loadingFavourites = true;
    _favouritesError = null;
    notifyListeners();
    try {
      _favourites = await _pgService.fetchFavourites(forceRefresh: forceRefresh);
      _lastFavouritesLoadedAt = DateTime.now();
      _favouritesError = null;
    } on ApiException catch (e) {
      _favouritesError = e.message;
    } catch (e) {
      _favouritesError = e.toString();
    }
    _loadingFavourites = false;
    notifyListeners();
  }

  Future<String?> toggleFavourite(PgListing pg) async {
    if (pg.isExternal) {
      return 'External directory listings cannot be favourited directly.';
    }
    final targetState = !pg.isFavourited;
    _applyFavouriteLocally(
        pg.id, targetState, pg.favouriteCount + (targetState ? 1 : -1));
    notifyListeners();

    try {
      final newCount = targetState
          ? await _pgService.addFavourite(pg.id)
          : await _pgService.removeFavourite(pg.id);
      _applyFavouriteLocally(pg.id, targetState, newCount);
      await loadFavourites(forceRefresh: true);
      return targetState ? 'Added to Favourites' : 'Removed from Favourites';
    } on ApiException catch (e) {
      _applyFavouriteLocally(pg.id, pg.isFavourited, pg.favouriteCount);
      notifyListeners();
      return e.message;
    }
  }

  void _applyFavouriteLocally(String pgId, bool isFav, int count) {
    List<PgListing> mapList(List<PgListing> list) {
      return list
          .map((item) => item.id == pgId
              ? item.copyWith(
                  isFavourited: isFav, favouriteCount: count < 0 ? 0 : count)
              : item)
          .toList();
    }

    _nearbyPgs = mapList(_nearbyPgs);
    _recommendedPgs = mapList(_recommendedPgs);
    _smartMatchPgs = mapList(_smartMatchPgs);
    _allPgs = mapList(_allPgs);
    _recentlyViewed = mapList(_recentlyViewed);
  }

  bool toggleCompareSelection(String pgId) {
    if (_compareIds.contains(pgId)) {
      _compareIds.remove(pgId);
      notifyListeners();
      return false;
    }
    if (_compareIds.length >= 4) {
      return false;
    }
    _compareIds.add(pgId);
    notifyListeners();
    return true;
  }

  void clearCompare() {
    _compareIds.clear();
    _comparisonData = [];
    notifyListeners();
  }

  Future<void> runComparison() async {
    if (_compareIds.length < 2) return;
    _comparisonData = await _pgService.comparePgs(
      _compareIds.toList(),
      lat: _latitude,
      lng: _longitude,
    );
    notifyListeners();
  }

  Future<void> runSmartMatch(Map<String, dynamic> preferences) async {
    _loadingSmartMatch = true;
    _smartMatchError = null;
    notifyListeners();
    try {
      _smartMatchPgs = await _pgService.fetchSmartMatch(preferences);
      _smartMatchError = null;
    } on ApiException catch (e) {
      _smartMatchError = e.message;
    } catch (e) {
      _smartMatchError = e.toString();
    } finally {
      _loadingSmartMatch = false;
      notifyListeners();
    }
  }

  Future<void> recordRecentlyViewed(PgListing pg) async {
    if (pg.isExternal) return;
    _recentlyViewed.removeWhere((item) => item.id == pg.id);
    _recentlyViewed.insert(0, pg);
    if (_recentlyViewed.length > 8) {
      _recentlyViewed = _recentlyViewed.sublist(0, 8);
    }
    notifyListeners();

    final prefs = await SharedPreferences.getInstance();
    final encoded = _recentlyViewed
        .map((e) => jsonEncode({
              'id': e.id,
              'pgName': e.pgName,
              'minRent': e.minRent,
              'maxRent': e.maxRent,
              'genderCategory': e.genderCategory,
              'sharingTypes': e.sharingTypes,
              'roomTypes': e.roomTypes,
              'foodAvailable': e.foodAvailable,
              'amenityTags': e.amenityTags,
              'isDemo': e.isDemo,
              'listingSource': e.listingSource,
              'address': {
                'line1': e.line1,
                'locality': e.locality,
                'city': e.city,
                'district': e.district,
                'state': e.state,
                'pincode': e.pincode,
                'fullAddress': e.fullAddress,
              },
              'location': {
                'coordinates': [e.longitude, e.latitude]
              },
              'photos': e.photos.map((p) => p.toJson()).toList(),
            }))
        .toList();
    await prefs.setStringList(_recentlyViewedKey, encoded);
  }

  Future<void> loadRecentlyViewed() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList(_recentlyViewedKey) ?? [];
      _recentlyViewed = list
          .map((s) => PgListing.fromJson(jsonDecode(s) as Map<String, dynamic>))
          .toList();
    } catch (_) {
      _recentlyViewed = [];
    }
  }

  Future<void> loadNotifications() async {
    try {
      _notifications = await _pgService.fetchNotifications();
      notifyListeners();
    } catch (_) {}
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _positionSub?.cancel();
    super.dispose();
  }
}
