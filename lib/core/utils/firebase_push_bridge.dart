import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class FirebasePushBridge {
  static const enabled = bool.fromEnvironment('FIREBASE_PUSH_ENABLED');
  static bool ready = false;
  static final inboxRequested = ValueNotifier<bool>(false);
  static StreamSubscription<String>? _refresh;
  static StreamSubscription<RemoteMessage>? _messages;
  static StreamSubscription<RemoteMessage>? _opened;
  static Future<bool> init(
    Future<bool> Function(String) register,
    Future<void> Function() refreshInbox,
  ) async {
    if (!enabled ||
        kIsWeb ||
        ![
          TargetPlatform.android,
          TargetPlatform.iOS,
        ].contains(defaultTargetPlatform)) {
      return false;
    }
    try {
      if (Firebase.apps.isEmpty) {
        const project = String.fromEnvironment('FIREBASE_PROJECT_ID');
        if (project.isEmpty) {
          await Firebase.initializeApp();
        } else {
          await Firebase.initializeApp(
            options: const FirebaseOptions(
              apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
              appId: String.fromEnvironment('FIREBASE_APP_ID'),
              messagingSenderId: String.fromEnvironment(
                'FIREBASE_MESSAGING_SENDER_ID',
              ),
              projectId: project,
              iosBundleId: String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
            ),
          );
        }
      }
      ready = true;
      await FirebaseMessaging.instance
          .setForegroundNotificationPresentationOptions(
            alert: true,
            badge: true,
            sound: true,
          );
      await _refresh?.cancel();
      await _messages?.cancel();
      await _opened?.cancel();
      _refresh = FirebaseMessaging.instance.onTokenRefresh.listen((token) {
        unawaited(register(token).then<void>((_) {}));
      });
      _messages = FirebaseMessaging.onMessage.listen((_) {
        unawaited(refreshInbox());
      });
      // Open the authenticated inbox; its existing deep-link resolver checks access before navigation.
      _opened = FirebaseMessaging.onMessageOpenedApp.listen((_) {
        unawaited(refreshInbox());
        inboxRequested.value = true;
      });
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) inboxRequested.value = true;
      await currentToken(register);
      return true;
    } catch (_) {
      ready = false;
      return false;
    }
  }

  static Future<void> removeToken() async {
    if (!ready) {
      return;
    }
    try {
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
  }

  static Future<bool> currentToken(
    Future<bool> Function(String) register, {
    bool askPermission = false,
  }) async {
    if (!ready) return false;
    try {
      final settings = askPermission
          ? await FirebaseMessaging.instance.requestPermission()
          : await FirebaseMessaging.instance.getNotificationSettings();
      if (![
        AuthorizationStatus.authorized,
        AuthorizationStatus.provisional,
      ].contains(settings.authorizationStatus)) {
        return false;
      }
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) return false;
      return await register(token);
    } catch (_) {
      return false;
    }
  }
}
