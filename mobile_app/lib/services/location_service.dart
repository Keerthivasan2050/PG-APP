import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import '../constants/tamil_nadu_locations.dart';

enum LocationStatus {
  acquired,
  serviceDisabled,
  permissionDenied,
  permissionDeniedForever,
  unavailable,
  manualSelected,
}

class ReverseGeocodeInfo {
  final String locality;
  final String city;
  final String district;
  final String state;
  final String pincode;
  final String label;

  const ReverseGeocodeInfo({
    this.locality = '',
    this.city = '',
    this.district = '',
    this.state = '',
    this.pincode = '',
    required this.label,
  });
}

class LocationResult {
  final double? latitude;
  final double? longitude;
  final String label;
  final String locality;
  final String city;
  final String district;
  final String state;
  final String pincode;
  final LocationStatus status;
  final bool isPrecise;
  final bool isManualFallback;
  final String? warningMessage;

  const LocationResult({
    this.latitude,
    this.longitude,
    required this.label,
    this.locality = '',
    this.city = '',
    this.district = '',
    this.state = '',
    this.pincode = '',
    required this.status,
    this.isPrecise = true,
    this.isManualFallback = false,
    this.warningMessage,
  });

  bool get hasCoordinates => latitude != null && longitude != null;
  bool get isGpsAvailable => status == LocationStatus.acquired && hasCoordinates;
}

class LocationService {
  static const Duration _locationCacheTtl = Duration(seconds: 45);
  static const int _maxGeoCacheEntries = 20;

  Future<LocationResult>? _inFlightDetect;
  LocationResult? _lastLocationResult;
  DateTime? _lastLocationAt;

