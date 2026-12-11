import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../firebase_options.dart';
import 'web_notification_helper.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  debugPrint('Background message received: ${message.messageId}');
}

class FirebaseMessagingService {
  FirebaseMessagingService._();

  static final FirebaseMessagingService instance = FirebaseMessagingService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final SupabaseClient _supabase = Supabase.instance.client;

  bool _initialized = false;
  String? _pendingWebToken;

  static const String _webVapidKey =
      'BMg91t9qJ8Wbdf4OzW1sR9RlRmtISlBuYmPJ-fhONEjcrF7FjY2_Pd27N3rjD4MImeK82VGv53OAYKrZwTLWg6Q';

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'hysem_alerts',
    'HySEM Alerts',
    description: 'Energy and system notifications from HySEM.',
    importance: Importance.max,
  );

  Future<void> initialize() async {
    if (_initialized) return;

    if (kIsWeb) {
      await _initializeWeb();
    } else {
      await _initializeMobile();
    }
  }

  // WEB NOTIFICATIONS
  Future<void> _initializeWeb() async {
    _supabase.auth.onAuthStateChange.listen((authState) {
      if (authState.session != null && _pendingWebToken != null) {
        _saveToken(_pendingWebToken!, platform: 'web');
      }
    });

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint('Web notification permission: ${settings.authorizationStatus}');

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      try {
        final token = await _messaging.getToken(vapidKey: _webVapidKey);

        if (token != null) {
          debugPrint('HySEM Web FCM token generated.');
          await _saveToken(token, platform: 'web');
        }

        _messaging.onTokenRefresh.listen((token) {
          _saveToken(token, platform: 'web');
        });
      } catch (error) {
        debugPrint('Could not register Web FCM token: $error');
      }
    } else {
      debugPrint('Web notification permission was not granted.');
    }

    // Display notifications while the web app is open.
    FirebaseMessaging.onMessage.listen((message) {
      final title = message.notification?.title ?? 'HySEM';
      final body = message.notification?.body ?? 'You have a new energy alert.';

      showWebNotification(title, body).catchError((error) {
        debugPrint('Could not display web notification: $error');
      });
    });

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint('Web notification opened: ${message.messageId}');
    });

    _initialized = true;
  }

  // ANDROID AND IOS NOTIFICATIONS
  Future<void> _initializeMobile() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );

    await _localNotifications.initialize(settings: initializationSettings);

    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: false,
      badge: false,
      sound: false,
    );

    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    debugPrint('Notification permission: ${settings.authorizationStatus}');

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      debugPrint('Notification opened: ${message.messageId}');
    });

    final initialMessage = await _messaging.getInitialMessage();

    if (initialMessage != null) {
      debugPrint('App opened from notification: ${initialMessage.messageId}');
    }

    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      final token = await _messaging.getToken();

      if (token != null) {
        debugPrint('HySEM FCM token generated.');
        await _saveToken(token);
      }

      _messaging.onTokenRefresh.listen(_saveToken);
    } else {
      debugPrint('Notification permission was not granted.');
    }

    _initialized = true;
  }

  // SAVE TOKEN IN SUPABASE
  Future<void> _saveToken(String token, {String? platform}) async {
    final user = _supabase.auth.currentUser;

    if (user == null) {
      if (platform == 'web') {
        _pendingWebToken = token;
        debugPrint('Web FCM token waiting for user login.');
      } else {
        debugPrint('Cannot save FCM token: user is not logged in.');
      }
      return;
    }

    try {
      final devicePlatform =
          platform ??
          (defaultTargetPlatform == TargetPlatform.iOS ? 'ios' : 'android');

      await _supabase.from('device_tokens').upsert({
        'user_id': user.id,
        'token': token,
        'platform': devicePlatform,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      }, onConflict: 'token');

      if (platform == 'web' && _pendingWebToken == token) {
        _pendingWebToken = null;
      }

      debugPrint('$devicePlatform FCM token saved to Supabase.');
    } catch (error) {
      debugPrint('Could not save FCM token: $error');
    }
  }

  // SHOW MOBILE FOREGROUND NOTIFICATIONS
  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;

    if (notification == null) return;

    await _localNotifications.show(
      id: message.hashCode,
      title: notification.title ?? 'HySEM',
      body: notification.body ?? '',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'hysem_alerts',
          'HySEM Alerts',
          channelDescription: 'Energy and system notifications from HySEM.',
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }
}
