import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/foundation.dart';
import '../../services/api_client.dart';
import '../config/api_config.dart';
import '../config/firebase_runtime_options.dart';

class PushNotificationService {
  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  static StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
  static StreamSubscription<String>? _tokenRefreshSubscription;
  static bool _initialized = false;

  static Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    try {
      if (Firebase.apps.isEmpty) {
        final firebaseOptions = FirebaseRuntimeOptions.currentPlatform;
        if (kIsWeb && firebaseOptions == null) {
          debugPrint(
            'Push notifications skipped on web because Firebase web options are missing.',
          );
          return;
        }

        if (firebaseOptions != null) {
          await Firebase.initializeApp(options: firebaseOptions);
        } else {
          await Firebase.initializeApp();
        }
      }

      final permissionSettings =
          await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      if (permissionSettings.authorizationStatus ==
          AuthorizationStatus.denied) {
        debugPrint('Push notifications permission denied by user.');
      }

      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: DarwinInitializationSettings(),
      );

      await _localNotifications.initialize(initSettings);

      await _syncCurrentToken();

      _foregroundMessageSubscription ??= FirebaseMessaging.onMessage.listen(
        (RemoteMessage message) async {
          await _localNotifications.show(
            DateTime.now().millisecondsSinceEpoch ~/ 1000,
            message.notification?.title ?? 'Notification',
            message.notification?.body ?? '',
            const NotificationDetails(
              android: AndroidNotificationDetails(
                'main_channel',
                'Main Notifications',
                importance: Importance.max,
                priority: Priority.high,
              ),
              iOS: DarwinNotificationDetails(),
            ),
          );
        },
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Foreground push listener failed: $error');
          debugPrintStack(stackTrace: stackTrace);
        },
      );

      _tokenRefreshSubscription ??=
          FirebaseMessaging.instance.onTokenRefresh.listen(
        (token) async {
          await _syncFcmToken(token);
        },
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Push token refresh listener failed: $error');
          debugPrintStack(stackTrace: stackTrace);
        },
      );

      _initialized = true;
    } catch (error, stackTrace) {
      debugPrint('Push notifications initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  static Future<void> _syncCurrentToken() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) {
      debugPrint('Push token unavailable during initialization.');
      return;
    }

    await _syncFcmToken(token);
  }

  static Future<void> _syncFcmToken(String token) async {
    final apiClient = ApiClient();
    final authToken = await apiClient.getToken();
    if (authToken == null || authToken.isEmpty) {
      debugPrint('Push token sync skipped because user session is missing.');
      return;
    }

    try {
      await apiClient.post(
        ApiConfig.updateFcmToken,
        data: {'fcm_token': token},
      );
    } catch (error, stackTrace) {
      debugPrint('Push token sync failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
