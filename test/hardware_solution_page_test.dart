import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/results_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_results_page.dart';

class _HardwareFixtureAdapter implements HttpClientAdapter {
  /// The server answer for the dashboard; null keeps the default fixture.
  Map<String, dynamic>? dashboard;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.contains('/auth/me')) {
      return _json({
        'success': true,
        'data': {
          'id': 7,
          'email': 'andi@example.com',
          'name': 'Andi',
          'role': 'student',
          'membership': 'KTA-7',
          'is_active_member': true,
        },
      });
    }
    if (dashboard != null) return _json(dashboard!);
    return _json({
      'success': true,
      'data': {
        'courses': [
          {
            'course': {'id': 1, 'title': 'Kelas Android'},
            'progress': {'percent': 100, 'completed': true},
            'access': {'has_access': true, 'reason': 'accessible'},
            'hardware': {
              'has_access': true,
              'reason': 'eligible',
              'courses': [
                {
                  'id': 101,
                  'title': 'A52 mati total setelah kena air',
                  'description': 'Samsung · Mati total · 6 langkah · skema',
                },
                {
                  'id': 102,
                  'title': 'Redmi Note 10 bootloop logo',
                  'description': 'Xiaomi · Bootloop · 4 langkah',
                },
              ],
            },
            'can_issue_certificate': false,
            'certificate_id': null,
          },
          {
            'course': {'id': 2, 'title': 'Kelas iPhone'},
            'progress': {'percent': 60, 'completed': false},
            'access': {'has_access': true, 'reason': 'accessible'},
            'hardware': {
              'has_access': false,
              'reason': 'locked_prerequisite',
              'courses': [],
            },
            'can_issue_certificate': false,
            'certificate_id': null,
          },
        ],
        'items': [],
        'page': 1,
        'last_page': 1,
      },
    });
  }

  ResponseBody _json(Object body) => ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: ['application/json; charset=utf-8'],
    },
  );

  @override
  void close({bool force = false}) {}
}

void main() {
  late ResultsRepository repository;
  late _HardwareFixtureAdapter adapter;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    adapter = _HardwareFixtureAdapter();
    SessionManager.dioFactoryOverride = (options) =>
        Dio(options)..httpClientAdapter = adapter;
    await SessionManager.saveSession(
      token: 'hs-test-token',
      name: 'Andi',
      email: 'andi@example.com',
    );
    repository = ResultsRepository(
      ApiClient(
        dio: Dio(BaseOptions(baseUrl: 'https://test.vbat.local/api/v1'))
          ..httpClientAdapter = adapter,
      ),
    );
  });

  Widget wrapHardware() {
    final router = GoRouter(
      initialLocation: '/hardware-solution',
      routes: [
        GoRoute(
          path: '/hardware-solution',
          builder: (_, _) => LearningResultsPage(
            section: 'hardware',
            repository: repository,
          ),
        ),
        GoRoute(
          path: '/courses/:id',
          builder: (_, state) =>
              Scaffold(body: Text('course_${state.pathParameters['id']}')),
        ),
        GoRoute(
          path: '/subscription',
          builder: (_, _) => const Scaffold(body: Text('subscription_route')),
        ),
        GoRoute(
          path: '/main',
          builder: (_, _) => const Scaffold(body: Text('main_route')),
        ),
      ],
    );
    return MaterialApp.router(
      theme: ThemeManager.lightTheme,
      routerConfig: router,
    );
  }

  testWidgets('02h Hardware Solution brand & category filters and 02i locked sheet work', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapHardware());
    await tester.pumpAndSettle();

    expect(find.text('Hardware Solution'), findsOneWidget);
    expect(find.text('Pilih brand HP'), findsOneWidget);
    expect(find.text('Kategori kasus'), findsOneWidget);
    expect(find.text('Samsung'), findsOneWidget);
    expect(find.text('A52 mati total setelah kena air'), findsOneWidget);
    expect(find.text('Redmi Note 10 bootloop logo'), findsOneWidget);

    await tester.tap(find.text('Samsung'));
    await tester.pumpAndSettle();
    expect(find.text('Samsung · 1 kasus'), findsOneWidget);
    expect(find.text('A52 mati total setelah kena air'), findsOneWidget);
    expect(find.text('Redmi Note 10 bootloop logo'), findsNothing);

    await tester.tap(find.text('Samsung'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bootloop'));
    await tester.pumpAndSettle();
    expect(find.text('Redmi Note 10 bootloop logo'), findsOneWidget);
    expect(find.text('A52 mati total setelah kena air'), findsNothing);

    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kelas iPhone'));
    await tester.pumpAndSettle();
    expect(find.text('Hardware Solution masih terkunci'), findsOneWidget);
    expect(find.text('Lanjutkan Kelas iPhone'), findsOneWidget);
    expect(
      find.text(
        'Selesaikan semua materi Kelas iPhone untuk membuka kasus Hardware Solution terkait.',
      ),
      findsOneWidget,
    );
    await tester.tap(find.text('Nanti saja'));
    await tester.pumpAndSettle();
    expect(find.text('Hardware Solution masih terkunci'), findsNothing);
  });

  testWidgets('a class at 100% stays locked while the server denies access', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    // Finished, but without an active premium access the server says no and
    // may still name the cases; the app must not show them.
    adapter.dashboard = {
      'success': true,
      'data': {
        'courses': [
          {
            'course': {'id': 1, 'title': 'Kelas Android'},
            'progress': {'percent': 100, 'completed': true},
            'access': {'has_access': true, 'reason': 'accessible'},
            'hardware': {
              'has_access': false,
              'reason': 'locked_entitlement',
              'courses': [
                {
                  'id': 101,
                  'title': 'A52 mati total setelah kena air',
                  'description': 'Samsung · Mati total · 6 langkah · skema',
                },
              ],
            },
            'can_issue_certificate': true,
            'certificate_id': null,
          },
        ],
        'items': [],
        'page': 1,
        'last_page': 1,
      },
    };

    await tester.pumpWidget(wrapHardware());
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Hardware Solution terbuka setelah kelas selesai 100% dan langganan aktif.',
      ),
      findsOneWidget,
    );
    expect(find.text('A52 mati total setelah kena air'), findsNothing);

    await tester.tap(find.text('Kelas Android'));
    await tester.pumpAndSettle();
    expect(find.text('Hardware Solution masih terkunci'), findsOneWidget);
    // The class is done, so the sheet must ask for premium, not for lessons.
    expect(find.textContaining('Selesaikan semua materi'), findsNothing);
    expect(
      find.text(
        'Kelas Android sudah selesai. Aktifkan premium untuk membuka kasus Hardware Solution terkait.',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Beli atau perpanjang premium'));
    await tester.pumpAndSettle();
    expect(find.text('subscription_route'), findsOneWidget);
  });
}
