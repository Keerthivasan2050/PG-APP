import 'tamil_nadu_locations.dart';

/// Backwards-compatible alias referencing Chennai entries inside [tamilNaduLocations].
@Deprecated('Use tamilNaduLocations and tamilNaduDistricts instead.')
class ChennaiLocality {
  final String name;
  final double latitude;
  final double longitude;

  const ChennaiLocality({
    required this.name,
    required this.latitude,
    required this.longitude,
  });
}

@Deprecated('Use tamilNaduLocations instead.')
final List<ChennaiLocality> chennaiLocalities = tamilNaduLocations
    .where((l) => l.city == 'Chennai')
    .map(
      (l) => ChennaiLocality(
        name: l.name,
        latitude: l.latitude,
        longitude: l.longitude,
      ),
    )
    .toList();
