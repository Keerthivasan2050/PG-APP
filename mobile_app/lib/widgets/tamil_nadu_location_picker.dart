import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../constants/tamil_nadu_locations.dart';
import '../services/location_service.dart';

class TamilNaduLocationSelection {
  final TamilNaduLocation location;
  final double? radiusKm;
  final bool useGps;

  const TamilNaduLocationSelection({
    required this.location,
    this.radiusKm,
    this.useGps = false,
  });
}

class TamilNaduLocationPickerSheet extends StatefulWidget {
  final bool showRadiusSelector;
  final bool showUseGpsButton;
  final double initialRadiusKm;
  final String? initialDistrict;
  final ValueChanged<double>? onRadiusChanged;
  final Future<void> Function()? onUseCurrentGps;

  const TamilNaduLocationPickerSheet({
    super.key,
    this.showRadiusSelector = true,
    this.showUseGpsButton = true,
    this.initialRadiusKm = 5.0,
    this.initialDistrict,
    this.onRadiusChanged,
    this.onUseCurrentGps,
  });

  static Future<TamilNaduLocationSelection?> show(
    BuildContext context, {
    bool showRadiusSelector = true,
    bool showUseGpsButton = true,
    double initialRadiusKm = 5.0,
    String? initialDistrict,
    ValueChanged<double>? onRadiusChanged,
    Future<void> Function()? onUseCurrentGps,
  }) {
    return showModalBottomSheet<TamilNaduLocationSelection>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => TamilNaduLocationPickerSheet(
        showRadiusSelector: showRadiusSelector,
        showUseGpsButton: showUseGpsButton,
        initialRadiusKm: initialRadiusKm,
        initialDistrict: initialDistrict,
        onRadiusChanged: onRadiusChanged,
        onUseCurrentGps: onUseCurrentGps,
      ),
    );
  }

  @override
  State<TamilNaduLocationPickerSheet> createState() =>
      _TamilNaduLocationPickerSheetState();
}

