import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint("Handling background FCM message: ${message.messageId}");
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'devsync_notifications',
    'DevSync Real-Time Alerts',
    description: 'Notifications for collaboration requests and project updates.',
    importance: Importance.max,
    playSound: true,
  );

  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    try {
      // 1. Request FCM permissions for iOS & Android 13+
      NotificationSettings settings = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
        provisional: false,
      );

      debugPrint('User notification permission status: ${settings.authorizationStatus}');

      // 2. Set background message handler
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      // 3. Initialize Flutter Local Notifications
      const AndroidInitializationSettings androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const DarwinInitializationSettings iosSettings = DarwinInitializationSettings();

      const InitializationSettings initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (NotificationResponse details) {
          debugPrint("Notification tapped with payload: ${details.payload}");
        },
      );

      // Create high importance notification channel on Android
      final AndroidFlutterLocalNotificationsPlugin? androidImplementation =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

      if (androidImplementation != null) {
        await androidImplementation.createNotificationChannel(_channel);
      }

      // 4. Foreground FCM Message Listener (heads-up notification banner)
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('Foreground FCM message received: ${message.notification?.title}');

        RemoteNotification? notification = message.notification;

        if (notification != null) {
          showLocalNotification(
            title: notification.title ?? 'DevSync Notification',
            body: notification.body ?? '',
            payload: message.data.toString(),
          );
        }
      });

      // 5. Message opened from background / terminated state
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        debugPrint('FCM Message opened from background: ${message.data}');
      });

      _initialized = true;
    } catch (e) {
      debugPrint("NotificationService initialization error: $e");
    }
  }

  // Get current device FCM Token and save to private user profile
  Future<String?> saveDeviceToken(String userId) async {
    try {
      final currentUid = FirebaseAuth.instance.currentUser?.uid;
      if (currentUid == null || currentUid != userId || userId.isEmpty) {
        return null;
      }

      String? token = await _fcm.getToken();
      if (token != null && token.isNotEmpty) {
        final userDoc = FirebaseFirestore.instance.collection('users').doc(userId);
        final snapshot = await userDoc.get();
        if (snapshot.exists) {
          await userDoc.update({
            'fcmToken': token,
            'lastTokenUpdate': FieldValue.serverTimestamp(),
          });
          debugPrint("FCM token updated for current user");
        }
      }
      return token;
    } catch (e) {
      debugPrint("Error saving FCM token: $e");
      return null;
    }
  }

  // Show a local heads-up notification banner
  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'devsync_notifications',
        'DevSync Real-Time Alerts',
        channelDescription: 'Notifications for collaboration requests and project updates.',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
        icon: '@mipmap/ic_launcher',
      );

      const NotificationDetails platformDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(),
      );

      await _localNotifications.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        title,
        body,
        platformDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint("Local notification alert exception (re-run app for native channel registration): $e");
    }
  }
}
