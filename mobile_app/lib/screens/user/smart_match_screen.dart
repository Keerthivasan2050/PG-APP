import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/tamil_nadu_locations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/pg_property_card.dart';
import '../../widgets/server_config_dialog.dart';
import '../../widgets/smart_match_gauge.dart';
import '../../widgets/tamil_nadu_location_picker.dart';
import '../common/pg_details_screen.dart';

class SmartMatchScreen extends StatefulWidget {
  const SmartMatchScreen({super.key});

  @override
  State<SmartMatchScreen> createState() => _SmartMatchScreenState();
}

class _SmartMatchScreenState extends State<SmartMatchScreen> {
  RangeValues _budget = const RangeValues(6000, 14000);
  String _preferredLocation = '';
  double? _preferredLat;
  double? _preferredLng;
  String _roomType = 'AC';
  bool? _foodPreferred = true;
  final Set<String> _sharing = {'Single', 'Double'};
  final Set<String> _amenities = {'Wi-Fi', 'Washing Machine', 'Parking'};
  bool _saveToProfile = true;

  @override
  void initState() {
    super.initState();
    final prefs = context.read<AuthProvider>().user?.preferences;
    final pgProv = context.read<PgProvider>();
    if (prefs != null) {
      final rawMin = prefs.budgetMin.toDouble().clamp(4000.0, 25000.0);
      final rawMax = prefs.budgetMax.toDouble().clamp(4000.0, 25000.0);
      _budget = RangeValues(
        rawMin <= rawMax ? rawMin : rawMax,
        rawMax >= rawMin ? rawMax : rawMin,
      );
      if (prefs.preferredLocation.isNotEmpty) {
        _preferredLocation = prefs.preferredLocation;
        _preferredLat = prefs.preferredLatitude;
        _preferredLng = prefs.preferredLongitude;
      }
      _roomType = prefs.preferredRoomType;
      _foodPreferred = prefs.preferredFood;
      if (prefs.preferredSharing.isNotEmpty) {
        _sharing
          ..clear()
          ..addAll(prefs.preferredSharing);
      }
      if (prefs.preferredAmenities.isNotEmpty) {
        _amenities
          ..clear()
          ..addAll(prefs.preferredAmenities);
      }
    }
    if (_preferredLocation.isEmpty && pgProv.hasLocation) {
      _preferredLocation = pgProv.locality.isNotEmpty
          ? pgProv.locality
          : (pgProv.city.isNotEmpty ? pgProv.city : pgProv.locationLabel);
      _preferredLat = pgProv.latitude;
      _preferredLng = pgProv.longitude;
    }
    Future.microtask(_findMatches);
  }

  Future<void> _pickPreferredLocation() async {
    final pgProv = context.read<PgProvider>();
    final sel = await TamilNaduLocationPickerSheet.show(
      context,
      showRadiusSelector: false,
      showUseGpsButton: true,
      initialDistrict: pgProv.district,
      onUseCurrentGps: () async {
        await pgProv.refreshGpsLocation();
        if (mounted && pgProv.hasLocation) {
          setState(() {
            _preferredLocation = pgProv.locality.isNotEmpty
                ? pgProv.locality
                : pgProv.locationLabel;
            _preferredLat = pgProv.latitude;
            _preferredLng = pgProv.longitude;
          });
        }
      },
    );
    if (sel != null && mounted) {
      setState(() {
        _preferredLocation = sel.location.name;
        _preferredLat = sel.location.latitude;
        _preferredLng = sel.location.longitude;
      });
    }
  }

  Future<void> _findMatches() async {
    final matchedLoc = _preferredLat == null && _preferredLocation.isNotEmpty
        ? TamilNaduLocations.search(_preferredLocation).firstOrNull
        : null;

    await context.read<PgProvider>().runSmartMatch({
      'budgetMin': _budget.start.round(),
      'budgetMax': _budget.end.round(),
      'preferredLocation': _preferredLocation,
      'preferredLatitude': _preferredLat ?? matchedLoc?.latitude,
      'preferredLongitude': _preferredLng ?? matchedLoc?.longitude,
      'preferredRoomType': _roomType,
      'preferredFood': _foodPreferred,
      'preferredSharing': _sharing.toList(),
      'preferredAmenities': _amenities.toList(),
      'savePreferences': _saveToProfile,
    });
  }

