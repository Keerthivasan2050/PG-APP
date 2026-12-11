import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../providers/auth_provider.dart';
import '../../providers/pg_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/location_service.dart';
import '../../services/pg_service.dart';
import '../../widgets/daily_quote_banner.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/pg_property_card.dart';
import '../../widgets/pg_shimmer_card.dart';
import '../../widgets/server_config_dialog.dart';
import '../../widgets/tamil_nadu_location_picker.dart';
import '../common/notifications_screen.dart';
import '../common/pg_details_screen.dart';
import 'rent_calculator_screen.dart';
import 'smart_match_screen.dart';

class UserHomeScreen extends StatefulWidget {
  final VoidCallback onExploreAllTap;

  const UserHomeScreen({super.key, required this.onExploreAllTap});

  @override
  State<UserHomeScreen> createState() => _UserHomeScreenState();
}

class _UserHomeScreenState extends State<UserHomeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _pulseCtrl;
  late final Animation<double> _pulseScale;
  late final PageController _promoCtrl;
  bool _wasDetecting = false;
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _promoCtrl = PageController(viewportFraction: 0.92);
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _pulseScale = Tween(begin: 1.0, end: 1.18).animate(_pulseCtrl);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (resumed == _appResumed) return;
    _appResumed = resumed;
    if (!resumed) {
      _pulseCtrl.stop();
    } else if (_wasDetecting && !_pulseCtrl.isAnimating) {
      _pulseCtrl.repeat(reverse: true);
    }
  }

  void _syncPulseAnimation(bool detecting) {
    if (detecting == _wasDetecting) return;
    _wasDetecting = detecting;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (detecting && _appResumed) {
        if (!_pulseCtrl.isAnimating) {
          _pulseCtrl.repeat(reverse: true);
        }
      } else {
        _pulseCtrl.stop();
        _pulseCtrl.value = 0;
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _promoCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _openLocationPicker() async {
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

  @override
  Widget build(BuildContext context) {
    final fullName = context.select<AuthProvider, String?>(
      (a) => a.user?.name,
    );
    final pgProv = context.watch<PgProvider>();
    _syncPulseAnimation(pgProv.isDetectingLocation);
    final lang = context.select<ThemeProvider, String>((t) => t.language);
    final firstName = (fullName ?? 'Explorer').split(' ').first;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locationTextColor =
        isDark ? AppColors.darkPrimaryText : const Color(0xFF0F172A);

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () => pgProv.initializeHome(
          detectLocation: false,
          forceRefresh: true,
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            // Header: Greeting + Current Location Indicator + Refresh GPS + Notifications
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_greeting()}, $firstName',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Flexible(
                            child: InkWell(
                              onTap: _openLocationPicker,
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColors.darkSurface
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: pgProv.hasLocation
                                        ? AppColors.oceanBlue.withValues(alpha: 0.3)
                                        : AppColors.goldenAmber.withValues(alpha: 0.5),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ScaleTransition(
                                      scale: _pulseScale,
                                      child: Icon(
                                        pgProv.isGpsAvailable
                                            ? Icons.gps_fixed
                                            : pgProv.hasLocation
                                                ? Icons.location_on
                                                : Icons.location_off,
                                        color: pgProv.isGpsAvailable
                                            ? AppColors.emeraldGreen
                                            : pgProv.hasLocation
                                                ? AppColors.coralPink
                                                : AppColors.goldenAmber,
                                        size: 16,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        pgProv.locationLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: locationTextColor,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      AppStrings.tr('change_location', lang),
                                      style: TextStyle(
                                        color: isDark
                                            ? const Color(0xFFA5B4FC)
                                            : AppColors.primaryIndigo,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          SizedBox(
                            width: 36,
                            height: 36,
                            child: IconButton.filledTonal(
                              padding: EdgeInsets.zero,
                              tooltip: AppStrings.tr('refresh_location', lang),
                              onPressed: pgProv.isDetectingLocation
                                  ? null
                                  : () => pgProv.refreshGpsLocation(),
                              icon: pgProv.isDetectingLocation
                                  ? const SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.my_location, size: 18),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const NotificationsScreen()),
                    );
                  },
                  icon: const Icon(Icons.notifications_outlined),
                ),
              ],
            ),

            if (pgProv.locationWarning != null) ...[
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.goldenAmber.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppColors.goldenAmber.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.info_outline,
                            color: AppColors.goldenAmber, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            pgProv.locationWarning!,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: locationTextColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      children: [
                        if (pgProv.locationStatus ==
                            LocationStatus.serviceDisabled)
                          TextButton(
                            onPressed: pgProv.openLocationSettings,
                            child: const Text('GPS Settings'),
                          )
                        else if (pgProv.locationStatus ==
                            LocationStatus.permissionDeniedForever)
                          TextButton(
                            onPressed: pgProv.openAppSettings,
                            child: const Text('App Settings'),
                          )
                        else
                          TextButton(
                            onPressed: pgProv.isDetectingLocation
                                ? null
                                : pgProv.refreshGpsLocation,
                            child: const Text('Retry GPS'),
                          ),
                        TextButton(
                          onPressed: _openLocationPicker,
                          child: const Text('Select Tamil Nadu Location'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),

            // Interactive Search Bar
            GestureDetector(
              onTap: widget.onExploreAllTap,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: AppColors.primaryIndigo.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.search, color: AppColors.primaryIndigo),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        AppStrings.tr('search_hint', lang),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 13.5,
                            ),
                      ),
                    ),
                    const Icon(Icons.tune_rounded,
                        color: AppColors.secondaryText, size: 20),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Daily Motivational Quote
            RepaintBoundary(child: DailyQuoteBanner(quote: pgProv.dailyQuote)),

            const SizedBox(height: 16),

            // Colourful Promotional Banners (Smart Match + Budget Calculator)
            RepaintBoundary(
              child: SizedBox(
                height: 132,
                child: PageView(
                  controller: _promoCtrl,
                  padEnds: false,
                children: [
                  _PromoBanner(
                    title: 'Smart PG Match',
                    subtitle:
                        'Get a transparent weighted score based on your budget, locality & food habits.',
                    cta: 'Find My Match',
                    gradient: AppColors.smartMatchGradient,
                    icon: Icons.auto_awesome_rounded,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SmartMatchScreen()),
                    ),
                  ),
                  _PromoBanner(
                    title: 'Monthly Budget Calculator',
                    subtitle:
                        'Plan PG rent, AC charges, deposit & commute before you book.',
                    cta: 'Calculate Budget',
                    gradient: AppColors.ownerGradient,
                    icon: Icons.calculate_rounded,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const RentCalculatorScreen()),
                    ),
                  ),
                ],
              ),
              ),
            ),

            const SizedBox(height: 18),

            // Category Shortcuts
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CategoryShortcut(
                    label: 'Boys PG',
                    icon: Icons.man_rounded,
                    color: AppColors.oceanBlue,
                    onTap: () {
                      pgProv.applyFilters(PgFilterParams(
                        gender: 'Boys',
                        lat: pgProv.latitude,
                        lng: pgProv.longitude,
                        radiusKm: pgProv.hasLocation ? pgProv.nearbyRadiusKm : null,
                        sort: pgProv.hasLocation ? 'distance' : 'latest',
                      ));
                      widget.onExploreAllTap();
                    },
                  ),
                  _CategoryShortcut(
                    label: 'Girls PG',
                    icon: Icons.woman_rounded,
                    color: AppColors.coralPink,
                    onTap: () {
                      pgProv.applyFilters(PgFilterParams(
                        gender: 'Girls',
                        lat: pgProv.latitude,
                        lng: pgProv.longitude,
                        radiusKm: pgProv.hasLocation ? pgProv.nearbyRadiusKm : null,
                        sort: pgProv.hasLocation ? 'distance' : 'latest',
                      ));
                      widget.onExploreAllTap();
                    },
                  ),
                  _CategoryShortcut(
                    label: 'Unisex',
                    icon: Icons.groups_rounded,
                    color: AppColors.royalPurple,
                    onTap: () {
                      pgProv.applyFilters(PgFilterParams(
                        gender: 'Unisex',
                        lat: pgProv.latitude,
                        lng: pgProv.longitude,
                        radiusKm: pgProv.hasLocation ? pgProv.nearbyRadiusKm : null,
                        sort: pgProv.hasLocation ? 'distance' : 'latest',
                      ));
                      widget.onExploreAllTap();
                    },
                  ),
                  _CategoryShortcut(
                    label: 'Food Included',
                    icon: Icons.restaurant_rounded,
                    color: AppColors.emeraldGreen,
                    onTap: () {
                      pgProv.applyFilters(PgFilterParams(
                        foodAvailable: true,
                        lat: pgProv.latitude,
                        lng: pgProv.longitude,
                        radiusKm: pgProv.hasLocation ? pgProv.nearbyRadiusKm : null,
                        sort: pgProv.hasLocation ? 'distance' : 'latest',
                      ));
                      widget.onExploreAllTap();
                    },
                  ),
                  _CategoryShortcut(
                    label: 'AC Rooms',
                    icon: Icons.ac_unit_rounded,
                    color: AppColors.turquoise,
                    onTap: () {
                      pgProv.applyFilters(PgFilterParams(
                        roomType: 'AC',
                        lat: pgProv.latitude,
                        lng: pgProv.longitude,
                        radiusKm: pgProv.hasLocation ? pgProv.nearbyRadiusKm : null,
                        sort: pgProv.hasLocation ? 'distance' : 'latest',
                      ));
                      widget.onExploreAllTap();
                    },
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            // Nearby PGs within radius
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${AppStrings.tr('discover_nearby', lang)} (${pgProv.nearbyRadiusKm.toInt()} km)',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                TextButton(
                  onPressed: widget.onExploreAllTap,
                  child: const Text('See All'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: PgProvider.supportedRadiiKm.map((km) {
                  final selected = pgProv.nearbyRadiusKm == km;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      label: Text(
                        '${km.toInt()} km',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                          color: selected
                              ? Colors.white
                              : locationTextColor,
                        ),
                      ),
                      selected: selected,
                      onSelected: (_) => pgProv.setNearbyRadius(km),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10),

            if ((pgProv.loadingHome || pgProv.isDetectingLocation) &&
                pgProv.nearbyPgs.isEmpty) ...[
              const PgShimmerCard(),
              const PgShimmerCard(),
            ] else if (pgProv.homeError != null) ...[
              EmptyStateView(
                icon: Icons.wifi_off_rounded,
                title: 'Connection Issue',
                subtitle: pgProv.homeError!,
                actionLabel: 'Retry',
                onAction: () => pgProv.initializeHome(detectLocation: false),
                secondaryActionLabel: 'Server Settings',
                onSecondaryAction: () async {
                  final changed = await ServerConfigDialog.show(context);
                  if (changed && context.mounted) {
                    pgProv.initializeHome(detectLocation: false);
                  }
                },
              ),
            ] else if (!pgProv.hasLocation) ...[
              EmptyStateView(
                icon: Icons.location_off_rounded,
                title: 'GPS location is unavailable',
                subtitle:
                    'Enable location or select any Tamil Nadu district, city, locality or PIN code to discover nearby PGs.',
                actionLabel: 'Select Location',
                onAction: _openLocationPicker,
                secondaryActionLabel: 'Retry GPS',
                onSecondaryAction: () => pgProv.refreshGpsLocation(),
              ),
            ] else if (pgProv.nearbyPgs.isEmpty) ...[
              EmptyStateView(
                icon: Icons.location_searching_rounded,
                title: AppStrings.tr('no_pg_location', lang),
                subtitle:
                    'No published PG properties found within ${pgProv.nearbyRadiusKm.toInt()} km of ${pgProv.locationLabel}.',
                actionLabel: pgProv.nextLargerRadiusKm != null
                    ? 'Expand to ${pgProv.nextLargerRadiusKm!.toInt()} km'
                    : 'Change Location',
                onAction: pgProv.nextLargerRadiusKm != null
                    ? () => pgProv.increaseNearbyRadius()
                    : _openLocationPicker,
                secondaryActionLabel: pgProv.nextLargerRadiusKm != null
                    ? 'Change Location'
                    : null,
                onSecondaryAction: pgProv.nextLargerRadiusKm != null
                    ? _openLocationPicker
                    : null,
              ),
            ] else ...[
              ...pgProv.nearbyPgs.take(6).map(
                    (pg) => PgPropertyCard(
                      pg: pg,
                      heroTagPrefix: 'nearby',
                      isSelectedForCompare: pgProv.compareIds.contains(pg.id),
                      onToggleFavourite: () => pgProv.toggleFavourite(pg),
                      onToggleCompare: () => pgProv.toggleCompareSelection(pg.id),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => PgDetailsScreen(
                            initialPg: pg,
                            heroTagPrefix: 'nearby',
                          ),
                        ),
                      ),
                    ),
                  ),
              if (pgProv.nearbyPgs.any((p) => p.isExternal))
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Public PG & hostel directory listings © OpenStreetMap contributors (ODbL).',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],

            if (pgProv.recommendedPgs.isNotEmpty) ...[
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppStrings.tr('recommended', lang),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SmartMatchScreen()),
                    ),
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    label: Text(AppStrings.tr('smart_match', lang)),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 262,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: pgProv.recommendedPgs.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final pg = pgProv.recommendedPgs[idx];
                    return SizedBox(
                      width: 235,
                      child: PgPropertyCard(
                        pg: pg,
                        compact: true,
                        heroTagPrefix: 'rec',
                        onToggleFavourite: () => pgProv.toggleFavourite(pg),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PgDetailsScreen(
                              initialPg: pg,
                              heroTagPrefix: 'rec',
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            if (pgProv.recentlyViewed.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                AppStrings.tr('recently_viewed', lang),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 262,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: pgProv.recentlyViewed.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final pg = pgProv.recentlyViewed[idx];
                    return SizedBox(
                      width: 225,
                      child: PgPropertyCard(
                        pg: pg,
                        compact: true,
                        heroTagPrefix: 'recent',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PgDetailsScreen(
                              initialPg: pg,
                              heroTagPrefix: 'recent',
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  final String title;
  final String subtitle;
  final String cta;
  final Gradient gradient;
  final IconData icon;
  final VoidCallback onTap;

  const _PromoBanner({
    required this.title,
    required this.subtitle,
    required this.cta,
    required this.gradient,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.9),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      cta,
                      style: const TextStyle(
                        color: AppColors.primaryIndigo,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            CircleAvatar(
              radius: 26,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryShortcut extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CategoryShortcut({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.25)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
