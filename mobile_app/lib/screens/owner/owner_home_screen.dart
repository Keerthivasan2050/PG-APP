import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/daily_quotes.dart';
import '../../providers/auth_provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/daily_quote_banner.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/glass_badge.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/pg_cached_image.dart';
import '../common/notifications_screen.dart';
import 'owner_edit_pg_screen.dart';

class OwnerHomeScreen extends StatelessWidget {
  const OwnerHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firstName = context.select<AuthProvider, String?>(
          (a) => a.user?.name.split(' ').first,
        ) ??
        'Owner';
    final dailyQuote = context.select<PgProvider, DailyQuote>(
      (p) => p.dailyQuote,
    );
    final ownerProv = context.watch<OwnerProvider>();
    final pg = ownerProv.primaryPg;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          final pgProv = context.read<PgProvider>();
          await Future.wait([
            ownerProv.loadOwnerDashboard(),
            pgProv.loadDailyQuote(),
          ]);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Welcome, $firstName',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'PG Owner Management Console',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Add New PG Property',
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const OwnerEditPgScreen()),
                  ),
                  icon: const Icon(Icons.add_business_outlined),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NotificationsScreen()),
                  ),
                  icon: const Icon(Icons.notifications_outlined),
                ),
              ],
            ),
            const SizedBox(height: 16),

            DailyQuoteBanner(quote: dailyQuote),
            const SizedBox(height: 18),

            if (ownerProv.isLoading && pg == null)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(40),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (ownerProv.error != null && pg == null)
              EmptyStateView(
                icon: Icons.cloud_off,
                title: 'Unable to load property',
                subtitle: ownerProv.error!,
                actionLabel: 'Retry',
                onAction: () => ownerProv.loadOwnerDashboard(),
              )
            else if (pg == null)
              EmptyStateView(
                icon: Icons.apartment_rounded,
                title: 'No PG listed yet',
                subtitle: 'Publish your PG property so users can discover it.',
                actionLabel: 'Add PG Property',
                onAction: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const OwnerEditPgScreen()),
                ),
              )
            else ...[
              if (ownerProv.myPgs.length > 1) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: List.generate(ownerProv.myPgs.length, (idx) {
                      final item = ownerProv.myPgs[idx];
                      final selected = idx == ownerProv.selectedIndex;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(
                            item.pgName,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: selected ? Colors.white : null,
                            ),
                          ),
                          selected: selected,
                          onSelected: (_) => ownerProv.selectPg(idx),
                        ),
                      );
                    }),
                  ),
                ),
                const SizedBox(height: 12),
              ],
              // Summary Metric Cards with Animated Counters
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Total Favourites',
                      count: ownerProv.selectedPgFavouriteCount,
                      icon: Icons.favorite_rounded,
                      gradient: AppColors.smartMatchGradient,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Property Photos',
                      count: pg.photos.length,
                      icon: Icons.photo_library_rounded,
                      gradient: AppColors.ownerGradient,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Property Photographs Carousel
              if (pg.photos.isNotEmpty) ...[
                SizedBox(
                  height: 190,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: pg.photos.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, idx) => ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: PgCachedImage(
                        imageUrl: pg.photos[idx].url,
                        width: 280,
                        height: 190,
                        decodeWidth: 560,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Property Information Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              pg.pgName,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                          ),
                          StatusChip(
                            label: pg.status == 'published'
                                ? 'ROOMS AVAILABLE'
                                : pg.status == 'paused'
                                    ? 'FULL / PAUSED'
                                    : pg.status.toUpperCase(),
                            color: pg.status == 'published'
                                ? AppColors.emeraldGreen
                                : pg.status == 'paused'
                                    ? AppColors.goldenAmber
                                    : AppColors.secondaryText,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pg.fullAddress,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (pg.district.isNotEmpty || pg.pincode.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (pg.locality.isNotEmpty) pg.locality,
                            if (pg.city.isNotEmpty) pg.city,
                            if (pg.district.isNotEmpty) '${pg.district} District',
                            if (pg.pincode.isNotEmpty) 'PIN ${pg.pincode}',
                          ].join(' • '),
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                            color: AppColors.oceanBlue,
                          ),
                        ),
                      ],
                      const Divider(height: 24),
                      _detailRow('Rent Range', pg.rentRangeFormatted),
                      if (pg.securityDeposit != null)
                        _detailRow('Security Deposit', '₹${pg.securityDeposit}'),
                      if (pg.availableRooms != null || pg.totalRooms != null)
                        _detailRow(
                          'Room Capacity',
                          '${pg.availableRooms ?? 0} available / ${pg.totalRooms ?? pg.availableRooms ?? 0} total',
                        ),
                      _detailRow('Gender Category', pg.genderCategory),
                      _detailRow('Room Types', pg.roomTypeLabel),
                      _detailRow('Sharing Types', pg.sharingTypes.join(', ')),
                      _detailRow(
                        'Food',
                        pg.foodAvailable ? 'Included' : 'Not Included',
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: pg.amenityTags
                            .map((a) => StatusChip(
                                  label: a,
                                  color: AppColors.primaryIndigo,
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              Row(
                children: [
                  Expanded(
                    child: GradientButton(
                      label: 'Edit PG Details',
                      icon: Icons.edit_rounded,
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OwnerEditPgScreen(existingPg: pg),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => OwnerEditPgScreen(
                            existingPg: pg,
                            focusPhotos: true,
                          ),
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const Text(
                        'Manage Photos',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.secondaryText)),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int count;
  final IconData icon;
  final Gradient gradient;

  const _StatCard({
    required this.label,
    required this.count,
    required this.icon,
    required this.gradient,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white, size: 26),
          const SizedBox(height: 10),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: count),
            duration: const Duration(milliseconds: 650),
            builder: (_, val, _) => Text(
              '$val',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
