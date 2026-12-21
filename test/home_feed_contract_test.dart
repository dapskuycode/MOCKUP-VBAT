import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_widget.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/video_player_page.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/home_page.dart';
import 'package:vbat_ponsel/features/home/presentation/widgets/flash_sale_popup_dialog.dart';
import 'package:vbat_ponsel/features/shop/data/repositories/feed_repository.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;
import 'lms_access_test.dart' show snapshot;
import 'pricelist_page_test.dart' show packageJson, paymentRepository;
import 'student_courses_test.dart' show syllabusJson;

/// Exactly the fields of `FeedService::formatMaterialItem`.
Map<String, dynamic> materialJson({
  Object id = 7,
  bool free = false,
  bool preview = false,
  String type = 'youtube_video',
}) => {
  'content_type': 'material',
  'id': id,
  'course_id': 1,
  'title': 'Materi $id',
  'description': null,
  'material_type': type,
  'thumbnail': 'https://cdn.contoh.test/materi-$id.jpg',
  'duration_seconds': 125,
  'is_free': free,
  'is_preview': preview,
  'instructor_name': 'Pengajar fixture',
  'created_at': '2026-12-01T10:00:00Z',
  if (free || preview) 'youtube_url': 'https://youtu.be/dQw4w9WgXcQ',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter courses;
  String? location;
  Map<String, dynamic>? extra;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    courses = FixtureAdapter((_) => jsonBody(syllabusJson()));
    location = extra = null;
  });
  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });

  Future<void> signIn(WidgetTester tester, {bool android = false}) =>
      tester.runAsync(() async {
        SessionManager.dioFactoryOverride = (o) => Dio(o)
          ..httpClientAdapter = FixtureAdapter(
            (r) => jsonBody(
              r.path == '/auth/me' ? profile(7) : snapshot(android: android),
            ),
          );
        await SessionManager.saveSession(token: 't', name: '', email: '');
        await SessionManager.refreshAccess();
      });

  Future<void> openHome(
    WidgetTester tester,
    List<Map<String, dynamic>> items, {
    ApiClient? apiClient,
  }) async {
    tester.view.physicalSize = const Size(393, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    FeedRepository.dio.httpClientAdapter = FixtureAdapter(
      (_) => jsonBody({'success': true, 'data': items, 'meta': {}}),
    );
    Widget record(BuildContext _, GoRouterState state) {
      location = state.uri.toString();
      extra = state.extra as Map<String, dynamic>?;
      return const Scaffold();
    }

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: GoRouter(
          initialLocation: '/home',
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, _) => HomePage(
                apiClient: apiClient,
                courses: CourseRepositoryImpl(
                  apiClient: ApiClient(
                    dio: Dio()..httpClientAdapter = courses,
                  ),
                ),
              ),
            ),
            GoRoute(path: '/video-player', builder: record),
            GoRoute(path: '/courses/:id', builder: record),
          ],
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<void> tapMaterial(WidgetTester tester, [Object id = 7]) async {
    await tester.tap(find.text('Materi $id'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('an event that lasts days keeps all its hours', (tester) async {
    final events = FixtureAdapter(
      (_) => jsonBody({
        'has_active_event': true,
        'events': [
          {
            'id': 1,
            'name': 'Promo Uji',
            'end_at': DateTime.now()
                .add(const Duration(hours: 50, minutes: 30))
                .toUtc()
                .toIso8601String(),
          },
        ],
      }),
    );
    await openHome(
      tester,
      [],
      apiClient: ApiClient(dio: Dio()..httpClientAdapter = events),
    );
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Berakhir'), findsOneWidget);
    expect(find.text('50'), findsOneWidget);
    await close(tester);
  });

  testWidgets('the promo popup shows only what the server sent', (
    tester,
  ) async {
    Future<void> show(Map<String, dynamic> item) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: FlashSalePopupDialog(
            key: UniqueKey(),
            item: item,
            onSuppressToday: () {},
          ),
        ),
      ),
    );

    await show({'id': 1, 'title': 'Obeng Uji', 'discount_price': 200000});
    expect(find.text('Obeng Uji'), findsOneWidget);
    expect(find.text('Rp200.000'), findsOneWidget);
    expect(find.text(':'), findsNothing);
    expect(find.textContaining('Tersisa'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
    expect(find.textContaining('dijual'), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);

    await show({
      'id': 1,
      'title': 'Obeng Uji',
      'price': 400000,
      'discount_price': 200000,
      'stock_total': 10,
      'stock_remaining': 4,
      'sponsor_name': 'Toko Uji',
      'ends_at': DateTime.now()
          .add(const Duration(hours: 30, minutes: 1))
          .toIso8601String(),
    });
    expect(find.text('-50%'), findsOneWidget);
    expect(find.text('Tersisa 4 dari 10 · dijual Toko Uji'), findsOneWidget);
    expect(find.text('30'), findsOneWidget);
    expect(find.text(':'), findsNWidgets(2));
    await close(tester);
  });

  testWidgets('cards show the thumbnail, the lock and the discount of the feed', (
    tester,
  ) async {
    await openHome(tester, [
      materialJson(id: 7),
      materialJson(id: 8, free: true),
      {
        'content_type': 'product',
        'id': 3,
        'name': 'LCD fixture',
        'price': 200000.0,
        'discount_price': 170000.0,
        'discount_percentage': 15,
        'image': '',
        'sponsor': {'id': 1, 'name': 'Mitra', 'tier': 'GOLD'},
      },
    ]);
    final previews = tester
        .widgetList<VideoPreviewWidget>(find.byType(VideoPreviewWidget))
        .toList();
    expect(previews.map((p) => p.fallbackImage), [
      'https://cdn.contoh.test/materi-7.jpg',
      'https://cdn.contoh.test/materi-8.jpg',
    ]);
    expect(previews.first.videoUrl, isEmpty, reason: 'paid: no media link');
    expect(find.text('Premium'), findsOneWidget, reason: 'only the paid one');
    final product = tester.widget<SirkuitProductCard>(
      find.byType(SirkuitProductCard),
    );
    expect(product.price, 'Rp170.000');
    expect(product.originalPrice, 'Rp200.000');
    expect(product.discountLabel, '-15%');
    await close(tester);
  });

  testWidgets('materials with the same title are all shown', (tester) async {
    await openHome(tester, [
      materialJson(id: 7)..['title'] = 'Pengenalan',
      materialJson(id: 8)..['title'] = 'Pengenalan',
      materialJson(id: 8)..['title'] = 'Pengenalan',
    ]);
    expect(find.text('Pengenalan'), findsNWidgets(2));
    await close(tester);
  });

  for (final (name, item, owner) in [
    ('a free material', materialJson(free: true), false),
    ('a paid material of an owner', materialJson(), true),
    ('a preview of an owner', materialJson(preview: true), true),
    ('a material with a text id', materialJson(id: '7', free: true), false),
  ]) {
    testWidgets('$name plays in full through its id', (tester) async {
      await signIn(tester, android: owner);
      await openHome(tester, [item]);
      await tapMaterial(tester);
      expect(courses.requests.single.path, '/lms/courses/1');
      expect(location, '/video-player');
      expect(extra!['materialId'], 7);
      expect(extra!['isPreview'], isNot(true));
      expect(extra!['isFreeClass'], item['is_free']);
      expect(extra!.containsKey('videoUrl'), isFalse);
      await close(tester);
    });
  }

  for (final signedIn in [true, false]) {
    testWidgets('a preview without access is limited, signed in: $signedIn', (
      tester,
    ) async {
      if (signedIn) await signIn(tester);
      courses.respond = (_) =>
          jsonBody(syllabusJson(state: 'locked_entitlement'));
      await openHome(tester, [materialJson(preview: true)]);
      await tapMaterial(tester);
      expect(location, '/video-player');
      expect(extra!['isPreview'], isTrue);
      expect(extra!['videoUrl'], 'https://youtu.be/dQw4w9WgXcQ');
      expect(extra!['courseId'], 1);
      expect(extra!['materialId'], isNull);
      await close(tester);
    });
  }

  final locked = syllabusJson();
  ((((locked['data'] as Map)['modules'] as List).single
              as Map)['activities']
          as List)
      .first['can_open'] = false;
  for (final (name, item, owner, response) in [
    ('a paid material without access', materialJson(), false,
      syllabusJson(state: 'locked_entitlement')),
    ('a lesson that is not unlocked yet', materialJson(), true, locked),
    ('a document', materialJson(free: true, type: 'pdf_document'), false, null),
    ('a preview without a link', materialJson(preview: true)
      ..['youtube_url'] = null, false, syllabusJson(state: 'expired')),
    ('a failing access check', materialJson(preview: true), true,
      {'success': false}),
  ]) {
    testWidgets('$name opens the class page', (tester) async {
      await signIn(tester, android: owner);
      if (response != null) courses.respond = (_) => jsonBody(response);
      await openHome(tester, [item]);
      await tapMaterial(tester);
      expect(location, '/courses/1');
      await close(tester);
    });
  }

  testWidgets('a second tap during the access check opens nothing twice', (
    tester,
  ) async {
    await signIn(tester, android: true);
    final gate = Completer<ResponseBody>();
    courses.respond = (_) => gate.future;
    await openHome(tester, [materialJson()]);
    await tapMaterial(tester);
    await tapMaterial(tester);
    expect(courses.requests, hasLength(1));
    expect(location, isNull);
    gate.complete(jsonBody(syllabusJson()));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(location, '/video-player');
    await close(tester);
  });

  group('preview page', () {
    Future<void> openPreview(WidgetTester tester, FixtureAdapter api) async {
      tester.view.physicalSize = const Size(393, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: VideoPlayerPage(
            isPreview: true,
            courseId: 1,
            payments: paymentRepository(api),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    ResponseBody answer(RequestOptions r, {String type = 'iphone'}) => jsonBody({
      'success': true,
      'data': r.path == '/courses/1'
          ? {'id': 1, 'type': type}
          : [
              packageJson(
                id: 1,
                code: 'android',
                extra: {'price': '800000.00', 'course_types': ['android']},
              ),
              packageJson(
                extra: {'course_types': ['android', 'iphone']},
              ),
              packageJson(
                id: 2,
                code: 'iphone',
                extra: {
                  'price': '2000000.00',
                  'final_price': 1900000,
                  'course_types': ['iphone'],
                },
              ),
              packageJson(
                id: 4,
                code: 'renewal',
                extra: {
                  'price': '100000.00',
                  'renewal_only': true,
                  'course_types': ['android', 'iphone'],
                },
              ),
            ],
    });

    testWidgets('names the lowest server price for the type of the class', (
      tester,
    ) async {
      await openPreview(tester, FixtureAdapter(answer));
      expect(find.text('Beli kelas · mulai Rp1.900.000'), findsOneWidget);
      await close(tester);
    });

    testWidgets('names no price when the server cannot tell it', (
      tester,
    ) async {
      await openPreview(
        tester,
        FixtureAdapter((_) => jsonBody({'success': false}, 500)),
      );
      expect(find.text('Lihat paket'), findsOneWidget);
      expect(find.textContaining('Rp'), findsNothing);
      await openPreview(
        tester,
        FixtureAdapter((r) => answer(r, type: 'hardware_solution')),
      );
      expect(find.text('Lihat paket'), findsOneWidget);
      await close(tester);
    });

    testWidgets('stops after 10 seconds of play and offers the packages', (
      tester,
    ) async {
      await openPreview(tester, FixtureAdapter(answer));
      await tester.tap(find.text('Putar'));
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('Preview 10 detik selesai'), findsNothing);
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(find.text('Preview 10 detik selesai'), findsOneWidget);
      expect(find.text('Lihat paket kelas'), findsOneWidget);
      expect(find.textContaining('Kelas Android'), findsNothing);
      await close(tester);
    });
  });
}