import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../constants/app_colors.dart';
import '../../models/pg_listing_model.dart';
import '../../providers/pg_provider.dart';
import '../../services/api_client.dart';
import '../../services/pg_service.dart';
import '../../widgets/glass_badge.dart';
import '../../widgets/osm_map_preview.dart';
import '../../widgets/pg_cached_image.dart';
import '../../widgets/smart_match_gauge.dart';
import '../user/compare_pgs_screen.dart';

class PgDetailsScreen extends StatefulWidget {
  final PgListing? initialPg;
  final String? pgId;
  final String heroTagPrefix;

  const PgDetailsScreen({
    super.key,
    this.initialPg,
    this.pgId,
    this.heroTagPrefix = 'pg',
  }) : assert(initialPg != null || pgId != null);

  @override
  State<PgDetailsScreen> createState() => _PgDetailsScreenState();
}

class _PgDetailsScreenState extends State<PgDetailsScreen> {
  final PageController _galleryController = PageController();
  int _photoIndex = 0;
  PgListing? _pg;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _pg = widget.initialPg;
    _fetchFreshDetails();
  }

  Future<void> _fetchFreshDetails() async {
    if (_pg?.isExternal == true) {
      return;
    }
    final targetId = widget.initialPg?.id ?? widget.pgId!;
    if (_pg == null) {
      setState(() => _loading = true);
    }
    try {
      final pgProv = context.read<PgProvider>();
      final fresh = await PgService(ApiClient()).fetchPgById(
        targetId,
        lat: pgProv.latitude,
        lng: pgProv.longitude,
      );
      if (!mounted) return;
      setState(() {
        _pg = fresh;
        _loading = false;
        _error = null;
      });
      pgProv.recordRecentlyViewed(fresh);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (_pg == null) _error = e.toString();
      });
    }
  }

  @override
  void dispose() {
    _galleryController.dispose();
    super.dispose();
  }

  Future<void> _openFullScreenGallery(int initialIdx, List<PgPhoto> photos) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenGallery(
          photos: photos,
          initialIndex: initialIdx,
          fallbackAsset: _fallbackAsset(),
        ),
      ),
    );
  }

  String _fallbackAsset() {
    final id = _pg?.id ?? 'pg';
    final hash = id.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return 'assets/images/fallback_pg_${(hash % 3) + 1}.jpg';
  }

  Future<void> _launchCall(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Future<void> _launchMaps(double lat, double lng, String name) async {
    final uri = Uri.parse(
      'https://www.openstreetmap.org/?mlat=$lat&mlon=$lng#map=16/$lat/$lng',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _launchWebUrl(String url) async {
    final normalized = url.startsWith('http') ? url : 'https://$url';
    final uri = Uri.tryParse(normalized);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _sharePg(PgListing pg) {
    Share.share(
      'Check out ${pg.pgName} in ${pg.locality}, ${pg.city}!\n'
      'Rent: ${pg.rentRangeFormatted}\n'
      'Category: ${pg.genderCategory} • ${pg.roomTypeLabel}\n'
      'Sharing: ${pg.sharingTypes.join(', ')}\n'
      'Discovered on PG App',
    );
  }

  void _openReportDialog(PgListing pg) {
    showDialog(
      context: context,
      builder: (_) => _ReportListingDialog(pg: pg),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading && _pg == null) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null && _pg == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('PG Details')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline,
                    size: 48, color: AppColors.coralPink),
                const SizedBox(height: 12),
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _fetchFreshDetails,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final pg = _pg!;
    final pgProv = context.watch<PgProvider>();
    final isFav = pgProv.favourites.any((f) => f.id == pg.id) || pg.isFavourited;
    final isComparing = pgProv.compareIds.contains(pg.id);
    final photos = pg.photos;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 300,
            pinned: true,
            backgroundColor: AppColors.primaryIndigo,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: CircleAvatar(
                backgroundColor: Colors.black45,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: CircleAvatar(
                  backgroundColor: Colors.black45,
                  child: IconButton(
                    icon: const Icon(Icons.share, color: Colors.white),
                    onPressed: () => _sharePg(pg),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              if (!pg.isExternal)
                Padding(
                  padding: const EdgeInsets.only(right: 12, top: 8, bottom: 8),
                  child: CircleAvatar(
                    backgroundColor: Colors.black45,
                    child: IconButton(
                      icon: Icon(
                        isFav ? Icons.favorite : Icons.favorite_border,
                        color: isFav ? AppColors.coralPink : Colors.white,
                      ),
                      onPressed: () async {
                        final msg = await pgProv.toggleFavourite(
                          pg.copyWith(isFavourited: isFav),
                        );
                        if (context.mounted && msg != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(msg)),
                          );
                        }
                      },
                    ),
                  ),
                )
              else
                const SizedBox(width: 12),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: '${widget.heroTagPrefix}_${pg.id}',
                    child: photos.isNotEmpty
                        ? PageView.builder(
                            controller: _galleryController,
                            itemCount: photos.length,
                            onPageChanged: (i) =>
                                setState(() => _photoIndex = i),
                            itemBuilder: (_, idx) => GestureDetector(
                              onTap: () => _openFullScreenGallery(idx, photos),
                              child: PgCachedImage(
                                imageUrl: photos[idx].url,
                                fallbackAsset: _fallbackAsset(),
                                decodeWidth: 960,
                                fit: BoxFit.cover,
                              ),
                            ),
                          )
                        : PgCachedImage(
                            imageUrl: '',
                            fallbackAsset: _fallbackAsset(),
                            decodeWidth: 960,
                            fit: BoxFit.cover,
                          ),
                  ),
                  if (photos.length > 1)
                    Positioned(
                      bottom: 14,
                      left: 0,
                      right: 0,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          photos.length,
                          (i) => Container(
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: _photoIndex == i ? 20 : 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: _photoIndex == i
                                  ? Colors.white
                                  : Colors.white.withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (photos.isNotEmpty)
                    Positioned(
                      bottom: 12,
                      right: 14,
                      child: GestureDetector(
                        onTap: () =>
                            _openFullScreenGallery(_photoIndex, photos),
                        child: GlassBadge(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          child: Text(
                            '${_photoIndex + 1}/${photos.length} • Full Screen',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StatusChip(
                        label: pg.genderCategory,
                        color: pg.genderCategory == 'Girls'
                            ? AppColors.coralPink
                            : pg.genderCategory == 'Boys'
                                ? AppColors.oceanBlue
                                : AppColors.royalPurple,
                      ),
                      const SizedBox(width: 8),
                      StatusChip(
                        label: pg.roomTypeLabel,
                        color: AppColors.turquoise,
                      ),
                      const SizedBox(width: 8),
                      if (pg.isDemo)
                        const StatusChip(
                          label: 'Demo Data',
                          color: AppColors.goldenAmber,
                        )
                      else if (pg.isExternal)
                        StatusChip(
                          label: pg.externalProvider.isNotEmpty
                              ? pg.externalProvider
                              : 'Public Listing',
                          color: AppColors.turquoise,
                        )
                      else
                        const StatusChip(
                          label: 'Owner Registered',
                          color: AppColors.emeraldGreen,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    pg.pgName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.location_on,
                          color: AppColors.oceanBlue, size: 18),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          pg.fullAddress.isNotEmpty
                              ? pg.fullAddress
                              : pg.locationSubtitle,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                        ),
                      ),
                    ],
                  ),
                  if (pg.district.isNotEmpty || pg.pincode.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      [
                        if (pg.district.isNotEmpty) '${pg.district} District',
                        if (pg.pincode.isNotEmpty) 'PIN ${pg.pincode}',
                        pg.state,
                      ].where((s) => s.isNotEmpty).join(' • '),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ],
                  if (pg.isExternal && pg.externalProvider.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      'Public directory data attributed to ${pg.externalProvider}. Pricing and availability are not provided by this source.',
                      style: const TextStyle(
                        color: AppColors.turquoise,
                        fontWeight: FontWeight.w600,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  if (pg.distanceKm != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      '${pg.distanceKm!.toStringAsFixed(1)} km from your selected location',
                      style: const TextStyle(
                        color: AppColors.oceanBlue,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),

                  // Rent & Actions Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Monthly Rent Range',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                pg.rentRangeFormatted,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ElevatedButton.icon(
                          onPressed: pg.isExternal
                              ? (pg.externalSourceUrl.isNotEmpty
                                  ? () => _launchWebUrl(pg.externalSourceUrl)
                                  : () => _launchMaps(
                                      pg.latitude, pg.longitude, pg.pgName))
                              : () {
                                  pgProv.toggleCompareSelection(pg.id);
                                  if (pgProv.compareIds.length >= 2) {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const ComparePgsScreen()),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          isComparing
                                              ? 'Removed from Compare'
                                              : 'Selected for Compare. Pick 1 more PG to compare side by side!',
                                        ),
                                      ),
                                    );
                                  }
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppColors.primaryIndigo,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: Icon(
                            pg.isExternal
                                ? Icons.public
                                : isComparing
                                    ? Icons.check_circle
                                    : Icons.compare_arrows,
                            size: 18,
                          ),
                          label: Text(pg.isExternal
                              ? 'OSM Source'
                              : isComparing
                                  ? 'Comparing'
                                  : 'Compare'),
                        ),
                      ],
                    ),
                  ),

                  if (pg.smartMatch != null) ...[
                    const SizedBox(height: 22),
                    Text('Smart PG Match',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: SmartMatchGauge(match: pg.smartMatch!),
                      ),
                    ),
                  ],

                  if (pg.description.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text('About Property',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      pg.description,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(height: 1.5),
                    ),
                  ],

                  if (!pg.isExternal &&
                      (pg.securityDeposit != null ||
                          pg.availableRooms != null ||
                          pg.totalRooms != null)) ...[
                    const SizedBox(height: 18),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Deposit & Room Capacity',
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 8),
                            if (pg.securityDeposit != null)
                              Text(
                                'Security Deposit: ₹${pg.securityDeposit}',
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                            if (pg.availableRooms != null || pg.totalRooms != null)
                              Text(
                                'Rooms Available: ${pg.availableRooms ?? 0}${pg.totalRooms != null ? ' of ${pg.totalRooms} total rooms' : ''}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.emeraldGreen,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],

                  if (!pg.isExternal && pg.houseRules.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text('House Rules',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    Text(
                      pg.houseRules,
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(height: 1.45),
                    ),
                  ],

                  if (!pg.isExternal) ...[
                    const SizedBox(height: 22),
                    Text('Room & Food Options',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ...pg.sharingTypes.map((s) => StatusChip(
                              label: '$s Sharing',
                              color: AppColors.primaryIndigo,
                              icon: Icons.bed_outlined,
                            )),
                        ...pg.roomTypes.map((r) => StatusChip(
                              label: '$r Room',
                              color: AppColors.turquoise,
                              icon: Icons.ac_unit,
                            )),
                        StatusChip(
                          label: pg.foodAvailable
                              ? 'Food Included (${pg.foodDetails})'
                              : 'No Mandatory Food',
                          color: pg.foodAvailable
                              ? AppColors.emeraldGreen
                              : AppColors.goldenAmber,
                          icon: Icons.restaurant,
                        ),
                      ],
                    ),
                  ],

                  if (pg.amenityTags.isNotEmpty) ...[
                    const SizedBox(height: 22),
                    Text('Facilities & Amenities',
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: pg.amenityTags
                          .map((tag) => Chip(
                                avatar: const Icon(Icons.check_circle,
                                    size: 16, color: AppColors.emeraldGreen),
                                label: Text(tag),
                              ))
                          .toList(),
                    ),
                  ],

                  const SizedBox(height: 22),
                  Text('Map Location',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  OsmMapPreview(
                    latitude: pg.latitude,
                    longitude: pg.longitude,
                    title: pg.pgName,
                    subtitle: pg.locationSubtitle,
                    onOpenExternalMaps: () =>
                        _launchMaps(pg.latitude, pg.longitude, pg.pgName),
                  ),

                  const SizedBox(height: 22),
                  Text('Business Enquiry Contact',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 10),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pg.isExternal
                                ? 'Public Listing • ${pg.externalProvider.isNotEmpty ? pg.externalProvider : 'OpenStreetMap'}'
                                : 'Verified Property Desk • ${pg.enquiryHours}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (pg.isExternal &&
                              pg.enquiryHours.isNotEmpty &&
                              pg.enquiryHours != 'Not listed') ...[
                            const SizedBox(height: 4),
                            Text(
                              'Hours: ${pg.enquiryHours}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                          const SizedBox(height: 10),
                          if (pg.businessPhone.isNotEmpty)
                            Row(
                              children: [
                                Expanded(
                                  child: ElevatedButton.icon(
                                    onPressed: () =>
                                        _launchCall(pg.businessPhone),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.emeraldGreen,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                    ),
                                    icon: const Icon(Icons.call, size: 18),
                                    label: Text(pg.businessPhone),
                                  ),
                                ),
                              ],
                            )
                          else
                            Text(
                              'Phone number not listed in public source.',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          if (pg.businessEmail.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            Text('Email: ${pg.businessEmail}'),
                          ],
                          if (pg.externalWebsite.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  _launchWebUrl(pg.externalWebsite),
                              icon: const Icon(Icons.language, size: 18),
                              label: const Text('Visit Website'),
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'Safety tip: Always verify room facilities in person before paying an advance.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (!pg.isExternal) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => _openReportDialog(pg),
                        icon: const Icon(Icons.flag_outlined,
                            size: 18, color: AppColors.coralPink),
                        label: const Text(
                          'Report Listing Issue',
                          style: TextStyle(color: AppColors.coralPink),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReportListingDialog extends StatefulWidget {
  final PgListing pg;

  const _ReportListingDialog({required this.pg});

  @override
  State<_ReportListingDialog> createState() => _ReportListingDialogState();
}

class _ReportListingDialogState extends State<_ReportListingDialog> {
  String _selectedReason = 'Inaccurate Details';
  final _detailsCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Report Listing'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _selectedReason,
            items: const [
              'Inaccurate Details',
              'Incorrect Location',
              'Suspicious Contact',
              'Safety Concern',
              'Other',
            ]
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => _selectedReason = v);
            },
            decoration: const InputDecoration(labelText: 'Reason'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _detailsCtrl,
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Additional details (optional)',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submitting
              ? null
              : () async {
                  setState(() => _submitting = true);
                  final nav = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    await PgService(ApiClient()).reportPg(
                      pgId: widget.pg.id,
                      reason: _selectedReason,
                      details: _detailsCtrl.text.trim(),
                    );
                    if (nav.mounted) nav.pop();
                    messenger.showSnackBar(
                      const SnackBar(
                        content: Text('Report submitted for verification review.'),
                      ),
                    );
                  } catch (e) {
                    if (mounted) {
                      setState(() => _submitting = false);
                    }
                    messenger.showSnackBar(
                      SnackBar(content: Text('Could not submit report: $e')),
                    );
                  }
                },
          child: const Text('Submit'),
        ),
      ],
    );
  }
}

class _FullScreenGallery extends StatefulWidget {
  final List<PgPhoto> photos;
  final int initialIndex;
  final String fallbackAsset;

  const _FullScreenGallery({
    required this.photos,
    required this.initialIndex,
    required this.fallbackAsset,
  });

  @override
  State<_FullScreenGallery> createState() => _FullScreenGalleryState();
}

class _FullScreenGalleryState extends State<_FullScreenGallery> {
  late final PageController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Property Photos',
            style: TextStyle(color: Colors.white)),
      ),
      body: PageView.builder(
        controller: _ctrl,
        itemCount: widget.photos.length,
        itemBuilder: (_, idx) {
          return InteractiveViewer(
            minScale: 0.8,
            maxScale: 3.5,
            child: Center(
              child: PgCachedImage(
                imageUrl: widget.photos[idx].url,
                fallbackAsset: widget.fallbackAsset,
                decodeWidth: 1280,
                fit: BoxFit.contain,
              ),
            ),
          );
        },
      ),
    );
  }
}
