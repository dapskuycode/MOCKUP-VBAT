import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_page.dart';
import 'package:vbat_ponsel/features/profile/data/repositories/gamification_repository.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/about_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

Widget _wrapRouter(Widget home) {
  ThemeManager.themeModeNotifier.value = ThemeMode.dark;
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(path: '/forum-detail', builder: (_, _) => const SizedBox()),
      GoRoute(path: '/create-thread', builder: (_, _) => const SizedBox()),
    ],
  );
  return MaterialApp.router(
    theme: ThemeData.light(useMaterial3: true),
    darkTheme: ThemeData.dark(useMaterial3: true),
    themeMode: ThemeMode.dark,
    routerConfig: router,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SessionManager.isLoggedIn.value = false;
    SessionManager.streakDaysNotifier.value = 0;
    SessionManager.unlockedBadgeCodes.value = {};
  });

  test('GamificationRepository syncs streak and unlocked badges into SessionManager', () async {
    SessionManager.isLoggedIn.value = true;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter((options) async {
      if (options.path.endsWith('/streaks')) {
        return jsonBody({
          'success': true,
          'data': {'current_streak': 14},
        }, 200);
      }
      if (options.path.endsWith('/achievements')) {
        return jsonBody({
          'success': true,
          'data': [
            {'code': 'first_login'},
            {'badge': {'code': 'streak_30'}},
          ],
        }, 200);
      }
      return jsonBody({'message': 'Not found'}, 404);
    });

    await SessionManager.syncGamificationFromBackend(
      repository: GamificationRepository(api: ApiClient(dio: dio)),
    );

    expect(SessionManager.streakDaysNotifier.value, 14);
    expect(
      SessionManager.unlockedBadgeCodes.value,
      containsAll(['first_login', 'streak_30']),
    );
  });

  testWidgets('ForumPage renders live /info announcements from server', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);

    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter((options) async {
      if (options.path.endsWith('/info')) {
        return jsonBody({
          'success': true,
          'data': [
            {
              'id': 99,
              'slug': 'live-youtube-bedah-ic',
              'title': 'Live YouTube Bedah IC Power',
              'category': 'Pengumuman',
              'body': 'Tonton live stream resmi VBAT malam ini.',
              'cta_label': 'Tonton di YouTube',
              'external_url': 'https://youtube.com/watch?v=abc123',
              'published_at': '2026-12-18T10:00:00Z',
            },
          ],
        }, 200);
      }
      return jsonBody({'message': 'Not found'}, 404);
    });

    await tester.pumpWidget(
      _wrapRouter(ForumPage(repository: InfoRepository(api: ApiClient(dio: dio)))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Live YouTube Bedah IC Power'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AboutPage fetches live /legal/terms content in policy sheet', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);

    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter((options) async {
      if (options.path.endsWith('/legal/terms')) {
        return jsonBody({
          'success': true,
          'data': {'content': 'Syarat dan Ketentuan Resmi Versi Server 2026.'},
        }, 200);
      }
      return jsonBody({'message': 'Not found'}, 404);
    });

    await tester.pumpWidget(
      _wrapRouter(AboutPage(apiClient: ApiClient(dio: dio))),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Syarat & ketentuan layanan'));
    await tester.pumpAndSettle();

    expect(
      find.text('Syarat dan Ketentuan Resmi Versi Server 2026.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
