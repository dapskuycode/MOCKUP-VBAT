// The server sends to FCM tokens. The replacement API targets installation ids and turns tokens off.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Firebase Cloud Messaging. Off unless the build passes FIREBASE_PUSH_ENABLED=true
/// and the FIREBASE_* values through --dart-define (see docs/lms/LMS-PUSH-SETUP.md).
class FirebasePushBridge {
  static const bool enabled = bool.fromEnvironment('FIREBASE_PUSH_ENABLED');
  static bool ready = false;

  /// The data of the push the user tapped to open the app, until main.dart opens it.
  static final ValueNotifier<Map<String, dynamic>?> tapped =
      ValueNotifier<Map<String, dynamic>?>(null);

  static Future<void> init(
    Future<bool> Function(String token) register,
    Future<void> Function() refreshInbox,
  ) async {
    if (!enabled ||
        ready ||
        kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    try {
      await Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
          appId: String.fromEnvironment('FIREBASE_APP_ID'),
          messagingSenderId: String.fromEnvironment(
            'FIREBASE_MESSAGING_SENDER_ID',
          ),
          projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
          iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
        ),
      );
      final messaging = FirebaseMessaging.instance;
      await messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      ready = true;
      messaging.onTokenRefresh.listen((token) => unawaited(register(token)));
      FirebaseMessaging.onMessage.listen((_) => unawaited(refreshInbox()));
      // Class links still pass the server check in openNotificationTarget.
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        unawaited(refreshInbox());
        tapped.value = message.data;
      });
      final initial = await messaging.getInitialMessage();
      if (initial != null) tapped.value = initial.data;
      await registerCurrentToken(register);
    } catch (e) {
      debugPrint('[FirebasePushBridge] init failed: $e');
    }
  }

  /// Registers this device if notifications are allowed. Asks only when [askPermission] is true.
  static Future<bool> registerCurrentToken(
    Future<bool> Function(String token) register, {
    bool askPermission = false,
  }) async {
    if (!ready) return false;
    try {
      final messaging = FirebaseMessaging.instance;
      final settings = askPermission
          ? await messaging.requestPermission()
          : await messaging.getNotificationSettings();
      if (settings.authorizationStatus != AuthorizationStatus.authorized &&
          settings.authorizationStatus != AuthorizationStatus.provisional) {
        return false;
      }
      final token = await messaging.getToken();
      return token != null && token.isNotEmpty && await register(token);
    } catch (e) {
      debugPrint('[FirebasePushBridge] registration failed: $e');
      return false;
    }
  }

  static Future<void> deleteToken() async {
    if (!ready) return;
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (e) {
      debugPrint('[FirebasePushBridge] token removal failed: $e');
    }
  }
}
