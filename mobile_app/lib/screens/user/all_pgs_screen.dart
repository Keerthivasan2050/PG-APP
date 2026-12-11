import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/tamil_nadu_locations.dart';
import '../../providers/pg_provider.dart';
import '../../services/pg_service.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/pg_property_card.dart';
import '../../widgets/pg_shimmer_card.dart';
import '../../widgets/server_config_dialog.dart';
import '../../widgets/tamil_nadu_location_picker.dart';
import '../common/pg_details_screen.dart';

class AllPgsScreen extends StatefulWidget {
  const AllPgsScreen({super.key});

  @override
  State<AllPgsScreen> createState() => _AllPgsScreenState();
}

class _AllPgsScreenState extends State<AllPgsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 250) {
      context.read<PgProvider>().loadAllPgs(reset: false);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  static const List<double> _radii = [1, 2, 5, 10, 20, 50, 100];

  Future<void> _openLocationSheet() async {
    final pgProv = context.read<PgProvider>();
    final selection = await TamilNaduLocationPickerSheet.show(
      context,
      showRadiusSelector: true,
      showUseGpsButton: true,
      initialRadiusKm: pgProv.nearbyRadiusKm,
      initialDistrict: pgProv.district,
      onRadiusChanged: (r) => pgProv.setNearbyRadius(r),
      onUseCurrentGps: () => pgProv.refreshGpsLocation(),
    );

    if (selection != null && mounted) {
      await pgProv.setManualLocation(
        lat: selection.location.latitude,
        lng: selection.location.longitude,
        label: selection.location.displayLabel,
        locality: selection.location.name,
        city: selection.location.city,
        district: selection.location.district,
      );
    }
  }

