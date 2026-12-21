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
import 'package:vbat_ponsel/features/profile/presentation/pages/badges_page.dart';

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

  group('T33 streak and badges', () {
    final today = DateTime.now().toUtc().add(const Duration(hours: 7));
    String day(int back) => DateTime.utc(
      today.year,
      today.month,
      today.day - back,
    ).toIso8601String().substring(0, 10);

    test('reads the map the server returns and the old list shape', () {
      expect(
        GamificationRepository.readStreak({
          'current_streak': 4,
          'last_activity_date': day(0),
          'active_today': true,
        }),
        4,
      );
      expect(
        GamificationRepository.readStreak([
          {'type': 'login', 'current_streak': 9, 'last_activity_date': day(0)},
          {'type': 'learning', 'current_streak': 5, 'last_activity_date': day(1)},
        ]),
        5,
      );
      // An old server never resets the count, so a break shows 0, not the old number.
      expect(
        GamificationRepository.readStreak([
          {'type': 'learning', 'current_streak': 5, 'last_activity_date': day(2)},
        ]),
        0,
      );
      expect(GamificationRepository.readStreak(const []), 0);
      expect(GamificationRepository.readStreak('broken'), isNull);
    });

    test('a failed request keeps what the server said before', () async {
      SessionManager.isLoggedIn.value = true;
      SessionManager.streakDaysNotifier.value = 3;
      SessionManager.unlockedBadgeCodes.value = {'streak_7'};
      final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'))
        ..httpClientAdapter = FixtureAdapter((_) => jsonBody({}, 500));
      await SessionManager.syncGamificationFromBackend(
        repository: GamificationRepository(api: ApiClient(dio: dio)),
      );
      expect(SessionManager.streakDaysNotifier.value, 3);
      expect(SessionManager.unlockedBadgeCodes.value, {'streak_7'});
    });

    test('completing a material, quiz or assignment refreshes streak and badges', () async {
      SessionManager.isLoggedIn.value = true;
      final adapter = FixtureAdapter((o) {
        if (o.path == '/streaks') {
          return jsonBody({
            'success': true,
            'data': {
              'current_streak': 1,
              'last_activity_date': day(0),
              'active_today': true,
            },
          });
        }
        if (o.path == '/achievements') {
          return jsonBody({
            'success': true,
            'data': [
              {
                'badge': {'code': 'lesson_complete'},
              },
            ],
          });
        }
        if (o.path == '/badges') {
          return jsonBody({
            'success': true,
            'data': [
              {
                'code': 'lesson_complete',
                'name': 'Tamat Materi',
                'description': 'Menyelesaikan pelajaran pertama',
                'xp_reward': 10,
              },
            ],
          });
        }
        if (o.path == '/lms/materials/12/complete') {
          return jsonBody({
            'success': true,
            'data': {
              'progress': {'completed': true},
            },
          });
        }
        return jsonBody({'success': true, 'data': {}});
      });
      final api = ApiClient(
        dio: Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'))
          ..httpClientAdapter = adapter,
      );
      Future<int> refreshesAfter(Future<void> Function() call) async {
        final before = adapter.requests.where((r) => r.path == '/streaks').length;
        await call();
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return adapter.requests.where((r) => r.path == '/streaks').length - before;
      }

      expect(await refreshesAfter(() => api.get('/lms/quizzes/3')), 0);
      expect(await refreshesAfter(() => api.post('/lms/materials/12/complete')), 1);
      expect(SessionManager.streakDaysNotifier.value, 1);
      expect(SessionManager.unlockedBadgeCodes.value, {'lesson_complete'});
      expect(SessionManager.badgeCatalog.value.single['name'], 'Tamat Materi');
      // The same material reported again does not ask a second time.
      expect(await refreshesAfter(() => api.post('/lms/materials/12/complete')), 0);
      expect(await refreshesAfter(() => api.post('/lms/attempts/8/submit')), 1);
      expect(await refreshesAfter(() => api.post('/lms/assignments/4/submit')), 1);
      // A reading event before the end is not a completion.
      expect(await refreshesAfter(() => api.post('/lms/reading/abc/events')), 0);
    });

    testWidgets('the badge page names badges from /badges and tells when the reminder comes', (
      tester,
    ) async {
      SessionManager.isLoggedIn.value = true;
      SessionManager.badgeCatalog.value = [
        {
          'code': 'streak_7',
          'name': '7 Hari Berturut',
          'description': 'Belajar 7 hari berturut-turut',
          'xp_reward': 50,
        },
        {
          'code': 'quiz_master',
          'name': 'Rajin Kuis',
          'description': 'Menyelesaikan 10 kuis',
          'xp_reward': 30,
        },
      ];
      SessionManager.unlockedBadgeCodes.value = {'streak_7'};
      addTearDown(() => SessionManager.badgeCatalog.value = const []);
      await tester.pumpWidget(const MaterialApp(home: BadgesPage()));
      await tester.pumpAndSettle();
      expect(find.text('7 Hari Berturut'), findsOneWidget);
      expect(find.text('Rajin Kuis'), findsNWidgets(2));
      expect(find.text('Menyelesaikan 10 kuis'), findsOneWidget);
      // Built-in names no longer show up.
      expect(find.text('Mentor'), findsNothing);
      expect(find.text('Streak 7'), findsNothing);
      expect(find.textContaining('pukul 19.00'), findsOneWidget);
      expect(find.textContaining('materi, kuis, atau tugas'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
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
