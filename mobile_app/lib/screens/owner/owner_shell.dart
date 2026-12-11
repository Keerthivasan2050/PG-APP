import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/owner_provider.dart';
import '../../providers/pg_provider.dart';
import 'owner_favourites_screen.dart';
import 'owner_home_screen.dart';
import 'owner_profile_screen.dart';

class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _tabIndex = 0;

  static const _screens = [
    OwnerHomeScreen(),
    OwnerFavouritesScreen(),
    OwnerProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      // Ensure User-mode GPS listeners stay paused in PG Owner mode
      context.read<PgProvider>().pauseGpsUpdates();
      context.read<OwnerProvider>().loadOwnerDashboard();
      context.read<PgProvider>().loadDailyQuote();
    });
  }

  @override
  Widget build(BuildContext context) {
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) {
          setState(() => _tabIndex = idx);
          final ownerProv = context.read<OwnerProvider>();
          final primary = ownerProv.primaryPg;
          if (idx == 1 && primary != null) {
            ownerProv.refreshFavouriteCount(primary.id);
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_work_outlined),
            selectedIcon: Icon(Icons.home_work_rounded),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.favorite_outline),
            selectedIcon: Icon(Icons.favorite_rounded),
            label: 'Favourites',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
