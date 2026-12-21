import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/firebase_push_bridge.dart';
import 'package:vbat_ponsel/core/utils/google_auth.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/register_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/checkout_page.dart';
import 'package:vbat_ponsel/features/core/presentation/pages/update_required_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_detail_page.dart';
import 'package:vbat_ponsel/features/main_navigation/presentation/pages/main_scaffold.dart';
import 'package:vbat_ponsel/features/notifikasi/presentation/pages/notification_page.dart';
import 'package:vbat_ponsel/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:vbat_ponsel/features/onboarding/presentation/pages/splash_page.dart';
import 'package:vbat_ponsel/main.dart' as app;

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  (TestWidgetsFlutterBinding.instance as AutomatedTestWidgetsFlutterBinding).defaultTestTimeout = const Timeout(Duration(seconds: 20));
  late FixtureAdapter session;
  late FixtureAdapter config;

  Map<String, dynamic> account() => {
    'success': true,
    'data': {
      'token': 'token7',
      'user': {'id': 7, 'name': 'User 7', 'email': 'user7@example.test'},
    },
  };

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({'has_seen_onboarding': false});
    session = FixtureAdapter(
      (r) => jsonBody(switch (r.path) {
        '/auth/login' || '/auth/register' || '/auth/oauth/callback' =>
          account(),
        '/auth/me' => profile(7),
        _ => {'success': true, 'data': <String, dynamic>{}},
      }),
    );
    config = FixtureAdapter((_) => jsonBody({'data': {}}));
    SessionManager.dioFactoryOverride = (o) =>
        Dio(o)..httpClientAdapter = session;
    AppConfigStore.dioOverride = Dio()..httpClientAdapter = config;
  });

  tearDown(() async {
    AppConfigStore.updateRequired.value = false;
    SessionManager.currentTabIndex.value = 0;
    FirebasePushBridge.tapped.value = null;
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    AppConfigStore.dioOverride = null;
  });

  Future<void> signIn() async {
    expect(
      await SessionManager.saveSession(token: 'token7', name: '', email: ''),
      isTrue,
    );
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.runAsync(pumpEventQueue);
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30));
  }

  void phone(WidgetTester tester) {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('expired session', () {
    ApiClient refusing([Completer<void>? gate]) => ApiClient(
      dio: Dio()
        ..httpClientAdapter = FixtureAdapter((_) async {
          await gate?.future;
          return jsonBody({'message': 'Unauthenticated.'}, 401);
        }),
    );

    test('requests failing together end the session once', () async {
      await signIn();
      final before = SessionManager.sessionExpired.value;
      final version = SessionManager.sessionVersion;
      final api = refusing();
      await Future.wait([
        for (var i = 0; i < 3; i++)
          expectLater(api.get('/x$i'), throwsA(isA<DioException>())),
      ]);
      await pumpEventQueue();
      expect(SessionManager.isLoggedIn.value, isFalse);
      expect(SessionManager.sessionExpired.value, before + 1);
      expect(SessionManager.sessionVersion, version + 1);
      expect(
        await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
        isNull,
      );
      expect(
        session.requests.where((r) => r.path == '/auth/logout'),
        isEmpty,
        reason: 'the token is already dead',
      );
    });

    test('a refusal of the old token leaves the new session alone', () async {
      await signIn();
      final gate = Completer<void>();
      final late = expectLater(
        refusing(gate).get('/x'),
        throwsA(isA<DioException>()),
      );
      await pumpEventQueue();
      await SessionManager.saveSession(token: 'token8', name: '', email: '');
      gate.complete();
      await late;
      expect(SessionManager.isLoggedIn.value, isTrue);
    });

    test('wrong credentials and guests end nothing', () async {
      final before = SessionManager.sessionExpired.value;
      await expectLater(refusing().get('/x'), throwsA(isA<DioException>()));
      await signIn();
      await expectLater(
        refusing().post('/auth/login'),
        throwsA(isA<DioException>()),
      );
      expect(SessionManager.isLoggedIn.value, isTrue);
      expect(SessionManager.sessionExpired.value, before);
    });

    test('the check on return to the app reports it too', () async {
      await signIn();
      final before = SessionManager.sessionExpired.value;
      session.respond = (_) => jsonBody({'message': 'x'}, 401);
      await SessionManager.fetchProfileFromBackend();
      expect(SessionManager.sessionExpired.value, before + 1);
    });
  });

  group('minimum version', () {
    test('versions are compared as numbers', () {
      expect(AppConfigStore.isOlder('1.0.9', '1.0.10'), isTrue);
      expect(AppConfigStore.isOlder('1.0.10', '1.0.9'), isFalse);
      expect(AppConfigStore.isOlder('1.0.0', '1.1.0'), isTrue);
      expect(AppConfigStore.isOlder('1.0.0', '1.0'), isFalse);
      expect(AppConfigStore.isOlder('1.0.0', '1.0.0+4'), isFalse);
      expect(AppConfigStore.isOlder('1.0.0', ''), isFalse);
      expect(AppConfigStore.isOlder('1.0.0', 'baru'), isFalse);
    });

    test('the version in the code is the released one', () {
      // A forgotten constant would lock everybody out of the new release.
      expect(
        File('pubspec.yaml').readAsStringSync(),
        contains('\nversion: ${AppConfig.appVersion}+${AppConfig.buildNumber}'),
      );
    });

    testWidgets('an old app shows only the update page, with the store', (
      tester,
    ) async {
      phone(tester);
      final launched = <String>[];
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'launch') {
          launched.add((call.arguments as Map)['url'] as String);
        }
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      AppRouter.router.go('/about');
      await tester.pumpWidget(
        MaterialApp.router(routerConfig: AppRouter.router),
      );
      await settle(tester);

      config.respond = (_) => jsonBody({
        'data': {'min_app_version': '1.1.0'},
      });
      await tester.runAsync(() => AppConfigStore.ensureLoaded(force: true));
      await settle(tester);
      expect(find.byType(UpdateRequiredPage), findsOneWidget);
      AppRouter.router.go('/main');
      await settle(tester);
      expect(find.byType(UpdateRequiredPage), findsOneWidget);

      await tester.tap(find.text('Buka toko aplikasi'));
      await settle(tester);
      expect(launched.single, AppConfig.androidStoreUrl);

      // The admin lowers the minimum again.
      config.respond = (_) => jsonBody({
        'data': {'min_app_version': '1.0.0'},
      });
      await tester.runAsync(() => AppConfigStore.ensureLoaded(force: true));
      await settle(tester);
      expect(find.byType(UpdateRequiredPage), findsNothing);
      await close(tester);
    });
  });

  group('start', () {
    Future<void> start(WidgetTester tester) async {
      phone(tester);
      AppRouter.router.go('/');
      // Session storage must run on the real clock, or the next test hangs.
      await tester.runAsync(() async {
        await app.main();
        await pumpEventQueue();
      });
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    }

    // The splash is built by `runApp` itself, so its timer is a real one.
    Future<void> realTime(WidgetTester tester, Duration time) =>
        tester.runAsync(() => Future<void>.delayed(time));

    testWidgets('a silent server does not hold back the first frame', (
      tester,
    ) async {
      await const FlutterSecureStorage().write(
        key: 'vbat_auth_token',
        value: 'token7',
      );
      final silence = Completer<ResponseBody>();
      session.respond = config.respond = (_) => silence.future;
      await start(tester);
      expect(find.byType(SplashPage), findsOneWidget);
      // Nor does it keep the user on the splash.
      await realTime(tester, const Duration(seconds: 2));
      expect(find.byType(SplashPage), findsOneWidget);
      await realTime(tester, const Duration(seconds: 3));
      await settle(tester);
      expect(find.byType(OnboardingPage), findsOneWidget);
      await close(tester);
    });

    testWidgets('a tapped notification without a link opens the inbox after the splash', (
      tester,
    ) async {
      await start(tester);
      FirebasePushBridge.tapped.value = {'deep_link': '', 'event_key': 'b:1'};
      await settle(tester);
      expect(find.byType(SplashPage), findsOneWidget);
      await realTime(tester, const Duration(seconds: 2));
      await settle(tester);
      expect(find.byType(NotificationPage), findsOneWidget);
      expect(FirebasePushBridge.tapped.value, isNull);
      await close(tester);
    });

    testWidgets('a tapped notification that started the app opens its link', (
      tester,
    ) async {
      FirebasePushBridge.tapped.value = {'deep_link': '/info/magang-1'};
      await start(tester);
      await realTime(tester, const Duration(seconds: 2));
      await settle(tester);
      expect(find.byType(ForumDetailPage), findsOneWidget);
      expect(
        tester.widget<ForumDetailPage>(find.byType(ForumDetailPage)).slug,
        'magang-1',
      );
      await close(tester);
    });

    testWidgets('a tapped streak notification leaves the page it finds for the home tab', (
      tester,
    ) async {
      await start(tester);
      await realTime(tester, const Duration(seconds: 2));
      await settle(tester);
      AppRouter.router.go('/about');
      await settle(tester);
      expect(find.byType(MainScaffold), findsNothing);
      FirebasePushBridge.tapped.value = {'deep_link': '/main'};
      await settle(tester);
      expect(find.byType(MainScaffold), findsOneWidget);
      expect(SessionManager.currentTabIndex.value, 0);
      await close(tester);
    });

    testWidgets('an expired session opens one login page, from any tab', (
      tester,
    ) async {
      await start(tester);
      await realTime(tester, const Duration(seconds: 2));
      await tester.runAsync(signIn);
      SessionManager.currentTabIndex.value = 4;
      AppRouter.router.go('/main');
      await settle(tester);
      expect(find.byType(MainScaffold), findsOneWidget);
      await tester.runAsync(() async {
        SessionManager.endRefusedSession('Bearer token7');
        await pumpEventQueue();
      });
      await settle(tester);
      expect(find.byType(LoginPage, skipOffstage: false), findsOneWidget);
      expect(
        find.text('Sesi berakhir. Silakan masuk kembali.'),
        findsOneWidget,
      );
      expect(AppRouter.router.canPop(), isFalse);
      await close(tester);
    });
  });

  group('login page', () {
    late GoRouter router;

    Future<void> openFromCheckout(WidgetTester tester) async {
      phone(tester);
      router = GoRouter(
        initialLocation: '/checkout',
        routes: [
          GoRoute(path: '/main', builder: (_, _) => const Text('utama')),
          GoRoute(path: '/login', builder: (_, _) => const LoginPage()),
          GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
          GoRoute(
            path: '/checkout',
            builder: (_, _) => const CheckoutPage(
              packageId: 1,
              packageTitle: 'Kelas Android',
              packagePrice: 'Rp800.000',
            ),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await settle(tester);
      await tester.tap(find.text('Bayar sekarang'));
      await settle(tester);
      expect(find.byType(LoginPage), findsOneWidget);
    }

    void expectCheckout() {
      expect(find.byType(LoginPage, skipOffstage: false), findsNothing);
      expect(find.byType(CheckoutPage), findsOneWidget);
      expect(find.widgetWithText(TextField, 'User 7'), findsOneWidget);
    }

    testWidgets('returns to the checkout that asked for it', (tester) async {
      await openFromCheckout(tester);
      await tester.enterText(find.byType(TextField).at(0), 'user7@example.test');
      await tester.enterText(find.byType(TextField).at(1), 'rahasia');
      await tester.pump();
      await tester.runAsync(() async {
        await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
        await pumpEventQueue();
      });
      await settle(tester);
      expectCheckout();
      await close(tester);
    });

    testWidgets('a Google sign-in returns to the checkout as well', (
      tester,
    ) async {
      AppConfig.googleServerClientId = 'web-client';
      GoogleAuth.signInOverride = () async =>
          (idToken: 'id-token', email: 'user7@gmail.com');
      GoogleAuth.signOutOverride = () async {};
      addTearDown(() {
        AppConfig.googleServerClientId = '';
        GoogleAuth.signInOverride = null;
        GoogleAuth.signOutOverride = null;
      });
      config.respond = (_) => jsonBody({
        'data': {
          'auth_providers': ['google'],
        },
      });
      await tester.runAsync(() => AppConfigStore.ensureLoaded(force: true));
      await openFromCheckout(tester);
      await tester.ensureVisible(find.text('Lanjutkan dengan Google'));
      await tester.runAsync(() async {
        await tester.tap(find.text('Lanjutkan dengan Google'));
        await pumpEventQueue();
      });
      await settle(tester);
      expect(
        session.requests.where((r) => r.path == '/auth/oauth/callback'),
        hasLength(1),
      );
      expectCheckout();
      await close(tester);
    });

    testWidgets('a new account returns to the checkout as well', (
      tester,
    ) async {
      await openFromCheckout(tester);
      await tester.ensureVisible(find.text('Daftar'));
      await tester.tap(find.text('Daftar'));
      await settle(tester);
      for (final (i, text) in [
        'User 7',
        'user7@example.test',
        'rahasia12',
        'rahasia12',
      ].indexed) {
        await tester.enterText(find.byType(TextField).at(i), text);
      }
      await tester.pump();
      final submit = find.descendant(
        of: find.byType(RegisterPage),
        matching: find.byType(ElevatedButton),
      );
      await tester.ensureVisible(submit.first);
      await tester.runAsync(() async {
        await tester.tap(submit.first);
        await pumpEventQueue();
      });
      await settle(tester);
      await settle(tester);
      expect(find.byType(RegisterPage, skipOffstage: false), findsNothing);
      expectCheckout();
      await close(tester);
    });

    testWidgets('closes when the session comes back by itself', (tester) async {
      await openFromCheckout(tester);
      await tester.runAsync(signIn);
      await settle(tester);
      expect(find.byType(LoginPage, skipOffstage: false), findsNothing);
      expect(find.byType(CheckoutPage), findsOneWidget);

      SessionManager.isLoggedIn.value = false;
      router.go('/login');
      await settle(tester);
      SessionManager.isLoggedIn.value = true;
      await settle(tester);
      expect(find.text('utama'), findsOneWidget);
      await close(tester);
    });
  });
}
