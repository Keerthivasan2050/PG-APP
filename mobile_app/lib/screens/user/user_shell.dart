import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../constants/app_colors.dart';
import '../../constants/app_strings.dart';
import '../../providers/pg_provider.dart';
import '../../providers/theme_provider.dart';
import 'all_pgs_screen.dart';
import 'compare_pgs_screen.dart';
import 'favourites_screen.dart';
import 'user_home_screen.dart';
import 'user_profile_screen.dart';

class UserShell extends StatefulWidget {
  const UserShell({super.key});

  @override
  State<UserShell> createState() => _UserShellState();
}

class _UserShellState extends State<UserShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  late final List<Widget> _screens;
  PgProvider? _pgProvider;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _screens = [
      UserHomeScreen(onExploreAllTap: _switchToAllPgs),
      const AllPgsScreen(),
      const FavouritesScreen(),
      const UserProfileScreen(),
    ];
    Future.microtask(() {
      if (!mounted) return;
      final pgProv = context.read<PgProvider>();
      _pgProvider = pgProv;
      pgProv.resumeGpsUpdates();
      pgProv.initializeHome();
      pgProv.loadFavourites();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final pgProv = _pgProvider;
    if (pgProv == null) return;
    if (state == AppLifecycleState.resumed) {
      pgProv.resumeGpsUpdates();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      pgProv.pauseGpsUpdates();
      PaintingBinding.instance.imageCache.clearLiveImages();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pgProvider?.pauseGpsUpdates();
    super.dispose();
  }

  void _switchToAllPgs() {
    setState(() => _tabIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    final lang = context.select<ThemeProvider, String>((t) => t.language);

    return Scaffold(
      body: IndexedStack(
        index: _tabIndex,
        children: [
          for (var i = 0; i < _screens.length; i++)
            TickerMode(
              enabled: i == _tabIndex,
              child: _screens[i],
            ),
        ],
      ),
      floatingActionButton: Selector<PgProvider, int>(
        selector: (_, p) => p.compareIds.length,
        builder: (_, compareCount, _) {
          if (compareCount < 2) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ComparePgsScreen()),
              );
            },
            backgroundColor: AppColors.primaryIndigo,
            foregroundColor: Colors.white,
            icon: const Icon(Icons.compare_arrows_rounded),
            label: Text('Compare ($compareCount)'),
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          setState(() => _tabIndex = idx);
          if (idx == 2) {
            context.read<PgProvider>().loadFavourites();
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: AppStrings.tr('home', lang),
          ),
          NavigationDestination(
            icon: const Icon(Icons.search_outlined),
            selectedIcon: const Icon(Icons.saved_search_rounded),
            label: AppStrings.tr('all_pg', lang),
          ),
          NavigationDestination(
            icon: Selector<PgProvider, int>(
              selector: (_, p) => p.favourites.length,
              builder: (_, favCount, _) => Badge(
                isLabelVisible: favCount > 0,
                label: Text('$favCount'),
                child: const Icon(Icons.favorite_outline),
              ),
            ),
            selectedIcon: const Icon(Icons.favorite_rounded),
            label: AppStrings.tr('favourites', lang),
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person_rounded),
            label: AppStrings.tr('profile', lang),
          ),
        ],
      ),
    );
  }
}