  final Map<String, Future<ReverseGeocodeInfo>> _inFlightReverse = {};
  final Map<String, ReverseGeocodeInfo> _reverseCache = {};
  final Map<String, List<TamilNaduLocation>> _searchCache = {};
  LocationSettings _buildSettings({
    required LocationAccuracy accuracy,
    Duration? timeLimit,
    bool forceLocationManager = false,
    int distanceFilter = 0,
    Duration? intervalDuration,
  }) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        intervalDuration: intervalDuration,
        forceLocationManager: forceLocationManager,
        timeLimit: timeLimit,
      );
    }
    return LocationSettings(
      accuracy: accuracy,
      distanceFilter: distanceFilter,
      timeLimit: timeLimit,
    );
  }

  Future<Position?> _tryCurrentPosition(LocationSettings settings) async {
    try {
      return await Geolocator.getCurrentPosition(locationSettings: settings);
    } catch (_) {
      return null;
    }
  }

  Future<LocationResult> detectCurrentLocation({bool forceRefresh = false}) {
    if (!forceRefresh &&
        _lastLocationResult != null &&
        _lastLocationAt != null &&
        _lastLocationResult!.hasCoordinates &&
        DateTime.now().difference(_lastLocationAt!) < _locationCacheTtl) {
      return Future.value(_lastLocationResult!);
    }

    final active = _inFlightDetect;
    if (active != null) return active;

    final future = _detectCurrentLocationInternal();
    _inFlightDetect = future;
    return future.whenComplete(() {
      if (identical(_inFlightDetect, future)) {
        _inFlightDetect = null;
      }
    });
  }

  Future<LocationResult> _detectCurrentLocationInternal() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return const LocationResult(
          label: 'GPS disabled — Select location',
          status: LocationStatus.serviceDisabled,
          isManualFallback: true,
          warningMessage:
              'Location services are turned off. Enable GPS in Settings or select your Tamil Nadu location manually.',
        );
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied) {
        return const LocationResult(
          label: 'Permission needed — Select location',
          status: LocationStatus.permissionDenied,
          isManualFallback: true,
          warningMessage:
              'Location permission was denied. Allow Precise or Approximate location, or select a location manually.',
        );
      }

      if (permission == LocationPermission.deniedForever) {
        return const LocationResult(
          label: 'Permission blocked — Select location',
          status: LocationStatus.permissionDeniedForever,
          isManualFallback: true,
          warningMessage:
              'Location permission is permanently denied. Open App Settings to enable it, or choose a location manually.',
        );
      }

      bool isPrecise = true;
      try {
        final acc = await Geolocator.getLocationAccuracy();
        isPrecise = acc == LocationAccuracyStatus.precise;
      } catch (_) {
        isPrecise = true;
      }

      // Attempt 1: Primary location fix (supports both Precise and Approximate)
      Position? position = await _tryCurrentPosition(
        _buildSettings(
          accuracy: isPrecise ? LocationAccuracy.high : LocationAccuracy.low,
          timeLimit: const Duration(seconds: 8),
        ),
      );

      // Attempt 2: Retry with medium/low accuracy if high-accuracy timed out indoors
      position ??= await _tryCurrentPosition(
        _buildSettings(
          accuracy: isPrecise ? LocationAccuracy.medium : LocationAccuracy.lowest,
          timeLimit: const Duration(seconds: 5),
        ),
      );

      // Attempt 3: On Android, retry using native LocationManager (helpful on emulators / AOSP)
      if (position == null && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        position = await _tryCurrentPosition(
          _buildSettings(
            accuracy: LocationAccuracy.medium,
            forceLocationManager: true,
            timeLimit: const Duration(seconds: 4),
          ),
        );
      }

      // Attempt 4: Fall back to last known OS position before declaring GPS unavailable
      position ??= await Geolocator.getLastKnownPosition();
      if (position == null && !kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        position = await Geolocator.getLastKnownPosition(
          forceAndroidLocationManager: true,
        );
      }

      if (position == null) {
        return const LocationResult(
          label: 'GPS unavailable — Select location',
          status: LocationStatus.unavailable,
          isManualFallback: true,
          warningMessage:
              'GPS signal is currently unavailable. Tap Retry GPS or select any Tamil Nadu district/city manually.',
        );
      }

      final info = await reverseGeocodeDetailed(
        position.latitude,
        position.longitude,
      );

      final result = LocationResult(
        latitude: position.latitude,
        longitude: position.longitude,
        label: info.label,
        locality: info.locality,
        city: info.city,
        district: info.district,
        state: info.state,
        pincode: info.pincode,
        status: LocationStatus.acquired,
        isPrecise: isPrecise,
        isManualFallback: false,
        warningMessage: isPrecise
            ? null
            : 'Using approximate location. Enable precise location in settings for finer distance accuracy.',
      );
      _lastLocationResult = result;
      _lastLocationAt = DateTime.now();
      return result;
    } catch (_) {
      return const LocationResult(
        label: 'GPS unavailable — Select location',
        status: LocationStatus.unavailable,
        isManualFallback: true,
        warningMessage:
            'Could not acquire GPS signal. Please retry or select your Tamil Nadu location manually.',
      );
    }
  }

  Stream<Position> watchForegroundPosition({
    bool isPrecise = true,
    int distanceFilterMeters = 300,
    Duration intervalDuration = const Duration(minutes: 2),
  }) {
    final settings = _buildSettings(
      accuracy: isPrecise ? LocationAccuracy.medium : LocationAccuracy.low,
      distanceFilter: distanceFilterMeters,
      intervalDuration: intervalDuration,
    );
    return Geolocator.getPositionStream(locationSettings: settings);
  }

  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  Future<ReverseGeocodeInfo> reverseGeocodeDetailed(double lat, double lng) {
    final cellKey = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
    final cached = _reverseCache[cellKey];
    if (cached != null) return Future.value(cached);

    final inFlight = _inFlightReverse[cellKey];
    if (inFlight != null) return inFlight;

    final future = _reverseGeocodeDetailedInternal(lat, lng).then((info) {
      if (_reverseCache.length >= _maxGeoCacheEntries) {
        _reverseCache.remove(_reverseCache.keys.first);
      }
      _reverseCache[cellKey] = info;
      return info;
    });
    _inFlightReverse[cellKey] = future;
    return future.whenComplete(() => _inFlightReverse.remove(cellKey));
  }

  Future<ReverseGeocodeInfo> _reverseGeocodeDetailedInternal(
      double lat, double lng) async {
    String locality = '';
    String city = '';
    String district = '';
    String state = '';
    String pincode = '';

    // 1. Native device geocoder (Android/iOS)
    try {
      final placemarks =
          await placemarkFromCoordinates(lat, lng).timeout(const Duration(seconds: 5));
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        locality = _firstNonEmpty([p.subLocality, p.thoroughfare, p.name]);
        city = _firstNonEmpty([p.locality, p.subAdministrativeArea]);
        district = TamilNaduLocations.normalizeDistrict(p.subAdministrativeArea) ??
            TamilNaduLocations.normalizeDistrict(p.locality) ??
            _clean(p.subAdministrativeArea);
        state = _clean(p.administrativeArea);
        pincode = _clean(p.postalCode);
      }
    } catch (_) {
      // Continue to Nominatim / dataset fallback
    }

    // 2. OpenStreetMap Nominatim fallback if native geocoder missed key fields
    if (locality.isEmpty || district.isEmpty || state.isEmpty) {
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng&addressdetails=1',
        );
        final resp = await http.get(
          uri,
          headers: {'User-Agent': 'PGApp/1.0 (TamilNadu)'},
        ).timeout(const Duration(seconds: 4));
        if (resp.statusCode == 200) {
          final json = jsonDecode(resp.body) as Map<String, dynamic>;
          final addr = json['address'] as Map<String, dynamic>? ?? {};
          if (locality.isEmpty) {
            locality = _firstNonEmpty([
              addr['suburb']?.toString(),
              addr['neighbourhood']?.toString(),
              addr['town']?.toString(),
              addr['village']?.toString(),
            ]);
          }
          if (city.isEmpty) {
            city = _firstNonEmpty([
              addr['city']?.toString(),
              addr['town']?.toString(),
              addr['county']?.toString(),
            ]);
          }
          if (district.isEmpty) {
            final rawDist = _firstNonEmpty([
              addr['state_district']?.toString(),
              addr['county']?.toString(),
            ]);
            district = TamilNaduLocations.normalizeDistrict(rawDist) ?? rawDist;
          }
          if (state.isEmpty) {
            state = _clean(addr['state']?.toString());
          }
          if (pincode.isEmpty) {
            pincode = _clean(addr['postcode']?.toString());
          }
        }
      } catch (_) {
        // Offline or unreachable — fall back to Tamil Nadu offline dataset
      }
    }

    // 3. Offline Tamil Nadu 38-district dataset enrichment / fallback
    final nearest = TamilNaduLocations.nearestLocation(lat, lng, maxDistanceKm: 45);
    if (nearest != null) {
      if (locality.isEmpty) locality = nearest.name;
      if (city.isEmpty) city = nearest.city;
      if (district.isEmpty) district = nearest.district;
      if (state.isEmpty) state = nearest.state;
      if (pincode.isEmpty) pincode = nearest.pincode;
    }

    final parts = <String>[];
    if (locality.isNotEmpty) parts.add(locality);
    if (city.isNotEmpty && city.toLowerCase() != locality.toLowerCase()) {
      parts.add(city);
    } else if (district.isNotEmpty &&
        district.toLowerCase() != locality.toLowerCase()) {
      parts.add(district);
    }
    if (parts.isEmpty && state.isNotEmpty) {
      parts.add(state);
    }

    final label = parts.isNotEmpty
        ? parts.join(', ')
        : '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';

    return ReverseGeocodeInfo(
      locality: locality,
      city: city,
      district: district,
      state: state,
      pincode: pincode,
      label: label,
    );
  }

  Future<String> reverseGeocode(double lat, double lng) async {
    final info = await reverseGeocodeDetailed(lat, lng);
    return info.label;
  }

  Future<List<TamilNaduLocation>> searchOnlineTamilNadu(String query) async {
    final q = query.trim();
    if (q.length < 3) return const [];
    final cacheKey = q.toLowerCase();
    final cached = _searchCache[cacheKey];
    if (cached != null) return cached;

    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?format=jsonv2&q=${Uri.encodeQueryComponent('$q, Tamil Nadu, India')}&addressdetails=1&limit=6&countrycodes=in',
      );
      final resp = await http.get(
        uri,
        headers: {'User-Agent': 'PGApp/1.0 (TamilNadu)'},
      ).timeout(const Duration(seconds: 4));

      if (resp.statusCode == 200) {
        final list = jsonDecode(resp.body) as List<dynamic>;
        final results = <TamilNaduLocation>[];
        for (final raw in list) {
          final map = raw as Map<String, dynamic>;
          final lat = double.tryParse(map['lat']?.toString() ?? '');
          final lng = double.tryParse(map['lon']?.toString() ?? '');
          if (lat == null || lng == null) continue;
          final addr = map['address'] as Map<String, dynamic>? ?? {};
          final rawDist = _firstNonEmpty([
            addr['state_district']?.toString(),
            addr['county']?.toString(),
          ]);
          final nearest = TamilNaduLocations.nearestLocation(lat, lng, maxDistanceKm: 60);
          final district = TamilNaduLocations.normalizeDistrict(rawDist) ??
              nearest?.district ??
              rawDist;
          if (district.isEmpty) continue;
          final name = _firstNonEmpty([
            addr['suburb']?.toString(),
            addr['neighbourhood']?.toString(),
            addr['town']?.toString(),
            addr['village']?.toString(),
            addr['city']?.toString(),
            map['name']?.toString(),
          ]);
          final city = _firstNonEmpty([
            addr['city']?.toString(),
            addr['town']?.toString(),
            addr['village']?.toString(),
            nearest?.city,
            district,
          ]);
          final pin = _clean(addr['postcode']?.toString());
          results.add(
            TamilNaduLocation(
              name: name.isNotEmpty ? name : city,
              city: city,
              district: district,
              pincode: pin.isNotEmpty ? pin : (nearest?.pincode ?? ''),
              latitude: lat,
              longitude: lng,
            ),
          );
        }
        if (results.isNotEmpty) {
          if (_searchCache.length >= _maxGeoCacheEntries) {
            _searchCache.remove(_searchCache.keys.first);
          }
          _searchCache[cacheKey] = results;
          return results;
        }
      }
    } catch (_) {
      // Fallback to native geocoding
    }

    try {
      final locs = await locationFromAddress('$q, Tamil Nadu, India')
          .timeout(const Duration(seconds: 4));
      if (locs.isNotEmpty) {
        final first = locs.first;
        final info = await reverseGeocodeDetailed(first.latitude, first.longitude);
        final district = TamilNaduLocations.normalizeDistrict(info.district) ??
            info.district;
        if (district.isNotEmpty) {
          return [
            TamilNaduLocation(
              name: info.locality.isNotEmpty ? info.locality : q,
              city: info.city.isNotEmpty ? info.city : district,
              district: district,
              pincode: info.pincode,
              latitude: first.latitude,
              longitude: first.longitude,
            ),
          ];
        }
      }
    } catch (_) {}

    return const [];
  }

  String _clean(String? s) => (s ?? '').trim();

  String _firstNonEmpty(List<String?> candidates) {
    for (final c in candidates) {
      final val = (c ?? '').trim();
      if (val.isNotEmpty && !RegExp(r'^\d+$').hasMatch(val)) {
        return val;
      }
    }
    return '';
  }
}
