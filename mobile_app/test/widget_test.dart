import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer/shimmer.dart';
import 'package:pg_finder/config/app_config.dart';
import 'package:pg_finder/constants/daily_quotes.dart';
import 'package:pg_finder/constants/tamil_nadu_locations.dart';
import 'package:pg_finder/models/pg_listing_model.dart';
import 'package:pg_finder/models/smart_match_model.dart';
import 'package:pg_finder/models/user_model.dart';
import 'package:pg_finder/providers/auth_provider.dart';
import 'package:pg_finder/providers/owner_provider.dart';
import 'package:pg_finder/providers/pg_provider.dart';
import 'package:pg_finder/providers/theme_provider.dart';
import 'package:pg_finder/screens/auth/forgot_password_screen.dart';
import 'package:pg_finder/screens/auth/login_screen.dart';
import 'package:pg_finder/screens/auth/owner_register_screen.dart';
import 'package:pg_finder/screens/auth/user_register_screen.dart';
import 'package:pg_finder/screens/owner/owner_edit_pg_screen.dart';
import 'package:pg_finder/screens/user/all_pgs_screen.dart';
import 'package:pg_finder/screens/user/favourites_screen.dart';
import 'package:pg_finder/screens/user/smart_match_screen.dart';
import 'package:pg_finder/screens/user/user_home_screen.dart';
import 'package:pg_finder/services/api_client.dart';
import 'package:pg_finder/services/auth_service.dart';
import 'package:pg_finder/services/home_widget_service.dart';
import 'package:pg_finder/services/location_service.dart';
import 'package:pg_finder/services/pg_service.dart';
import 'package:pg_finder/widgets/account_actions_helper.dart';
import 'package:pg_finder/widgets/empty_state_view.dart';
import 'package:pg_finder/widgets/glass_badge.dart';
import 'package:pg_finder/widgets/pg_property_card.dart';
import 'package:pg_finder/widgets/pg_shimmer_card.dart';
import 'package:pg_finder/widgets/server_config_dialog.dart';
import 'package:pg_finder/widgets/smart_match_gauge.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('Offline daily quotes pool has >= 50 quotes and selects deterministically', () {
    expect(offlineDailyQuotes.length, greaterThanOrEqualTo(50));
    final q1 = getLocalQuoteForDate(DateTime(2026, 12, 9));
    final q2 = getLocalQuoteForDate(DateTime(2026, 12, 9));
    final q3 = getLocalQuoteForDate(DateTime(2026, 12, 10));

    expect(q1.quote, equals(q2.quote));
    expect(q1.quote, isNot(equals(q3.quote)));
  });

  test('PgListing parses JSON and formats INR rent range cleanly', () {
    final pg = PgListing.fromJson({
      'id': 'pg123',
      'ownerId': 'owner1',
      'pgName': 'Emerald Nest PG',
      'address': {
        'locality': 'Velachery',
        'city': 'Chennai',
        'fullAddress': '14, Vijaya Nagar, Velachery, Chennai',
      },
      'location': {
        'coordinates': [80.2206, 12.9759],
      },
      'minRent': 8000,
      'maxRent': 13500,
      'genderCategory': 'Boys',
      'sharingTypes': ['Single', 'Double'],
      'roomTypes': ['AC', 'Non-AC'],
      'foodAvailable': true,
      'amenityTags': ['Wi-Fi', 'Washing Machine'],
    });

    expect(pg.pgName, 'Emerald Nest PG');
    expect(pg.locality, 'Velachery');
    expect(pg.rentRangeFormatted, '₹8,000 – ₹13,500/mo');
    expect(pg.roomTypeLabel, 'AC & Non-AC');
  });

  testWidgets('PgPropertyCard displays key PG details and triggers callbacks',
      (tester) async {
    var tapped = false;
    var favTapped = false;
    var compareTapped = false;

    const pg = PgListing(
      id: 'pg_card_1',
      ownerId: 'o1',
      pgName: 'Sunrise Velachery PG',
      locality: 'Velachery',
      city: 'Chennai',
      district: 'Chennai',
      fullAddress: 'Velachery, Chennai',
      latitude: 12.9759,
      longitude: 80.2206,
      minRent: 7500,
      maxRent: 12000,
      genderCategory: 'Girls',
      sharingTypes: ['Single', 'Double'],
      roomTypes: ['AC'],
      foodAvailable: true,
      amenityTags: ['Wi-Fi', 'Parking'],
      smartMatch: SmartMatchResult(score: 92, label: 'Excellent Match'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PgPropertyCard(
              pg: pg,
              onTap: () => tapped = true,
              onToggleFavourite: () => favTapped = true,
              onToggleCompare: () => compareTapped = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Sunrise Velachery PG'), findsOneWidget);
    expect(find.text('Velachery, Chennai'), findsOneWidget);
    expect(find.text('Girls'), findsOneWidget);
    expect(find.text('92% Match'), findsOneWidget);
    expect(find.text('Food Included'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.favorite_border));
    expect(favTapped, isTrue);

    await tester.tap(find.text('Compare'));
    expect(compareTapped, isTrue);

    await tester.tap(find.text('View Details'));
    expect(tapped, isTrue);
  });

  testWidgets('EmptyStateView displays required no-PG location message',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyStateView(
            icon: Icons.location_off,
            title: 'No PG hostels available in this location.',
            subtitle: 'Try another locality.',
          ),
        ),
      ),
    );

    expect(
      find.text('No PG hostels available in this location.'),
      findsOneWidget,
    );
  });

  testWidgets('SmartMatchGauge displays percentage and match label',
      (tester) async {
    const match = SmartMatchResult(
      score: 84,
      label: 'Great Match',
      breakdown: {
        'budget': SmartMatchBreakdownItem(
          points: 30,
          maxPoints: 30,
          matched: true,
          explanation: 'Fits within your budget',
        ),
      },
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SmartMatchGauge(match: match),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('84%'), findsOneWidget);
    expect(find.text('Great Match'), findsOneWidget);
    expect(find.text('Budget Match (30%)'), findsOneWidget);
  });

  testWidgets('LoginScreen validates empty email and password', (tester) async {
    final client = ApiClient();
    final authProv = AuthProvider(AuthService(client), PgService(client));

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProv,
        child: const MaterialApp(
          home: LoginScreen(initialRole: 'user'),
        ),
      ),
    );

    await tester.tap(find.text('Sign In as User'));
    await tester.pump();

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  test('Tamil Nadu dataset covers all 38 districts and supports PIN/city/nearest search', () {
    expect(tamilNaduDistricts.length, 38);
    expect(tamilNaduDistricts, containsAll(['Chennai', 'Salem', 'Coimbatore', 'Madurai', 'Tiruchirappalli', 'Kanniyakumari']));

    final pinSearch = TamilNaduLocations.search('636016');
    expect(pinSearch, isNotEmpty);
    expect(pinSearch.first.name, 'Fairlands');
    expect(pinSearch.first.district, 'Salem');

    final aliasSearch = TamilNaduLocations.search('Trichy');
    expect(aliasSearch, isNotEmpty);
    expect(aliasSearch.first.district, 'Tiruchirappalli');

    final salemNearest = TamilNaduLocations.nearestLocation(11.6643, 78.1460);
    expect(salemNearest?.district, 'Salem');

    final maduraiNearest = TamilNaduLocations.nearestLocation(9.9252, 78.1198);
    expect(maduraiNearest?.district, 'Madurai');
  });

  test('PgProvider does not start with hardcoded Velachery coordinates and supports 1..100km radii', () {
    final client = ApiClient();
    final pgProv = PgProvider(PgService(client), LocationService(), HomeWidgetService());
    expect(pgProv.hasLocation, isFalse);
    expect(pgProv.latitude, isNull);
    expect(pgProv.longitude, isNull);
    expect(PgProvider.supportedRadiiKm, [1, 2, 5, 10, 20, 50, 100]);
  });

  testWidgets('External OSM PgListing hides fake rent and shows attribution', (tester) async {
    final extPg = PgListing.fromJson({
      'id': 'ext_osm_node_99',
      'ownerId': 'external',
      'pgName': 'Public Hostel Coimbatore',
      'address': {
        'locality': 'RS Puram',
        'city': 'Coimbatore',
        'district': 'Coimbatore',
        'fullAddress': 'RS Puram, Coimbatore, Tamil Nadu',
      },
      'location': {
        'coordinates': [76.9502, 11.0086],
      },
      'minRent': 0,
      'maxRent': 0,
      'genderCategory': 'Not specified',
      'sharingTypes': [],
      'roomTypes': [],
      'foodAvailable': false,
      'listingSource': 'external',
      'externalAttribution': {
        'provider': 'OpenStreetMap (ODbL)',
        'attribution': '© OpenStreetMap contributors (ODbL)',
      },
      'distanceKm': 1.4,
    });

    expect(extPg.isExternal, isTrue);
    expect(extPg.rentRangeFormatted, 'Rent not listed');

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PgPropertyCard(
              pg: extPg,
              onTap: () {},
              onToggleFavourite: () {},
              onToggleCompare: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Public Hostel Coimbatore'), findsOneWidget);
    expect(find.text('Rent not listed'), findsOneWidget);
    expect(find.text('© OpenStreetMap'), findsOneWidget);
    expect(find.text('Compare'), findsNothing);
    expect(find.byIcon(Icons.favorite_border), findsNothing);
  });

  testWidgets('Login, User Register, and Owner Register screens preserve email auth and omit Google Sign-In', (tester) async {
    final client = ApiClient();
    final authProv = AuthProvider(AuthService(client), PgService(client));

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProv,
        child: const MaterialApp(home: LoginScreen(initialRole: 'owner')),
      ),
    );
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Sign In as PG Owner'), findsOneWidget);
    expect(find.text('Forgot Password?'), findsOneWidget);

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProv,
        child: const MaterialApp(home: UserRegisterScreen()),
      ),
    );
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Create User Account'), findsOneWidget);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(value: authProv),
          ChangeNotifierProvider<OwnerProvider>(
            create: (_) => OwnerProvider(PgService(client)),
          ),
        ],
        child: const MaterialApp(home: OwnerRegisterScreen()),
      ),
    );
    expect(find.text('Continue with Google'), findsNothing);
    expect(find.text('Register PG Property'), findsOneWidget);
  });

  test('API URL normalization, validation, and SharedPreferences persistence work across restarts', () async {
    SharedPreferences.setMockInitialValues({});
    AppConfig.setRuntimeApiUrl(null);

    expect(AppConfig.normalizeApiUrl('http://10.0.2.2:5050/'), 'http://10.0.2.2:5050/api');
    expect(AppConfig.normalizeApiUrl('https://pg-app.onrender.com/api/'), 'https://pg-app.onrender.com/api');
    expect(AppConfig.validateApiUrl(''), isNotNull);
    expect(AppConfig.validateApiUrl('10.0.2.2:5050'), isNotNull);
    expect(AppConfig.validateApiUrl('http://10.0.2.2:5050/api'), isNull);

    final tp1 = ThemeProvider();
    await tp1.setApiBaseUrl('http://192.168.1.45:5050');
    expect(AppConfig.apiBaseUrl, 'http://192.168.1.45:5050/api');

    // Simulate fresh app restart reading persisted config
    AppConfig.setRuntimeApiUrl(null);
    final tp2 = ThemeProvider();
    await tp2.loadPreferences();
    expect(AppConfig.apiBaseUrl, 'http://192.168.1.45:5050/api');

    await tp2.setApiBaseUrl(null);
  });

  testWidgets('ServerConfigDialog renders connection test controls', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final tp = ThemeProvider();
    await tp.loadPreferences();

    await tester.pumpWidget(
      ChangeNotifierProvider<ThemeProvider>.value(
        value: tp,
        child: const MaterialApp(
          home: Scaffold(body: ServerConfigDialog()),
        ),
      ),
    );

    expect(find.text('Server & Connectivity'), findsOneWidget);
    expect(find.text('Test Connection'), findsOneWidget);
    expect(find.text('Android Emulator'), findsOneWidget);
    expect(find.text('Windows Local'), findsOneWidget);
  });

  testWidgets('OwnerEditPgScreen displays room availability status and property delete controls', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = ApiClient();
    final pgService = PgService(client);
    const existing = PgListing(
      id: 'pg_edit_1',
      ownerId: 'owner_1',
      pgName: 'Coimbatore Elite PG',
      locality: 'RS Puram',
      city: 'Coimbatore',
      district: 'Coimbatore',
      fullAddress: '12, DB Road, RS Puram, Coimbatore',
      latitude: 11.0085,
      longitude: 76.9511,
      minRent: 6500,
      maxRent: 11000,
      genderCategory: 'Boys',
      sharingTypes: ['Double', 'Triple'],
      roomTypes: ['AC', 'Non-AC'],
      foodAvailable: true,
      status: 'paused',
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<OwnerProvider>(
            create: (_) => OwnerProvider(pgService),
          ),
          ChangeNotifierProvider<PgProvider>(
            create: (_) => PgProvider(pgService, LocationService(), HomeWidgetService()),
          ),
        ],
        child: const MaterialApp(
          home: OwnerEditPgScreen(existingPg: existing),
        ),
      ),
    );

    expect(find.text('Edit PG & Manage Photos'), findsOneWidget);
    expect(find.byTooltip('Delete PG Property'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Security Deposit (₹, optional)'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Security Deposit (₹, optional)'), findsOneWidget);
    expect(find.text('House Rules (optional)'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Attached Bath'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Attached Bath'), findsOneWidget);
    expect(find.text('RO Water'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Room Availability & Status'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Room Availability & Status'), findsOneWidget);
    expect(find.text('Rooms Available (Live)'), findsOneWidget);
    expect(find.text('Full / Paused'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Delete PG Property'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Delete PG Property'), findsOneWidget);
  });

  test('PgListing parses optional security deposit, room capacity, and house rules', () {
    final pg = PgListing.fromJson({
      'id': 'pg_opt_1',
      'ownerId': 'o_opt_1',
      'pgName': 'Madurai Comfort Stay',
      'address': {'locality': 'KK Nagar', 'fullAddress': 'KK Nagar, Madurai'},
      'location': {
        'coordinates': [78.146, 9.93],
      },
      'minRent': 6000,
      'maxRent': 9500,
      'securityDeposit': 10000,
      'totalRooms': 18,
      'availableRooms': 4,
      'houseRules': 'No loud music after 10 PM',
      'genderCategory': 'Girls',
      'sharingTypes': ['Double'],
      'roomTypes': ['Non-AC'],
      'foodAvailable': true,
    });
    expect(pg.securityDeposit, 10000);
    expect(pg.totalRooms, 18);
    expect(pg.availableRooms, 4);
    expect(pg.houseRules, 'No loud music after 10 PM');
  });

  testWidgets('About PG App dialog displays PG App branding and safety tips', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showAboutPgAppDialog(ctx),
              child: const Text('Open About'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open About'));
    await tester.pumpAndSettle();

    expect(find.text('About PG App'), findsOneWidget);
    expect(find.text('PG App — Find your perfect place to stay'), findsOneWidget);
    expect(find.textContaining('Plant Green Inertia Private Limited (PGI)'), findsOneWidget);
  });

  test('AppConfig.resolveMediaUrl normalizes local upload URLs for the active client', () {
    AppConfig.setRuntimeApiUrl('http://10.0.2.2:5050/api');
    expect(
      AppConfig.resolveMediaUrl('/uploads/pg_photo_1.jpg'),
      'http://10.0.2.2:5050/uploads/pg_photo_1.jpg',
    );
    expect(
      AppConfig.resolveMediaUrl('http://127.0.0.1:5050/uploads/pg_photo_1.jpg'),
      'http://10.0.2.2:5050/uploads/pg_photo_1.jpg',
    );
    expect(
      AppConfig.resolveMediaUrl('https://res.cloudinary.com/demo/image/upload/pg.jpg'),
      'https://res.cloudinary.com/demo/image/upload/pg.jpg',
    );
    AppConfig.setRuntimeApiUrl(null);
  });

  testWidgets('LoginScreen displays auth error once, dismisses it cleanly, and clears on role switch',
      (tester) async {
    final client = ApiClient();
    final authProv = AuthProvider(_FakeFailingAuthService(client), PgService(client));

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProv,
        child: const MaterialApp(
          home: LoginScreen(initialRole: 'user'),
        ),
      ),
    );

    await authProv.login(
      email: 'invalid@example.com',
      password: 'WrongPassword1',
      role: 'user',
    );
    await tester.pump();

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Invalid credentials'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(authProv.error, isNull);
    expect(find.byIcon(Icons.error_outline), findsNothing);

    await authProv.login(
      email: 'invalid@example.com',
      password: 'WrongPassword1',
      role: 'user',
    );
    await tester.pump();
    expect(find.byIcon(Icons.error_outline), findsOneWidget);

    await tester.tap(find.text('PG Owner'));
    await tester.pump();
    expect(authProv.error, isNull);
    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  test('ApiClient deduplicates concurrent GET calls, caches within TTL, and clears on POST',
      () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async => null);
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    int getCalls = 0;
    int postCalls = 0;
    final mockHttp = MockClient((req) async {
      if (req.method == 'GET') {
        getCalls += 1;
        await Future<void>.delayed(const Duration(milliseconds: 25));
        return http.Response(
          jsonEncode({'success': true, 'count': getCalls}),
          200,
        );
      }
      postCalls += 1;
      return http.Response(jsonEncode({'success': true}), 200);
    });

    final client = ApiClient(httpClient: mockHttp);
    AppConfig.setRuntimeApiUrl('http://127.0.0.1:5050/api');

    final concurrent = await Future.wait([
      client.get('/pgs', cacheTtl: const Duration(seconds: 20)),
      client.get('/pgs', cacheTtl: const Duration(seconds: 20)),
    ]);
    expect(getCalls, 1);
    expect(concurrent[0]['count'], 1);
    expect(concurrent[1]['count'], 1);

    final cachedHit =
        await client.get('/pgs', cacheTtl: const Duration(seconds: 20));
    expect(getCalls, 1);
    expect(cachedHit['count'], 1);

    await client.post('/pgs/compare', body: {'pgIds': []});
    expect(postCalls, 1);

    final afterMutation =
        await client.get('/pgs', cacheTtl: const Duration(seconds: 20));
    expect(getCalls, 2);
    expect(afterMutation['count'], 2);

    client.dispose();
    AppConfig.setRuntimeApiUrl(null);
  });

  testWidgets('GlassBadge omits BackdropFilter by default and PgShimmerCard bounds animation loop',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              GlassBadge(child: Text('Rent Badge')),
              Expanded(child: PgShimmerCard()),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(BackdropFilter), findsNothing);
    expect(find.text('Rent Badge'), findsOneWidget);
    final shimmer = tester.widget<Shimmer>(find.byType(Shimmer));
    expect(shimmer.loop, equals(4));
  });

  test('PgProvider pauses GPS and clears session data cleanly on logout', () async {
    final client = ApiClient();
    final pgProv = PgProvider(
      PgService(client),
      LocationService(),
      HomeWidgetService(),
    );
    pgProv.toggleCompareSelection('pg-1');
    expect(pgProv.compareIds, contains('pg-1'));

    await pgProv.pauseGpsUpdates();
    await pgProv.clearSessionData();

    expect(pgProv.compareIds, isEmpty);
    expect(pgProv.favourites, isEmpty);
    expect(pgProv.notifications, isEmpty);
    client.dispose();
  });

  testWidgets('UserHomeScreen mounts and disposes controllers/observers without leaks',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = ApiClient();
    final authProv = AuthProvider(AuthService(client), PgService(client));
    final pgProv = PgProvider(
      PgService(client),
      LocationService(),
      HomeWidgetService(),
    );
    final themeProv = ThemeProvider();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: themeProv),
          ChangeNotifierProvider.value(value: authProv),
          ChangeNotifierProvider.value(value: pgProv),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: UserHomeScreen(onExploreAllTap: () {}),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.textContaining('Smart PG Match'), findsOneWidget);
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SizedBox())));
    await tester.pump();
    expect(tester.takeException(), isNull);
    client.dispose();
  });

  test('ThemeProvider cleans up deprecated persisted keys while preserving onboarding state', () async {
    SharedPreferences.setMockInitialValues({
      'pg_finder_google_server_client_id': 'legacy-client-id.apps.googleusercontent.com',
      'pg_finder_onboarding_complete': true,
    });
    final tp = ThemeProvider();
    await tp.loadPreferences();
    expect(tp.onboardingCompleted, isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('pg_finder_google_server_client_id'), isFalse);
  });

  testWidgets('UserRegisterScreen displays auth error once via inline banner without duplicate SnackBar',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = ApiClient();
    final authProv = AuthProvider(_FakeFailingAuthService(client), PgService(client));

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProv,
        child: const MaterialApp(home: UserRegisterScreen()),
      ),
    );

    await authProv.registerUser({
      'name': 'Test User',
      'email': 'test@example.com',
      'password': 'Password@123',
    });
    await tester.pump();

    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
    expect(find.byIcon(Icons.settings_ethernet_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump();
    expect(authProv.error, isNull);
    expect(find.byIcon(Icons.error_outline), findsNothing);
  });

  test('AppConfig.resolveDefaultApiBaseUrl separates physical Android from emulator', () {
    expect(
      AppConfig.resolveDefaultApiBaseUrl(
        isWeb: false,
        isAndroid: true,
        isAndroidEmulator: false,
      ),
      'http://127.0.0.1:5050/api',
    );
    expect(
      AppConfig.resolveDefaultApiBaseUrl(
        isWeb: false,
        isAndroid: true,
        isAndroidEmulator: true,
      ),
      'http://10.0.2.2:5050/api',
    );
    expect(
      AppConfig.resolveDefaultApiBaseUrl(
        isWeb: false,
        isAndroid: true,
        isAndroidEmulator: null,
      ),
      'http://10.0.2.2:5050/api',
    );
    expect(
      AppConfig.resolveDefaultApiBaseUrl(isWeb: true, isAndroid: false),
      'http://127.0.0.1:5050/api',
    );
    expect(
      AppConfig.resolveDefaultApiBaseUrl(isWeb: false, isAndroid: false),
      'http://127.0.0.1:5050/api',
    );
  });

  testWidgets('OwnerRegisterScreen exposes Server Settings action button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = ApiClient();
    final authProv = AuthProvider(_FakeFailingAuthService(client), PgService(client));
    final tp = ThemeProvider();
    await tp.loadPreferences();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>.value(value: tp),
          ChangeNotifierProvider<AuthProvider>.value(value: authProv),
          ChangeNotifierProvider<OwnerProvider>(
            create: (_) => OwnerProvider(PgService(client)),
          ),
        ],
        child: const MaterialApp(home: OwnerRegisterScreen()),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.settings_ethernet_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.settings_ethernet_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Server & Connectivity'), findsOneWidget);
  });

  testWidgets('ForgotPasswordScreen completes email -> OTP -> password reset flow cleanly',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final client = ApiClient();
    final fakeAuthService = _FakeRecoveryAuthService(client);
    final authProv = AuthProvider(fakeAuthService, PgService(client));

    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>.value(
        value: authProv,
        child: const MaterialApp(home: ForgotPasswordScreen()),
      ),
    );

    await tester.enterText(find.byType(TextFormField).first, 'legacy.owner@gmail.com');
    await tester.tap(find.text('Send Verification Code'));
    await tester.pumpAndSettle();

    expect(find.text('Enter Verification Code'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, '482910');
    await tester.tap(find.text('Verify Code'));
    await tester.pumpAndSettle();

    expect(find.text('Set New Password'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'NewStrongPass@2026');
    await tester.enterText(fields.at(1), 'NewStrongPass@2026');
    await tester.tap(find.text('Save New Password'));
    await tester.pumpAndSettle();

    expect(find.text('Account Password Set!'), findsOneWidget);
    expect(find.text('Return to Sign In'), findsOneWidget);
  });

  test('PgPhoto parses thumbnailUrl safely and falls back to primary url', () {
    final withThumb = PgPhoto.fromJson({
      'url': 'https://res.cloudinary.com/demo/image/upload/full.jpg',
      'thumbnailUrl': 'https://res.cloudinary.com/demo/image/upload/w_480/thumb.jpg',
      'publicId': 'pg_app/listings/abc',
      'order': 0,
    });
    expect(withThumb.displayThumbnailUrl, contains('w_480/thumb.jpg'));

    final withoutThumb = PgPhoto.fromJson({
      'url': 'https://res.cloudinary.com/demo/image/upload/full.jpg',
      'publicId': 'pg_app/listings/xyz',
    });
    expect(withoutThumb.displayThumbnailUrl, withoutThumb.url);
  });

  testWidgets('SmartMatchScreen handles API errors cleanly without throwing', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final fakePgService = _FakeErrorPgService(ApiClient());
    final pgProv = PgProvider(fakePgService, LocationService(), HomeWidgetService());
    final authProv = AuthProvider(AuthService(ApiClient()), fakePgService);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
          ChangeNotifierProvider<AuthProvider>.value(value: authProv),
          ChangeNotifierProvider<PgProvider>.value(value: pgProv),
        ],
        child: const MaterialApp(home: SmartMatchScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Could not calculate matches'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not calculate matches'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('FavouritesScreen displays fetch errors instead of empty state', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final fakePgService = _FakeErrorPgService(ApiClient());
    final pgProv = PgProvider(fakePgService, LocationService(), HomeWidgetService());

    await pgProv.loadFavourites(forceRefresh: true);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
          ChangeNotifierProvider<PgProvider>.value(value: pgProv),
        ],
        child: const MaterialApp(home: FavouritesScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load favourites'), findsOneWidget);
    expect(find.text('No favourites saved yet'), findsNothing);
  });

  testWidgets('StatusChip ellipsizes long labels inside Wrap without RenderFlex overflow', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 240,
            child: Wrap(
              children: [
                StatusChip(
                  label: 'Food Included (Homely South and North Indian Tiffin with Evening Tea & Snacks)',
                  color: Colors.green,
                  icon: Icons.restaurant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('AllPgsScreen Filter & Sort does not inject maxRent=20000 by default', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final fakePgService = _FakeFilterPgService(ApiClient());
    final pgProv = PgProvider(fakePgService, LocationService(), HomeWidgetService());

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<ThemeProvider>(create: (_) => ThemeProvider()),
          ChangeNotifierProvider<PgProvider>.value(value: pgProv),
        ],
        child: const MaterialApp(home: AllPgsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Filter & Sort'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apply Filters'));
    await tester.pumpAndSettle();

    expect(fakePgService.lastFilters, isNotNull);
    expect(fakePgService.lastFilters!.maxRent, isNull);
    expect(fakePgService.lastFilters!.minRent, isNull);
  });
}

