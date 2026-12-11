import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../providers/pg_provider.dart';
import '../../widgets/empty_state_view.dart';
import '../../widgets/pg_property_card.dart';
import '../../widgets/pg_shimmer_card.dart';
import '../../widgets/server_config_dialog.dart';
import '../common/pg_details_screen.dart';
import 'compare_pgs_screen.dart';

class FavouritesScreen extends StatelessWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pgProv = context.watch<PgProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Saved Favourites (${pgProv.favourites.length})'),
        actions: [
          if (pgProv.compareIds.isNotEmpty)
            TextButton(
              onPressed: pgProv.clearCompare,
              child: const Text('Clear Compare'),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => pgProv.loadFavourites(forceRefresh: true),
        child: pgProv.loadingFavourites
            ? ListView(
                padding: const EdgeInsets.all(16),
                children: const [PgShimmerCard(), PgShimmerCard()],
              )
            : pgProv.favouritesError != null && pgProv.favourites.isEmpty
                ? ListView(
                    children: [
                      const SizedBox(height: 80),
                      EmptyStateView(
                        icon: Icons.cloud_off,
                        title: 'Could not load favourites',
                        subtitle: pgProv.favouritesError!,
                        actionLabel: 'Retry',
                        onAction: () =>
                            pgProv.loadFavourites(forceRefresh: true),
                        secondaryActionLabel: 'Server Settings',
                        onSecondaryAction: () async {
                          final changed =
                              await ServerConfigDialog.show(context);
                          if (changed && context.mounted) {
                            pgProv.loadFavourites(forceRefresh: true);
                          }
                        },
                      ),
                    ],
                  )
                : pgProv.favourites.isEmpty
                ? ListView(
                    children: const [
                      SizedBox(height: 80),
                      EmptyStateView(
                        icon: Icons.favorite_border_rounded,
                        title: 'No favourites saved yet',
                        subtitle:
                            'Tap the heart icon on any PG card to save it to your account and compare later.',
                      ),
                    ],
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 90),
                    itemCount: pgProv.favourites.length + 1,
                    itemBuilder: (_, idx) {
                      if (idx == 0) {
                        return Container(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color:
                                AppColors.primaryIndigo.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.compare_arrows,
                                  color: AppColors.primaryIndigo),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Tap Compare on 2 or more PGs to compare rent, food, sharing & facilities side by side.',
                                  style: TextStyle(fontSize: 12.5),
                                ),
                              ),
                              if (pgProv.compareIds.length >= 2)
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            const ComparePgsScreen(),
                                      ),
                                    );
                                  },
                                  child: const Text('Compare'),
                                ),
                            ],
                          ),
                        );
                      }
                      final pg = pgProv.favourites[idx - 1];
                      return PgPropertyCard(
                        pg: pg,
                        heroTagPrefix: 'fav',
                        isSelectedForCompare: pgProv.compareIds.contains(pg.id),
                        onToggleFavourite: () => pgProv.toggleFavourite(pg),
                        onToggleCompare: () =>
                            pgProv.toggleCompareSelection(pg.id),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PgDetailsScreen(
                              initialPg: pg,
                              heroTagPrefix: 'fav',
                            ),
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
