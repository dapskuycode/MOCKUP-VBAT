import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/bookmark_helper.dart';
import 'package:vbat_ponsel/core/utils/firebase_push_bridge.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AppConfig.init();
  await ThemeManager.init();
  runApp(const MyApp());
  SessionManager.refreshOnResume();
  // Offline reading events go out once a session is verified again.
  SessionManager.isLoggedIn.addListener(OfflineMediaManager.syncWhenOnline);
  AppLifecycleListener(onResume: OfflineMediaManager.syncWhenOnline);
  SessionManager.sessionExpired.addListener(_openLogin);
  FirebasePushBridge.tapped.addListener(_openTappedPush);
  AppRouter.router.routerDelegate.addListener(_openTappedPush);
  _startServices();
}

/// Everything that may wait for the server; the first frame never does.
Future<void> _startServices() async {
  final session = SessionManager.initSession();
  OfflineMediaManager.init();
  SponsorTierStore.load();
  AppConfigStore.ensureLoaded();
  await session;
  // Does nothing unless a refused session has dropped the first answer.
  AppConfigStore.ensureLoaded();
  WishlistHelper.init();
  BookmarkHelper.init();
  PushNotificationService.initialize();
}

void _openLogin() => AppRouter.router.go('/login?expired=1');

void _openTappedPush() {
  // The splash replaces every page when it is done, so the target waits for it.
  final data = FirebasePushBridge.tapped.value;
  final delegate = AppRouter.router.routerDelegate;
  final path = delegate.currentConfiguration.uri.path;
  final context = delegate.navigatorKey.currentContext;
  if (data == null || path.isEmpty || path == '/' || context == null) return;
  FirebasePushBridge.tapped.value = null;
  final item = PushNotificationItem.fromPayload(data);
  if (item.target == null) {
    AppRouter.router.push('/notification');
  } else {
    PushNotificationService.openNotificationTarget(item, context: context);
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, currentThemeMode, child) {
        return MaterialApp.router(
          title: 'VBat Ponsel',
          debugShowCheckedModeBanner: false,
          theme: ThemeManager.lightTheme,
          darkTheme: ThemeManager.darkTheme,
          themeMode: currentThemeMode,
          routerConfig: AppRouter.router,
        );
      },
    );
  }
}
