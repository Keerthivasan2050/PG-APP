import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../providers/owner_provider.dart';

class OwnerFavouritesScreen extends StatefulWidget {
  const OwnerFavouritesScreen({super.key});

  @override
  State<OwnerFavouritesScreen> createState() => _OwnerFavouritesScreenState();
}

class _OwnerFavouritesScreenState extends State<OwnerFavouritesScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _heartCtrl;
  late final Animation<double> _heartScale;

  @override
  void initState() {
    super.initState();
    _heartCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _heartScale = Tween(begin: 0.92, end: 1.12).animate(
      CurvedAnimation(
        parent: _heartCtrl,
        curve: Curves.easeInOut,
      ),
    );
    _heartCtrl.forward();
  }

  @override
  void dispose() {
    _heartCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ownerProv = context.watch<OwnerProvider>();
    final pg = ownerProv.primaryPg;
    final count = ownerProv.selectedPgFavouriteCount;

    return Scaffold(
      appBar: AppBar(title: const Text('Property Favourites')),
      body: RefreshIndicator(
        onRefresh: () async {
          if (pg != null) {
            await ownerProv.refreshFavouriteCount(pg.id);
          }
        },
        child: ListView(
          padding: const EdgeInsets.all(22),
          children: [
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              decoration: BoxDecoration(
                gradient: AppColors.smartMatchGradient,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.coralPink.withValues(alpha: 0.28),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  ScaleTransition(
                    scale: _heartScale,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.favorite_rounded,
                        size: 62,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TweenAnimationBuilder<int>(
                    tween: IntTween(begin: 0, end: count),
                    duration: const Duration(milliseconds: 700),
                    builder: (_, val, _) => Text(
                      '$val',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 54,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    count == 1
                        ? 'User has saved ${pg?.pgName ?? 'your PG'}'
                        : 'Users have saved ${pg?.pgName ?? 'your PG'}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.verified_user_outlined,
                        color: AppColors.emeraldGreen),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Privacy-Protected Analytics',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'To protect resident privacy, PG App displays only the aggregate count of users who favourited your property. Names, emails, phone numbers, and personal profiles are strictly never disclosed.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
