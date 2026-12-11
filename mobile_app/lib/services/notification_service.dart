import 'dart:convert';
import 'dart:io' show Platform;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../constants/daily_quotes.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (_) {}
}

class NotificationService {
  static final NotificationService instance = NotificationService._();
  NotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  bool _fcmAvailable = false;
  String? _fcmToken;
  String? _pendingPgId;
  void Function(String pgId)? _onOpenPgDetails;

  bool get isFcmAvailable => _fcmAvailable;
  String? get fcmToken => _fcmToken;

  void setPgNavigationCallback(void Function(String pgId) callback) {
    _onOpenPgDetails = callback;
    if (_pendingPgId != null) {
      final pgId = _pendingPgId!;
      _pendingPgId = null;
      callback(pgId);
    }
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    try {
      tz.initializeTimeZones();
      try {
        tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
      } catch (_) {}

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      await _localNotifications.initialize(
        const InitializationSettings(android: androidSettings, iOS: iosSettings),
        onDidReceiveNotificationResponse: (details) {
          _handlePayload(details.payload);
        },
      );

      final launchDetails =
          await _localNotifications.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _handlePayload(launchDetails?.notificationResponse?.payload);
      }

      if (!kIsWeb && Platform.isAndroid) {
        final androidPlugin =
            _localNotifications.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            'pg_finder_new_pg',
            'New PG Alerts',
            description:
                'Notifications when a new PG accommodation is published.',
            importance: Importance.high,
          ),
        );
        await androidPlugin?.createNotificationChannel(
          const AndroidNotificationChannel(
            'pg_finder_daily_quote',
            'Daily Motivational Quote',
            description: 'Daily morning motivational spark at 8:00 AM.',
            importance: Importance.defaultImportance,
          ),
        );
        try {
          await androidPlugin
              ?.requestNotificationsPermission()
              .timeout(const Duration(seconds: 4));
        } catch (_) {}
      }

      await _initFirebaseMessaging();
      await scheduleDaily8AmQuote();
    } catch (_) {
      _initialized = false;
    }
  }

  Future<void> _initFirebaseMessaging() async {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      _fcmToken = await messaging.getToken();
      _fcmAvailable = _fcmToken != null;

      FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
        final title = message.notification?.title ?? 'PG App';
        final body = message.notification?.body ?? '';
        final pgId = message.data['pgId']?.toString();
        await showInstantNotification(
          title: title,
          body: body,
          payload: pgId != null ? jsonEncode({'pgId': pgId}) : null,
        );
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        final pgId = message.data['pgId']?.toString();
        if (pgId != null && pgId.isNotEmpty) {
          _dispatchPgId(pgId);
        }
      });

      final initialMessage = await messaging.getInitialMessage();
      final initialPgId = initialMessage?.data['pgId']?.toString();
      if (initialPgId != null && initialPgId.isNotEmpty) {
        _dispatchPgId(initialPgId);
      }
    } catch (_) {
      // Firebase google-services.json / GoogleService-Info.plist not yet added by deployer
      _fcmAvailable = false;
    }
  }

  Future<void> scheduleDaily8AmQuote({bool enabled = true}) async {
    const notificationId = 8001;
    await _localNotifications.cancel(notificationId);
    if (!enabled) return;

    final quote = getLocalQuoteForDate();
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      8,
      0,
    );
    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    try {
      await _localNotifications.zonedSchedule(
        notificationId,
        'PG App • Morning Motivation',
        quote.quote,
        scheduled,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'pg_finder_daily_quote',
            'Daily Motivational Quote',
            channelDescription: 'Daily morning motivational quote at 8:00 AM',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
      );
    } catch (_) {
      // Ignore on unsupported platforms
    }
  }

  Future<void> showInstantNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'pg_finder_new_pg',
          'New PG Alerts',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  void _handlePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    try {
      final decoded = jsonDecode(payload) as Map<String, dynamic>;
      final pgId = decoded['pgId']?.toString();
      if (pgId != null && pgId.isNotEmpty) {
        _dispatchPgId(pgId);
      }
    } catch (_) {
      if (payload.length == 24) {
        _dispatchPgId(payload);
      }
    }
  }

  void _dispatchPgId(String pgId) {
    if (_onOpenPgDetails != null) {
      _onOpenPgDetails!(pgId);
    } else {
      _pendingPgId = pgId;
    }
  }
}
