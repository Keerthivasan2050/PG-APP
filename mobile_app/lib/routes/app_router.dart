import 'package:material_ui/material_ui.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/owner_register_screen.dart';
import '../screens/auth/role_selection_screen.dart';
import '../screens/auth/user_register_screen.dart';
import '../screens/common/notifications_screen.dart';
import '../screens/common/onboarding_screen.dart';
import '../screens/common/pg_details_screen.dart';
import '../screens/common/splash_screen.dart';
import '../screens/owner/owner_shell.dart';
import '../screens/user/compare_pgs_screen.dart';
import '../screens/user/rent_calculator_screen.dart';
import '../screens/user/smart_match_screen.dart';
import '../screens/user/user_shell.dart';

class AppRouter {
  static const String splash = '/';
  static const String onboarding = '/onboarding';
  static const String roleSelection = '/roles';
  static const String login = '/login';
  static const String registerUser = '/register/user';
  static const String registerOwner = '/register/owner';
  static const String userHome = '/user';
  static const String ownerHome = '/owner';
  static const String pgDetails = '/pg-details';
  static const String comparePgs = '/compare';
  static const String smartMatch = '/smart-match';
  static const String rentCalculator = '/rent-calculator';
  static const String notifications = '/notifications';

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    Widget page;
    switch (settings.name) {
      case splash:
        page = const SplashScreen();
        break;
      case onboarding:
        page = const OnboardingScreen();
        break;
      case roleSelection:
        page = const RoleSelectionScreen();
        break;
      case login:
        final role = settings.arguments as String? ?? 'user';
        page = LoginScreen(initialRole: role);
        break;
      case registerUser:
        page = const UserRegisterScreen();
        break;
      case registerOwner:
        page = const OwnerRegisterScreen();
        break;
      case userHome:
        page = const UserShell();
        break;
      case ownerHome:
        page = const OwnerShell();
        break;
      case pgDetails:
        final pgId = settings.arguments as String;
        page = PgDetailsScreen(pgId: pgId);
        break;
      case comparePgs:
        page = const ComparePgsScreen();
        break;
      case smartMatch:
        page = const SmartMatchScreen();
        break;
      case rentCalculator:
        page = const RentCalculatorScreen();
        break;
      case notifications:
        page = const NotificationsScreen();
        break;
      default:
        page = const SplashScreen();
    }

    return PageRouteBuilder(
      settings: settings,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (_, _, _) => page,
      transitionsBuilder: (_, animation, _, child) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.04, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
            )),
            child: child,
          ),
        );
      },
    );
  }
}