  @override
  Widget build(BuildContext context) {
    final pgProv = context.watch<PgProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Smart PG Match')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppColors.smartMatchGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_awesome, color: Colors.white),
                    SizedBox(width: 8),
                    Text(
                      'Transparent Compatibility Scoring',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6),
                Text(
                  'Weighted rule-based scoring: Budget (30 pts) + Location (25 pts) + Room Type (15 pts) + Food (10 pts) + Sharing (10 pts) + Amenities (10 pts).',
                  style: TextStyle(color: Colors.white, fontSize: 12.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Monthly Budget',
                          style: Theme.of(context).textTheme.titleMedium),
                      Text(
                        '₹${_budget.start.round()} – ₹${_budget.end.round()}',
                        style: const TextStyle(
                          color: AppColors.primaryIndigo,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  RangeSlider(
                    values: _budget,
                    min: 4000,
                    max: 25000,
                    divisions: 21,
                    onChanged: (v) => setState(() => _budget = v),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: _pickPreferredLocation,
                    borderRadius: BorderRadius.circular(16),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Preferred Tamil Nadu Location',
                        prefixIcon: Icon(Icons.location_city),
                        suffixIcon: Icon(Icons.search),
                      ),
                      child: Text(
                        _preferredLocation.isNotEmpty
                            ? _preferredLocation
                            : 'Tap to choose district, city or locality',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Room Type',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: ['Any', 'AC', 'Non-AC'].map((r) {
                      return ChoiceChip(
                        label: Text(r),
                        selected: _roomType == r,
                        onSelected: (_) => setState(() => _roomType = r),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text('Food Preference',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Any'),
                        selected: _foodPreferred == null,
                        onSelected: (_) => setState(() => _foodPreferred = null),
                      ),
                      ChoiceChip(
                        label: const Text('Food Included'),
                        selected: _foodPreferred == true,
                        onSelected: (_) => setState(() => _foodPreferred = true),
                      ),
                      ChoiceChip(
                        label: const Text('No Food'),
                        selected: _foodPreferred == false,
                        onSelected: (_) =>
                            setState(() => _foodPreferred = false),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Sharing Type',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    children: ['Single', 'Double', 'Triple', 'Four Sharing']
                        .map((s) {
                      return FilterChip(
                        label: Text(s),
                        selected: _sharing.contains(s),
                        onSelected: (v) => setState(() {
                          if (v) {
                            _sharing.add(s);
                          } else {
                            _sharing.remove(s);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  Text('Must-have Amenities',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      'Wi-Fi',
                      'Washing Machine',
                      'Parking',
                      'Power Backup',
                      'CCTV',
                      'Gym',
                    ].map((a) {
                      return FilterChip(
                        label: Text(a),
                        selected: _amenities.contains(a),
                        onSelected: (v) => setState(() {
                          if (v) {
                            _amenities.add(a);
                          } else {
                            _amenities.remove(a);
                          }
                        }),
                      );
                    }).toList(),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Save preferences to my profile'),
                    value: _saveToProfile,
                    onChanged: (v) => setState(() => _saveToProfile = v),
                  ),
                  const SizedBox(height: 8),
                  GradientButton(
                    label: 'Calculate Smart Matches',
                    icon: Icons.auto_awesome,
                    gradient: AppColors.smartMatchGradient,
                    isLoading: pgProv.loadingSmartMatch,
                    onPressed: _findMatches,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          Text(
            'Ranked Recommendations (${pgProv.smartMatchPgs.length})',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),

          if (pgProv.loadingSmartMatch)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: CircularProgressIndicator(),
              ),
            )
          else if (pgProv.smartMatchError != null)
            EmptyStateView(
              icon: Icons.wifi_off_rounded,
              title: 'Could not calculate matches',
              subtitle: pgProv.smartMatchError!,
              actionLabel: 'Retry',
              onAction: _findMatches,
              secondaryActionLabel: 'Server Settings',
              onSecondaryAction: () async {
                final changed = await ServerConfigDialog.show(context);
                if (changed && context.mounted) {
                  _findMatches();
                }
              },
            )
          else
            ...pgProv.smartMatchPgs.map((pg) {
              return Column(
                children: [
                  if (pg.smartMatch != null)
                    Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: SmartMatchGauge(
                          match: pg.smartMatch!,
                          size: 74,
                          showBreakdown: true,
                        ),
                      ),
                    ),
                  PgPropertyCard(
                    pg: pg,
                    heroTagPrefix: 'smart',
                    onToggleFavourite: () => pgProv.toggleFavourite(pg),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => PgDetailsScreen(
                          initialPg: pg,
                          heroTagPrefix: 'smart',
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }),
        ],
      ),
    );
  }
}