class _FakeRecoveryAuthService extends AuthService {
  _FakeRecoveryAuthService(super.client);

  @override
  Future<({String message, int cooldownSeconds, int expiresInMinutes})>
      requestPasswordRecovery(String email) async {
    return (
      message: 'Verification code sent.',
      cooldownSeconds: 60,
      expiresInMinutes: 10,
    );
  }

  @override
  Future<String> verifyRecoveryCode({
    required String email,
    required String code,
  }) async {
    return 'Verification code confirmed.';
  }

  @override
  Future<({String message, bool accountRecovered})> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    return (
      message: 'Password configured for your existing account.',
      accountRecovered: true,
    );
  }
}

class _FakeFailingAuthService extends AuthService {
  _FakeFailingAuthService(super.client);

  @override
  Future<({String token, AppUser user, bool requiresOwnerSetup})> login({
    required String email,
    required String password,
    required String role,
  }) async {
    throw const ApiException('Invalid credentials', statusCode: 401);
  }

  @override
  Future<({String token, AppUser user})> registerUser(
    Map<String, dynamic> payload,
  ) async {
    throw const ApiException(
      'An account with this email already exists',
      statusCode: 409,
    );
  }
}

class _FakeErrorPgService extends PgService {
  _FakeErrorPgService(super.client);

  @override
  Future<List<PgListing>> fetchSmartMatch(Map<String, dynamic> prefs) async {
    throw const ApiException('Smart Match service timed out', isNetworkError: true);
  }

  @override
  Future<List<PgListing>> fetchFavourites({bool forceRefresh = false}) async {
    throw const ApiException('Unable to reach server', isNetworkError: true);
  }
}

class _FakeFilterPgService extends PgService {
  _FakeFilterPgService(super.client);
  PgFilterParams? lastFilters;

  @override
  Future<({List<PgListing> pgs, int total, bool hasMore, String? emptyMessage})>
      fetchPgs({
    PgFilterParams filters = const PgFilterParams(),
    int page = 1,
    int limit = 12,
    bool forceRefresh = false,
  }) async {
    lastFilters = filters;
    return (pgs: <PgListing>[], total: 0, hasMore: false, emptyMessage: null);
  }
}
