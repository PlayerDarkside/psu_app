import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import '../models/user.dart';
import 'api_service.dart';
import 'notification_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await PushTokenService.ensureInitialized();
  if (message.notification == null && _isLocallyRenderedPush(message)) {
    await NotificationService.init(requestPermissions: false);
    await NotificationService.showRemotePushNotification(message);
  }
}

bool _isLocallyRenderedPush(RemoteMessage message) {
  return const {
    'forum_comment',
    'forum_moderation',
    'forum_report',
    'support_chat',
  }.contains(message.data['type']);
}

class PushTokenService {
  static StreamSubscription<String>? _tokenRefreshSubscription;
  static StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
  static bool _isInitialized = false;

  static Future<void> initBackgroundHandler() async {
    if (kIsWeb) return;

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  static Future<FirebaseMessaging?> ensureInitialized() => _initMessaging();

  static Future<void> registerForUser(User user) async {
    final messaging = await _initMessaging();
    if (messaging == null) return;

    final settings = await messaging.requestPermission();
    debugPrint(
      'FCM notification permission: ${settings.authorizationStatus.name}',
    );
    await messaging.setAutoInitEnabled(true);
    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    final token = await _tryGetToken(messaging);
    if (token != null && token.isNotEmpty) {
      debugPrint('FCM token: $token');
      final saved = await ApiService.updatePushToken(
        userId: user.id,
        pushToken: token,
      );
      debugPrint('FCM token saved on backend: $saved');
    } else {
      debugPrint('FCM token is empty; push notifications cannot be delivered.');
    }

    await _tokenRefreshSubscription?.cancel();
    _tokenRefreshSubscription = messaging.onTokenRefresh.listen(
      (newToken) async {
        debugPrint('FCM token refreshed: $newToken');
        final saved = await ApiService.updatePushToken(
          userId: user.id,
          pushToken: newToken,
        );
        debugPrint('Refreshed FCM token saved on backend: $saved');
      },
      onError: (Object error) {
        debugPrint('FCM token refresh failed: $error');
      },
    );

    await _foregroundMessageSubscription?.cancel();
    _foregroundMessageSubscription = FirebaseMessaging.onMessage.listen((
      message,
    ) {
      debugPrint(
        'FCM foreground message received: '
        'notification=${message.notification != null}, data=${message.data}',
      );
      if (_isLocallyRenderedPush(message)) {
        NotificationService.showRemotePushNotification(message);
      }
    });
  }

  static Future<void> stop() async {
    await _tokenRefreshSubscription?.cancel();
    await _foregroundMessageSubscription?.cancel();
    _tokenRefreshSubscription = null;
    _foregroundMessageSubscription = null;
  }

  static Future<FirebaseMessaging?> _initMessaging() async {
    if (kIsWeb) return null;

    try {
      if (!_isInitialized) {
        if (Firebase.apps.isEmpty) {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          );
        }
        _isInitialized = true;
      }

      return FirebaseMessaging.instance;
    } catch (error, stackTrace) {
      debugPrint('Firebase initialization failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      return null;
    }
  }

  static Future<String?> _tryGetToken(FirebaseMessaging messaging) async {
    try {
      return await messaging.getToken();
    } catch (error) {
      debugPrint('FCM token request failed: $error');
      return null;
    }
  }
}