class _TamilNaduLocationPickerSheetState
    extends State<TamilNaduLocationPickerSheet> {
  static const List<double> _radii = [1, 2, 5, 10, 20, 50, 100];

  final TextEditingController _searchCtrl = TextEditingController();
  final LocationService _locationService = LocationService();

  late int _radiusIndex;
  String? _selectedDistrict;
  List<TamilNaduLocation> _onlineResults = const [];
  bool _searchingOnline = false;
  Timer? _onlineDebounce;

  @override
  void initState() {
    super.initState();
    _selectedDistrict =
        TamilNaduLocations.normalizeDistrict(widget.initialDistrict);
    _radiusIndex = _nearestRadiusIndex(widget.initialRadiusKm);
  }

  int _nearestRadiusIndex(double km) {
    int bestIdx = 2; // 5 km
    double bestDiff = double.infinity;
    for (int i = 0; i < _radii.length; i++) {
      final diff = (_radii[i] - km).abs();
      if (diff < bestDiff) {
        bestDiff = diff;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  @override
  void dispose() {
    _onlineDebounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    setState(() {});
    _onlineDebounce?.cancel();
    final trimmed = val.trim();
    if (trimmed.length < 3) {
      if (_onlineResults.isNotEmpty) {
        setState(() => _onlineResults = const []);
      }
      return;
    }

    final localMatches = TamilNaduLocations.search(
      trimmed,
      district: _selectedDistrict,
    );
    if (localMatches.length >= 3) {
      if (_onlineResults.isNotEmpty) {
        setState(() => _onlineResults = const []);
      }
      return;
    }

    _onlineDebounce = Timer(const Duration(milliseconds: 500), () async {
      if (!mounted) return;
      setState(() => _searchingOnline = true);
      final remote = await _locationService.searchOnlineTamilNadu(trimmed);
      if (!mounted) return;
      setState(() {
        _onlineResults = remote;
        _searchingOnline = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final query = _searchCtrl.text.trim();
    final localMatches = TamilNaduLocations.search(
      query,
      district: _selectedDistrict,
    );

    final combined = <TamilNaduLocation>[
      ...localMatches,
      ..._onlineResults.where((r) => !localMatches.any(
            (l) =>
                l.name.toLowerCase() == r.name.toLowerCase() &&
                l.district.toLowerCase() == r.district.toLowerCase(),
          )),
    ];

    final currentRadius = _radii[_radiusIndex];
    final titleColor = isDark ? AppColors.darkPrimaryText : const Color(0xFF0F172A);
    final subColor = isDark ? AppColors.darkSecondaryText : const Color(0xFF334155);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      maxChildSize: 0.95,
      minChildSize: 0.55,
      builder: (ctx, scrollController) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          12,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 18,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Tamil Nadu Location Search',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          color: titleColor,
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),

            if (widget.showUseGpsButton && widget.onUseCurrentGps != null) ...[
              const SizedBox(height: 6),
              Material(
                color: AppColors.oceanBlue.withValues(alpha: isDark ? 0.2 : 0.1),
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.oceanBlue,
                    child: Icon(Icons.my_location, color: Colors.white),
                  ),
                  title: Text(
                    'Use Current GPS Location',
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Detects live coordinates anywhere in Tamil Nadu',
                    style: TextStyle(color: subColor, fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.pop(ctx);
                    unawaited(widget.onUseCurrentGps!());
                  },
                ),
              ),
            ],

            if (widget.showRadiusSelector) ...[
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Search Radius',
                    style: TextStyle(
                      color: titleColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 14.5,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryIndigo.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${currentRadius.toInt()} km',
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFFA5B4FC)
                            : AppColors.primaryIndigo,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              Slider(
                value: _radiusIndex.toDouble(),
                min: 0,
                max: (_radii.length - 1).toDouble(),
                divisions: _radii.length - 1,
                label: '${currentRadius.toInt()} km',
                onChanged: (v) {
                  final idx = v.round().clamp(0, _radii.length - 1);
                  setState(() => _radiusIndex = idx);
                },
                onChangeEnd: (v) {
                  final idx = v.round().clamp(0, _radii.length - 1);
                  widget.onRadiusChanged?.call(_radii[idx]);
                },
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(_radii.length, (i) {
                    final km = _radii[i].toInt();
                    final selected = i == _radiusIndex;
                    return Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ChoiceChip(
                        label: Text(
                          '$km km',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? Colors.white
                                : (isDark
                                    ? AppColors.darkPrimaryText
                                    : const Color(0xFF0F172A)),
                          ),
                        ),
                        selected: selected,
                        onSelected: (_) {
                          setState(() => _radiusIndex = i);
                          widget.onRadiusChanged?.call(_radii[i]);
                        },
                      ),
                    );
                  }),
                ),
              ),
            ],

            const SizedBox(height: 12),
            TextField(
              controller: _searchCtrl,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search district, city, town, locality or PIN code...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_searchingOnline)
                      const Padding(
                        padding: EdgeInsets.only(right: 8),
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    if (_searchCtrl.text.isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _onlineResults = const []);
                        },
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),

            DropdownButtonFormField<String?>(
              initialValue: _selectedDistrict,
              decoration: const InputDecoration(
                labelText: 'Filter by District (38 Tamil Nadu Districts)',
                prefixIcon: Icon(Icons.map_outlined),
              ),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text(
                    'All 38 Tamil Nadu Districts',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                ...tamilNaduDistricts.map(
                  (d) => DropdownMenuItem<String?>(
                    value: d,
                    child: Text(
                      d,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
              onChanged: (val) {
                setState(() => _selectedDistrict = val);
              },
            ),
            const SizedBox(height: 10),

            if (query.isEmpty && _selectedDistrict == null) ...[
              Text(
                'Popular Tamil Nadu Cities',
                style: TextStyle(
                  color: titleColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: TamilNaduLocations.popularHubs.map((loc) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: const Icon(
                          Icons.location_on,
                          size: 16,
                          color: AppColors.coralPink,
                        ),
                        backgroundColor: isDark
                            ? const Color(0xFF334155)
                            : const Color(0xFFF1F5F9),
                        label: Text(
                          loc.name,
                          style: TextStyle(
                            color: isDark
                                ? Colors.white
                                : const Color(0xFF0F172A),
                            fontWeight: FontWeight.w700,
                            fontSize: 13.5,
                          ),
                        ),
                        onPressed: () {
                          Navigator.pop(
                            ctx,
                            TamilNaduLocationSelection(
                              location: loc,
                              radiusKm: currentRadius,
                            ),
                          );
                        },
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),
            ],

            Expanded(
              child: combined.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          _searchingOnline
                              ? 'Searching Tamil Nadu locations...'
                              : 'No matching Tamil Nadu town, locality, or PIN found.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: subColor),
                        ),
                      ),
                    )
                  : ListView.separated(
                      controller: scrollController,
                      itemCount: combined.length,
                      separatorBuilder: (_, _) => const Divider(height: 1),
                      itemBuilder: (_, idx) {
                        final loc = combined[idx];
                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isDark
                                ? const Color(0xFF312E81)
                                : const Color(0xFFEEF2FF),
                            child: Icon(
                              loc.isDistrictHQ
                                  ? Icons.location_city_rounded
                                  : Icons.place_rounded,
                              color: isDark
                                  ? const Color(0xFFA5B4FC)
                                  : AppColors.primaryIndigo,
                              size: 20,
                            ),
                          ),
                          title: Text(
                            loc.displayLabel,
                            style: TextStyle(
                              color: titleColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          subtitle: Text(
                            loc.fullSubtitle,
                            style: TextStyle(
                              color: subColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 12.5,
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.pop(
                              ctx,
                              TamilNaduLocationSelection(
                                location: loc,
                                radiusKm: currentRadius,
                              ),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
