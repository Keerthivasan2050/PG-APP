import 'package:material_ui/material_ui.dart';
import '../constants/app_colors.dart';
import '../models/pg_listing_model.dart';
import 'glass_badge.dart';
import 'pg_cached_image.dart';

class PgPropertyCard extends StatelessWidget {
  final PgListing pg;
  final VoidCallback onTap;
  final VoidCallback? onToggleFavourite;
  final VoidCallback? onToggleCompare;
  final bool isSelectedForCompare;
  final bool compact;
  final String heroTagPrefix;

  const PgPropertyCard({
    super.key,
    required this.pg,
    required this.onTap,
    this.onToggleFavourite,
    this.onToggleCompare,
    this.isSelectedForCompare = false,
    this.compact = false,
    this.heroTagPrefix = 'pg',
  });

  String _fallbackAsset() {
    final hash = pg.id.codeUnits.fold<int>(0, (acc, c) => acc + c);
    final idx = (hash % 3) + 1;
    return 'assets/images/fallback_pg_$idx.jpg';
  }

  Color _genderColor() {
    switch (pg.genderCategory) {
      case 'Boys':
        return AppColors.oceanBlue;
      case 'Girls':
        return AppColors.coralPink;
      default:
        return AppColors.royalPurple;
    }
  }

  String _formatDistance(double km) {
    if (km < 1.0) {
      return '${(km * 1000).round()} m';
    }
    return '${km.toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final imageHeight = compact ? 132.0 : 184.0;

    return RepaintBoundary(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
        margin: compact ? EdgeInsets.zero : const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelectedForCompare
                ? AppColors.primaryIndigo
                : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0)),
            width: isSelectedForCompare ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.primaryIndigo.withValues(alpha: isDark ? 0.14 : 0.07),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Property photo with hero + scrim + glassmorphic overlays
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(21)),
                  child: Hero(
                    tag: '${heroTagPrefix}_${pg.id}',
                    child: SizedBox(
                      height: imageHeight,
                      width: double.infinity,
                      child: PgCachedImage(
                        imageUrl: pg.photos.isNotEmpty
                            ? pg.photos.first.displayThumbnailUrl
                            : pg.primaryPhotoUrl,
                        fallbackAsset: _fallbackAsset(),
                        decodeWidth: compact ? 420 : 640,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(21)),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.18),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.65),
                        ],
                      ),
                    ),
                  ),
                ),
                // Top left: Gender, Source & Smart Match badge
                Positioned(
                  top: 10,
                  left: 10,
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: _genderColor(),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          pg.genderCategory,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (pg.isDemo)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.goldenAmber,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Demo Data',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      else if (pg.isExternal)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.turquoise,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            pg.externalProvider.isNotEmpty
                                ? pg.externalProvider
                                : 'Public Listing',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.emeraldGreen,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Owner Listed',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      if (pg.smartMatch != null)
                        GlassBadge(
                          tintColor: AppColors.matchScoreColor(pg.smartMatch!.score),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.auto_awesome,
                                  color: Colors.white, size: 12),
                              const SizedBox(width: 4),
                              Text(
                                '${pg.smartMatch!.score}% Match',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                // Top right: Animated Favourite heart button (registered PGs only)
                if (onToggleFavourite != null && !pg.isExternal)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: onToggleFavourite,
                      child: GlassBadge(
                        padding: const EdgeInsets.all(8),
                        borderRadius: 30,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          transitionBuilder: (child, anim) =>
                              ScaleTransition(scale: anim, child: child),
                          child: Icon(
                            pg.isFavourited
                                ? Icons.favorite
                                : Icons.favorite_border,
                            key: ValueKey(pg.isFavourited),
                            color: pg.isFavourited
                                ? AppColors.coralPink
                                : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    ),
                  ),
                // Bottom overlay: Rent & distance
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      GlassBadge(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        child: Text(
                          pg.rentRangeFormatted,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (pg.distanceKm != null)
                        GlassBadge(
                          tintColor: AppColors.oceanBlue,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 5),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.near_me,
                                  color: Colors.white, size: 12),
                              const SizedBox(width: 4),
                              Text(
                                _formatDistance(pg.distanceKm!),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            // Body content
            Padding(
              padding: EdgeInsets.all(compact ? 11 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pg.pgName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: compact ? 14 : 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 15, color: AppColors.oceanBlue),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          pg.locationSubtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.darkPrimaryText
                                : const Color(0xFF0F172A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: pg.isExternal
                        ? [
                            const StatusChip(
                              label: '© OpenStreetMap',
                              color: AppColors.turquoise,
                              icon: Icons.public,
                            ),
                            if (pg.businessPhone.isNotEmpty)
                              StatusChip(
                                label: pg.businessPhone,
                                color: AppColors.emeraldGreen,
                                icon: Icons.call,
                              ),
                          ]
                        : [
                            StatusChip(
                              label: pg.sharingTypes.take(2).join(' / '),
                              color: AppColors.primaryIndigo,
                              icon: Icons.bed_outlined,
                            ),
                            StatusChip(
                              label: pg.roomTypeLabel,
                              color: AppColors.turquoise,
                              icon: Icons.ac_unit,
                            ),
                            if (!compact)
                              StatusChip(
                                label: pg.foodAvailable
                                    ? 'Food Included'
                                    : 'No Food',
                                color: pg.foodAvailable
                                    ? AppColors.emeraldGreen
                                    : AppColors.goldenAmber,
                                icon: Icons.restaurant_outlined,
                              ),
                          ],
                  ),
                  if (!compact && pg.amenityTags.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      pg.amenityTags.take(4).join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                  if (!compact) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        if (onToggleCompare != null && !pg.isExternal)
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: onToggleCompare,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: isSelectedForCompare
                                    ? Colors.white
                                    : AppColors.primaryIndigo,
                                backgroundColor: isSelectedForCompare
                                    ? AppColors.primaryIndigo
                                    : Colors.transparent,
                                side: const BorderSide(
                                    color: AppColors.primaryIndigo),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                padding:
                                    const EdgeInsets.symmetric(vertical: 10),
                              ),
                              icon: Icon(
                                isSelectedForCompare
                                    ? Icons.check_circle
                                    : Icons.compare_arrows,
                                size: 17,
                              ),
                              label: Text(
                                isSelectedForCompare ? 'Selected' : 'Compare',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        if (onToggleCompare != null && !pg.isExternal)
                          const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: onTap,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primaryIndigo,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                            child: const Text(
                              'View Details',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}