  void _openFilterSheet() {
    final pgProv = context.read<PgProvider>();
    final current = pgProv.filters;

    String district = current.district;
    String location = current.location;
    final rawMinRent = (current.minRent ?? 4000).toDouble().clamp(4000.0, 25000.0);
    final rawMaxRent = (current.maxRent ?? 25000).toDouble().clamp(4000.0, 25000.0);
    RangeValues rentRange = RangeValues(
      rawMinRent <= rawMaxRent ? rawMinRent : rawMaxRent,
      rawMaxRent >= rawMinRent ? rawMaxRent : rawMinRent,
    );
    String? gender = current.gender;
    String? roomType = current.roomType;
    bool? foodAvailable = current.foodAvailable;
    final sharing = Set<String>.from(current.sharingTypes);
    final amenities = Set<String>.from(current.amenities);
    double? radiusKm = current.radiusKm ?? (pgProv.hasLocation ? pgProv.nearbyRadiusKm : null);
    String sort = current.sort;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.85,
          maxChildSize: 0.94,
          builder: (_, scrollController) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade400,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Filter & Sort PGs',
                        style: Theme.of(ctx).textTheme.titleLarge),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _searchCtrl.clear();
                        pgProv.clearFilters();
                      },
                      child: const Text('Clear All'),
                    ),
                  ],
                ),
                const Divider(),
                Expanded(
                  child: ListView(
                    controller: scrollController,
                    children: [
                      Text('Sort By',
                          style: Theme.of(ctx).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          ('latest', 'Latest'),
                          ('rent_asc', 'Rent: Low to High'),
                          ('rent_desc', 'Rent: High to Low'),
                          ('distance', 'Nearest First'),
                        ].map((s) {
                          return ChoiceChip(
                            label: Text(s.$2),
                            selected: sort == s.$1,
                            onSelected: (_) => setModalState(() => sort = s.$1),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text('Tamil Nadu District & Locality',
                          style: Theme.of(ctx).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: tamilNaduDistricts.contains(district) ? district : '',
                        decoration: const InputDecoration(
                          labelText: 'District (All 38 Districts)',
                          prefixIcon: Icon(Icons.map_outlined),
                        ),
                        items: [
                          const DropdownMenuItem(
                            value: '',
                            child: Text('All Tamil Nadu'),
                          ),
                          ...tamilNaduDistricts.map(
                            (d) => DropdownMenuItem(value: d, child: Text(d)),
                          ),
                        ],
                        onChanged: (v) {
                          setModalState(() {
                            district = v ?? '';
                            location = '';
                          });
                        },
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All Localities'),
                            selected: location.isEmpty,
                            onSelected: (_) =>
                                setModalState(() => location = ''),
                          ),
                          ...(district.isNotEmpty
                                  ? TamilNaduLocations.forDistrict(district)
                                  : TamilNaduLocations.popularHubs)
                              .map((l) => ChoiceChip(
                                    label: Text(l.name),
                                    selected: location == l.name,
                                    onSelected: (_) => setModalState(
                                        () => location = l.name),
                                  )),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Rent Range',
                              style: Theme.of(ctx).textTheme.titleMedium),
                          Text(
                            '₹${rentRange.start.round()} – ₹${rentRange.end.round()}',
                            style: const TextStyle(
                              color: AppColors.primaryIndigo,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      RangeSlider(
                        values: rentRange,
                        min: 4000,
                        max: 25000,
                        divisions: 21,
                        onChanged: (v) => setModalState(() => rentRange = v),
                      ),
                      const SizedBox(height: 12),
                      Text('Gender Category',
                          style: Theme.of(ctx).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['Boys', 'Girls', 'Unisex'].map((g) {
                          return ChoiceChip(
                            label: Text(g),
                            selected: gender == g,
                            onSelected: (sel) =>
                                setModalState(() => gender = sel ? g : null),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text('Room Type',
                          style: Theme.of(ctx).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: ['AC', 'Non-AC'].map((r) {
                          return ChoiceChip(
                            label: Text(r),
                            selected: roomType == r,
                            onSelected: (sel) =>
                                setModalState(() => roomType = sel ? r : null),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text('Food Availability',
                          style: Theme.of(ctx).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Any'),
                            selected: foodAvailable == null,
                            onSelected: (_) =>
                                setModalState(() => foodAvailable = null),
                          ),
                          ChoiceChip(
                            label: const Text('Food Included'),
                            selected: foodAvailable == true,
                            onSelected: (_) =>
                                setModalState(() => foodAvailable = true),
                          ),
                          ChoiceChip(
                            label: const Text('No Food'),
                            selected: foodAvailable == false,
                            onSelected: (_) =>
                                setModalState(() => foodAvailable = false),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('Sharing Type',
                          style: Theme.of(ctx).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          'Single',
                          'Double',
                          'Triple',
                          'Four Sharing'
                        ].map((s) {
                          return FilterChip(
                            label: Text(s),
                            selected: sharing.contains(s),
                            onSelected: (v) => setModalState(() {
                              if (v) {
                                sharing.add(s);
                              } else {
                                sharing.remove(s);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Text('Amenities',
                          style: Theme.of(ctx).textTheme.titleMedium),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          'Wi-Fi',
                          'Washing Machine',
                          'Parking',
                          'Power Backup',
                          'CCTV',
                          'Housekeeping',
                          'RO Water',
                          'Attached Bath',
                          'Gym',
                          'Study Room',
                        ].map((a) {
                          return FilterChip(
                            label: Text(a),
                            selected: amenities.contains(a),
                            onSelected: (v) => setModalState(() {
                              if (v) {
                                amenities.add(a);
                              } else {
                                amenities.remove(a);
                              }
                            }),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Distance Radius',
                              style: Theme.of(ctx).textTheme.titleMedium),
                          Text(
                            radiusKm == null
                                ? 'All Tamil Nadu'
                                : 'Within ${radiusKm!.round()} km',
                            style: const TextStyle(
                              color: AppColors.primaryIndigo,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('All TN'),
                            selected: radiusKm == null,
                            onSelected: (_) =>
                                setModalState(() => radiusKm = null),
                          ),
                          ..._radii.map((r) => ChoiceChip(
                                label: Text('${r.toInt()} km'),
                                selected: radiusKm == r,
                                onSelected: (_) =>
                                    setModalState(() => radiusKm = r),
                              )),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      pgProv.applyFilters(
                        PgFilterParams(
                          search: _searchCtrl.text,
                          location: location,
                          district: district,
                          minRent: rentRange.start.round() > 4000
                              ? rentRange.start.round()
                              : null,
                          maxRent: rentRange.end.round() < 25000
                              ? rentRange.end.round()
                              : null,
                          gender: gender,
                          roomType: roomType,
                          foodAvailable: foodAvailable,
                          sharingTypes: sharing.toList(),
                          amenities: amenities.toList(),
                          radiusKm: radiusKm,
                          sort: sort,
                        ),
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryIndigo,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Apply Filters',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pgProv = context.watch<PgProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('All PG Hostels (${pgProv.totalPgs})'),
        actions: [
          IconButton(
            tooltip: pgProv.isGridView ? 'List View' : 'Grid View',
            onPressed: pgProv.toggleGridView,
            icon: Icon(
              pgProv.isGridView ? Icons.view_agenda_outlined : Icons.grid_view,
            ),
          ),
          IconButton(
            tooltip: 'Filter & Sort',
            onPressed: _openFilterSheet,
            icon: Badge(
              isLabelVisible: pgProv.filters.hasActiveFilters,
              child: const Icon(Icons.tune_rounded),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: _openLocationSheet,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).brightness ==
                                    Brightness.dark
                                ? AppColors.darkSurface
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                pgProv.isGpsAvailable
                                    ? Icons.gps_fixed
                                    : Icons.location_on,
                                size: 17,
                                color: pgProv.isGpsAvailable
                                    ? AppColors.emeraldGreen
                                    : AppColors.coralPink,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${pgProv.locationLabel} • ${pgProv.nearbyRadiusKm.toInt()} km',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppColors.darkPrimaryText
                                        : const Color(0xFF0F172A),
                                  ),
                                ),
                              ),
                              const Text(
                                'Change',
                                style: TextStyle(
                                  color: AppColors.primaryIndigo,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Refresh GPS Location',
                      onPressed: pgProv.isDetectingLocation
                          ? null
                          : () => pgProv.refreshGpsLocation(),
                      icon: pgProv.isDetectingLocation
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.my_location, size: 19),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _searchCtrl,
                  onChanged: pgProv.updateSearchDebounced,
                  decoration: InputDecoration(
                    hintText: 'Search PG, district, locality, PIN or Wi-Fi...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_searchCtrl.text.isNotEmpty ||
                            pgProv.filters.hasActiveFilters)
                          IconButton(
                            tooltip: 'Clear filters',
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              pgProv.clearFilters();
                            },
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => pgProv.loadAllPgs(reset: true, forceRefresh: true),
              child: pgProv.loadingAll
                  ? ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        PgShimmerCard(),
                        PgShimmerCard(),
                        PgShimmerCard(),
                      ],
                    )
                  : pgProv.allError != null
                      ? EmptyStateView(
                          icon: Icons.cloud_off,
                          title: 'Could not load PGs',
                          subtitle: pgProv.allError!,
                          actionLabel: 'Retry',
                          onAction: () => pgProv.loadAllPgs(reset: true),
                          secondaryActionLabel: 'Server Settings',
                          onSecondaryAction: () async {
                            final changed =
                                await ServerConfigDialog.show(context);
                            if (changed && context.mounted) {
                              pgProv.loadAllPgs(reset: true);
                            }
                          },
                        )
                      : pgProv.allPgs.isEmpty
                          ? EmptyStateView(
                              icon: Icons.search_off_rounded,
                              title: 'No PGs available near your location',
                              subtitle: pgProv.hasLocation
                                  ? 'No PG hostels matched within ${pgProv.nearbyRadiusKm.toInt()} km of ${pgProv.locationLabel}. Try expanding your search radius or changing location.'
                                  : 'Try clearing filters or selecting a Tamil Nadu location.',
                              actionLabel: pgProv.nextLargerRadiusKm != null
                                  ? 'Increase Radius to ${pgProv.nextLargerRadiusKm!.toInt()} km'
                                  : 'Change Location',
                              onAction: pgProv.nextLargerRadiusKm != null
                                  ? () => pgProv.increaseNearbyRadius()
                                  : _openLocationSheet,
                              secondaryActionLabel: 'Clear Filters',
                              onSecondaryAction: () {
                                _searchCtrl.clear();
                                pgProv.clearFilters();
                              },
                            )
                          : pgProv.isGridView
                              ? GridView.builder(
                                  controller: _scrollCtrl,
                                  padding: const EdgeInsets.all(16),
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    crossAxisSpacing: 12,
                                    mainAxisSpacing: 12,
                                    childAspectRatio: 0.64,
                                  ),
                                  itemCount: pgProv.allPgs.length,
                                  itemBuilder: (_, idx) {
                                    final pg = pgProv.allPgs[idx];
                                    return PgPropertyCard(
                                      pg: pg,
                                      compact: true,
                                      heroTagPrefix: 'all_grid',
                                      isSelectedForCompare:
                                          pgProv.compareIds.contains(pg.id),
                                      onToggleFavourite: () =>
                                          pgProv.toggleFavourite(pg),
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PgDetailsScreen(
                                            initialPg: pg,
                                            heroTagPrefix: 'all_grid',
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                )
                              : ListView.builder(
                                  controller: _scrollCtrl,
                                  padding: const EdgeInsets.all(16),
                                  itemCount: pgProv.allPgs.length +
                                      (pgProv.loadingMore ? 1 : 0) +
                                      (pgProv.allPgs.any((p) => p.isExternal) ? 1 : 0),
                                  itemBuilder: (_, idx) {
                                    if (idx == pgProv.allPgs.length &&
                                        pgProv.allPgs.any((p) => p.isExternal)) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 10),
                                        child: Text(
                                          'Public listings © OpenStreetMap contributors (ODbL).',
                                          textAlign: TextAlign.center,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      );
                                    }
                                    if (idx >= pgProv.allPgs.length) {
                                      return const Padding(
                                        padding: EdgeInsets.all(16),
                                        child: Center(
                                            child: CircularProgressIndicator()),
                                      );
                                    }
                                    final pg = pgProv.allPgs[idx];
                                    return PgPropertyCard(
                                      pg: pg,
                                      heroTagPrefix: 'all_list',
                                      isSelectedForCompare:
                                          pgProv.compareIds.contains(pg.id),
                                      onToggleFavourite: () =>
                                          pgProv.toggleFavourite(pg),
                                      onToggleCompare: () => pgProv
                                          .toggleCompareSelection(pg.id),
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => PgDetailsScreen(
                                            initialPg: pg,
                                            heroTagPrefix: 'all_list',
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
            ),
          ),
        ],
      ),
    );
  }
}
