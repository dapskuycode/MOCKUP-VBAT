import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/register_page.dart';
import 'package:vbat_ponsel/features/main_navigation/presentation/pages/main_scaffold.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/guest_profile_page.dart';

class _LoginObserver extends NavigatorObserver {
  int loginPushes = 0;
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    if (route.settings.name == 'login') loginPushes++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final config = File('.dart_tool/package_config.json');
    final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
    final root = config.absolute.uri.resolve(
      packages.singleWhere((p) => p['name'] == 'flutter')['rootUri'] as String,
    );
    for (final entry in {
      'Inter': 'Roboto-Regular.ttf',
      'MaterialIcons': 'MaterialIcons-Regular.otf',
    }.entries) {
      final font = File.fromUri(
        Uri.parse(
          '$root/',
        ).resolve('../../bin/cache/artifacts/material_fonts/${entry.value}'),
      );
      await (FontLoader(entry.key)..addFont(
            Future.value(ByteData.sublistView(font.readAsBytesSync())),
          ))
          .load();
    }
  });
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    SessionManager.currentToken = null;
    SessionManager.isLoggedIn.value = false;
    SessionManager.currentTabIndex.value = 4;
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
  });

  Future<GoRouter> mount(WidgetTester tester, _LoginObserver observer) async {
    tester.view.physicalSize = const Size(402, 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/main',
      observers: [observer],
      routes: [
        GoRoute(path: '/main', builder: (_, _) => const MainScaffold()),
        GoRoute(
          path: '/login',
          name: 'login',
          builder: (_, _) => const LoginPage(),
        ),
        GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: ThemeManager.lightTheme,
        darkTheme: ThemeManager.darkTheme,
        themeMode: ThemeMode.system,
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    return router;
  }

  Future<void> keyboardFrames(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      tester.view.viewInsets = FakeViewPadding(bottom: i.isEven ? 320 : 0);
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('guest rebuilds do not open login without an action', (
    tester,
  ) async {
    final observer = _LoginObserver();
    await mount(tester, observer);
    expect(find.byType(GuestProfilePage), findsOneWidget);
    await keyboardFrames(tester);
    ThemeManager.themeModeNotifier.value = ThemeMode.dark;
    await tester.pump(const Duration(milliseconds: 400));
    expect(observer.loginPushes, 0);
    expect(find.byType(LoginPage, skipOffstage: false), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'logout, keyboard and register keep one login route across repeated sessions',
    (tester) async {
      final observer = _LoginObserver();
      final router = await mount(tester, observer);
      for (var cycle = 0; cycle < 2; cycle++) {
        SessionManager.isLoggedIn.value = true;
        await tester.runAsync(() => SessionManager.logout(revoke: false));
        await tester.pumpAndSettle();
        expect(observer.loginPushes, cycle + 1);
        expect(find.byType(LoginPage, skipOffstage: false), findsOneWidget);
        await tester.tap(find.byType(TextFormField).first);
        await tester.enterText(
          find.byType(TextFormField).first,
          'qa@example.test',
        );
        await keyboardFrames(tester);
        expect(observer.loginPushes, cycle + 1);
        router.push('/register');
        await tester.pumpAndSettle();
        await tester.tap(find.byType(TextFormField).first);
        await tester.enterText(find.byType(TextFormField).first, 'Nama QA');
        await keyboardFrames(tester);
        expect(observer.loginPushes, cycle + 1);
        expect(find.byType(LoginPage, skipOffstage: false), findsOneWidget);
        expect(find.byType(RegisterPage), findsOneWidget);
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        router.pop();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byType(LoginPage, skipOffstage: false), findsNothing);
        expect(find.byType(GuestProfilePage), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('rapid tab requests cannot stack login routes', (tester) async {
    final observer = _LoginObserver();
    final router = await mount(tester, observer);
    final openLogin = tester
        .widget<GestureDetector>(
          find
              .ancestor(
                of: find.text('Akun'),
                matching: find.byType(GestureDetector),
              )
              .first,
        )
        .onTap!;
    openLogin();
    openLogin();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(observer.loginPushes, 1);
    await keyboardFrames(tester);
    expect(find.byType(LoginPage, skipOffstage: false), findsOneWidget);
    router.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoginPage, skipOffstage: false), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
