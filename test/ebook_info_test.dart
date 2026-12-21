import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_list_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_page.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/create_thread_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_detail_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_search_page.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/home_page.dart';
import 'package:vbat_ponsel/features/home/presentation/widgets/latest_info_popup_dialog.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;
import 'student_courses_test.dart' show courseJson, pageJson;

/// As `InfoContentController::serialize` sends it.
Map<String, dynamic> infoJson(
  int id, {
  String category = 'Magang',
  String? title,
  String? url,
  String? whatsapp,
  String? cta,
}) => {
  'id': id,
  'slug': 'info-$id',
  'title': title ?? 'Info $id',
  'category': category,
  'body': 'Isi info $id',
  'is_premium': false,
  'whatsapp_number': whatsapp,
  'cta_label': cta,
  'external_url': url,
  'image_url': null,
  'is_featured_popup': true,
  'published_at': '2026-12-20T08:00:00.000000Z',
};

Map<String, dynamic> syllabus(int courseId, List<Map<String, dynamic>> items) =>
    {
      'success': true,
      'data': {
        'course': courseJson(id: courseId),
        'modules': [
          {
            'id': courseId * 10,
            'title': 'Modul',
            'description': null,
            'activities': [
              for (final item in items)
                {
                  'kind': 'material',
                  'course_id': courseId,
                  'module_id': courseId * 10,
                  'reason': 'accessible',
                  'can_open': true,
                  ...item,
                },
            ],
          },
        ],
        'next_unit': null,
      },
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  late FixtureAdapter server;
  FutureOr<ResponseBody> Function(RequestOptions) answer = (_) => jsonBody({});
  final launched = <String>[];
  Object? extra;

  ApiClient api() => ApiClient(dio: Dio()..httpClientAdapter = server);
  InfoRepository info() => InfoRepository(api: api());

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    server = FixtureAdapter((o) => answer(o));
    launched.clear();
    extra = null;
    SessionManager.currentToken = 'token';
    SessionManager.isLoggedIn.value = true;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'launch') {
            launched.add((call.arguments as Map)['url'] as String);
          }
          return true;
        });
  });
  tearDown(() {
    SessionManager.currentToken = null;
    SessionManager.isLoggedIn.value = false;
    AppConfigStore.communityWhatsapp = '62811268717';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    double width = 393,
  }) async {
    tester.view.physicalSize = Size(width, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget record(BuildContext _, GoRouterState state) {
      extra = state.extra;
      return Scaffold(body: Text('di ${state.uri}'));
    }

    await tester.pumpWidget(
      MaterialApp.router(
        key: UniqueKey(),
        routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => page),
            for (final path in [
              '/ebooks',
              '/info/:slug',
              '/forum-search',
              '/pricelist',
            ])
              GoRoute(path: path, builder: record),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('e-books', () {
    Widget page() =>
        EbookListPage(repository: CourseRepositoryImpl(apiClient: api()));

    testWidgets('lists the PDF modules of every owned class', (tester) async {
      answer = (o) => switch (o.path) {
        '/lms/courses' => jsonBody(
          o.queryParameters['page'] == 1
              ? pageJson([
                  courseJson(id: 1),
                  courseJson(id: 3, state: 'expired'),
                ], lastPage: 2)
              : pageJson([courseJson(id: 2)], page: 2, lastPage: 2),
        ),
        '/lms/courses/1' => jsonBody(
          syllabus(1, [
            {'id': 7, 'title': 'Skema A', 'material_type': 'pdf_document'},
            {'id': 8, 'title': 'Video A', 'material_type': 'youtube_video'},
          ]),
        ),
        '/lms/courses/2' => jsonBody(
          syllabus(2, [
            {
              'id': 9,
              'title': 'Skema B',
              'material_type': 'pdf_document',
              'can_open': false,
              'reason': 'prerequisite_incomplete',
            },
          ]),
        ),
        _ => jsonBody({}, 500),
      };
      await show(tester, page());
      expect(find.text('Skema A'), findsOneWidget);
      expect(find.text('Skema B'), findsOneWidget);
      expect(find.text('Video A'), findsNothing);
      expect(
        server.requests.map((r) => r.path),
        isNot(contains('/lms/courses/3')),
      );
      expect(server.requests.first.queryParameters['scope'], 'mine');

      await tester.tap(find.text('Skema B'));
      await tester.pumpAndSettle();
      expect(find.byType(EbookListPage), findsOneWidget);
      await tester.tap(find.text('Skema A'));
      await tester.pumpAndSettle();
      expect(find.text('di /ebooks?id=7'), findsOneWidget);
      expect(extra, {'title': 'Skema A', 'isFreeClass': false});
    });

    testWidgets('nothing owned and a failing server differ', (tester) async {
      answer = (_) => jsonBody(pageJson([]));
      await show(tester, page());
      expect(find.text('Belum ada e-book'), findsOneWidget);

      answer = (_) => jsonBody({}, 500);
      await show(tester, page());
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Belum ada e-book'), findsNothing);
    });

    testWidgets('the route opens the list, the reader, or the login', (
      tester,
    ) async {
      Future<void> open(String location) async {
        AppRouter.router.go(location);
        await tester.pumpWidget(
          MaterialApp.router(routerConfig: AppRouter.router),
        );
        await tester.pump(const Duration(milliseconds: 300));
      }

      await open('/ebooks');
      expect(find.byType(EbookListPage), findsOneWidget);
      await open('/ebooks?id=7');
      expect(tester.widget<EbookPage>(find.byType(EbookPage)).materialId, 7);
      SessionManager.isLoggedIn.value = false;
      await open('/ebooks');
      expect(find.byType(LoginPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('info center', () {
    List<String> chips(WidgetTester tester) => tester
        .widgetList<SirkuitChip>(find.byType(SirkuitChip))
        .map((c) => c.label)
        .toList();

    testWidgets('chips are the categories in the answer, in the agreed order', (
      tester,
    ) async {
      answer = (_) => jsonBody({
        'success': true,
        'data': [
          infoJson(1, category: 'Alumni'),
          infoJson(2, category: 'Upgrade Kelas Offline'),
          infoJson(3, category: 'Pelatihan'), // an older server
          infoJson(4, category: 'Pengumuman'),
          infoJson(5, category: 'Alumni'),
        ],
      });
      // Wide enough to build the whole scrolling row.
      await show(tester, ForumPage(repository: info()), width: 800);
      expect(chips(tester), [
        'Semua',
        'Pengumuman',
        'Upgrade Kelas Offline',
        'Alumni',
        'Pelatihan',
      ]);
      await tester.tap(find.widgetWithText(SirkuitChip, 'Pengumuman'));
      await tester.pumpAndSettle();
      expect(find.text('Info 4'), findsOneWidget);
      expect(find.text('Info 1'), findsNothing);

      await tester.tap(find.byTooltip('Cari informasi'));
      await tester.pumpAndSettle();
      expect(find.text('di /forum-search'), findsOneWidget);
    });

    testWidgets('no posts and a failing server differ', (tester) async {
      answer = (_) => jsonBody({'success': true, 'data': []});
      await show(tester, ForumPage(repository: info()));
      expect(find.text('Belum ada informasi'), findsOneWidget);
      expect(chips(tester), ['Semua']);
      answer = (_) => jsonBody({}, 500);
      await show(tester, ForumPage(repository: info()));
      expect(find.text('Coba lagi'), findsOneWidget);
    });

    testWidgets('a slug loads its info; unknown and failing differ', (
      tester,
    ) async {
      answer = (o) => o.path == '/info/info-1'
          ? jsonBody({'success': true, 'data': infoJson(1)})
          : jsonBody({'success': false, 'message': 'Not found'}, 404);
      await show(tester, ForumDetailPage(slug: 'info-1', repository: info()));
      expect(find.text('Isi info 1'), findsOneWidget);

      await show(tester, ForumDetailPage(slug: 'hilang', repository: info()));
      expect(find.text('Informasi tidak ditemukan'), findsOneWidget);
      expect(find.text('Bagikan'), findsNothing);

      answer = (_) => jsonBody({}, 500);
      await show(tester, ForumDetailPage(slug: 'info-1', repository: info()));
      expect(find.text('Coba lagi'), findsOneWidget);

      await show(tester, const ForumDetailPage());
      expect(find.text('Informasi tidak ditemukan'), findsOneWidget);
      expect(find.textContaining('Roadshow'), findsNothing);
    });

    testWidgets('the button uses the link, its own number, then the community', (
      tester,
    ) async {
      AppConfigStore.communityWhatsapp = '6281200000000';
      Future<void> tapButton(Map<String, dynamic> json, String label) async {
        answer = (_) => jsonBody({'success': true, 'data': json});
        await show(tester, ForumDetailPage(slug: 'x', repository: info()));
        await tester.tap(find.widgetWithText(SirkuitButton, label));
        await tester.pumpAndSettle();
      }

      await tapButton(
        infoJson(1, url: 'https://contoh.test/daftar', cta: 'Daftar'),
        'Daftar',
      );
      await tapButton(
        infoJson(2, whatsapp: '+62 813-1111'),
        'Gabung via WhatsApp',
      );
      await tapButton(infoJson(3), 'Gabung via WhatsApp');
      expect(launched[0], 'https://contoh.test/daftar');
      expect(launched[1], startsWith('https://wa.me/628131111?text='));
      expect(launched[2], startsWith('https://wa.me/6281200000000?text='));

      await show(tester, CreateThreadPage(repository: info()));
      expect(find.text('6281200000000', skipOffstage: false), findsOneWidget);
      expect(chips(tester), InfoRepository.categories);
    });

    testWidgets('search asks the server once per pause and drops late answers', (
      tester,
    ) async {
      final late = Completer<ResponseBody>();
      answer = (o) => switch (o.queryParameters['q']) {
        'mag' => late.future,
        'magang' => jsonBody({
          'success': true,
          'data': [infoJson(2, title: 'Magang baru')],
        }),
        _ => jsonBody({'success': true, 'data': []}),
      };
      await show(tester, ForumSearchPage(repository: info()));
      await tester.enterText(find.byType(TextField), 'ma');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField), 'mag');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.enterText(find.byType(TextField), 'magang');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      late.complete(
        jsonBody({
          'success': true,
          'data': [infoJson(1, title: 'Hasil lama')],
        }),
      );
      await tester.pumpAndSettle();
      expect(server.requests.map((r) => r.queryParameters['q']), [
        'mag',
        'magang',
      ]);
      expect(find.text('Hasil lama'), findsNothing);
      await tester.tap(find.text('Magang baru'));
      await tester.pumpAndSettle();
      expect(find.text('di /info/info-2'), findsOneWidget);
    });
  });

  group('featured popup', () {
    var featured = <Map<String, dynamic>>[];
    setUp(() {
      answer = (o) => jsonBody({
        'success': true,
        'data': o.queryParameters['featured'] == 1 ? featured : [],
      });
    });

    Future<void> ask(WidgetTester tester) async {
      unawaited(
        LatestInfoPopupDialog.showFeatured(
          tester.element(find.text('Beranda uji')),
          repository: info(),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows each featured info once', (tester) async {
      await show(tester, const Scaffold(body: Text('Beranda uji')));
      featured = [];
      await ask(tester);
      expect(find.byType(LatestInfoPopupDialog), findsNothing);

      featured = [infoJson(5)];
      await ask(tester);
      expect(find.text('Info 5'), findsOneWidget);
      await tester.tap(find.text('Nanti saja'));
      await tester.pumpAndSettle();

      await ask(tester);
      expect(find.byType(LatestInfoPopupDialog), findsNothing);

      featured = [infoJson(6), infoJson(5)];
      await ask(tester);
      expect(find.text('Info 6'), findsOneWidget);
      await tester.tap(find.text('Lihat sekarang'));
      await tester.pumpAndSettle();
      expect(find.text('di /info/info-6'), findsOneWidget);
    });

    testWidgets('Beranda asks for it', (tester) async {
      featured = [infoJson(5)];
      tester.view.physicalSize = const Size(393, 852);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => HomePage(info: info())),
            ],
          ),
        ),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byType(LatestInfoPopupDialog), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });
  });
}
