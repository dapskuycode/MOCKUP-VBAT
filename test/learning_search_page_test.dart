import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_search_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

/// As `Course::toArray()` sends it.
Map<String, dynamic> course(
  int id,
  String title,
  String type, {
  bool free = false,
}) => {
  'id': id,
  'title': title,
  'description': null,
  'thumbnail_path': null,
  'status': 'published',
  'type': type,
  'is_free_class': free,
};

/// As `LearningMaterial::with('lesson.course')` sends it.
Map<String, dynamic> material(
  int id,
  String title,
  Map<String, dynamic> course, {
  String type = 'youtube_video',
}) => {
  'id': id,
  'lesson_id': 10,
  'material_type': type,
  'title': title,
  'thumbnail_path': null,
  'status': 'published',
  'duration_seconds': 90,
  'lesson': {'id': 10, 'course_id': course['id'], 'course': course},
};

void main() {
  late FixtureAdapter server;
  late FutureOr<ResponseBody> Function(RequestOptions) courses;
  late FutureOr<ResponseBody> Function(RequestOptions) materials;

  ResponseBody rows(List<Object> data) =>
      jsonBody({'success': true, 'data': data, 'meta': {}});

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    SessionManager.isLoggedIn.value = false;
    final android = course(1, 'Kelas Android', 'android');
    final free = course(2, 'Kelas Pemula', 'free_class', free: true);
    courses = (_) => rows([android]);
    materials = (_) => rows([
      material(7, 'Jalur charging', android),
      material(8, 'Charging dasar', free),
      material(9, 'Skema charging', free, type: 'pdf_document'),
    ]);
    server = FixtureAdapter(
      (o) => switch (o.path) {
        '/search/popular' => jsonBody({
          'data': ['multimeter'],
        }),
        '/courses' => courses(o),
        '/learning-materials' => materials(o),
        _ => jsonBody({'message': 'Not found'}, 404),
      },
    );
  });

  Iterable<RequestOptions> sent(String path) =>
      server.requests.where((r) => r.path == path);

  Future<void> open(
    WidgetTester tester, {
    String query = '',
    Size size = const Size(393, 1000),
    ThemeMode mode = ThemeMode.light,
    double textScale = 1,
  }) async {
    ThemeManager.themeModeNotifier.value = mode;
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp.router(
        theme: ThemeManager.lightTheme,
        darkTheme: ThemeManager.darkTheme,
        themeMode: mode,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => LearningSearchPage(
                initialQuery: query,
                apiClient: ApiClient(dio: Dio()..httpClientAdapter = server),
              ),
            ),
            GoRoute(
              path: '/courses/:id',
              builder: (_, s) => Text('di ${s.uri}'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('typing asks both lists once, after a pause', (tester) async {
    await open(tester);
    expect(find.text('multimeter'), findsOneWidget);
    for (final text in ['ch', 'charg', 'charging']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(sent('/courses'), isEmpty);
    await tester.pumpAndSettle();
    expect(sent('/courses').single.queryParameters['search'], 'charging');
    expect(
      sent('/learning-materials').single.queryParameters['search'],
      'charging',
    );
    expect(find.text('Jalur charging'), findsOneWidget);
    expect(find.text('Kelas Android · 2 mnt'), findsOneWidget);
    expect(find.text('E-book'), findsOneWidget);
  });

  testWidgets('a late answer for older text is ignored', (tester) async {
    final slow = Completer<ResponseBody>();
    materials = (o) => o.queryParameters['search'] == 'lama'
        ? slow.future
        : rows([material(8, 'Hasil baru', course(1, 'A', 'android'))]);
    await open(tester);
    await tester.enterText(find.byType(TextField), 'lama');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'baru');
    await tester.pumpAndSettle();
    slow.complete(rows([material(7, 'Hasil lama', course(1, 'A', 'android'))]));
    await tester.pumpAndSettle();
    expect(find.text('Hasil baru'), findsOneWidget);
    expect(find.text('Hasil lama'), findsNothing);
  });

  testWidgets('locked material opens its class, open material itself', (
    tester,
  ) async {
    for (final (title, target) in [
      ('Jalur charging', '/courses/1'),
      ('Charging dasar', '/courses/2?materialId=8'),
      ('Skema charging', '/courses/2?materialId=9'),
      ('Kelas Android', '/courses/1'),
    ]) {
      await open(tester, query: 'charging');
      expect(find.text('Terkunci'), findsNWidgets(2));
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('di $target'), findsOneWidget);
    }
  });

  testWidgets('categories come from the class type and need more than one', (
    tester,
  ) async {
    await open(tester, query: 'charging');
    await tester.tap(find.text('Umum 2'));
    await tester.pumpAndSettle();
    expect(find.text('Charging dasar'), findsOneWidget);
    expect(find.text('Jalur charging'), findsNothing);
    await tester.tap(find.text('Semua 4'));
    await tester.pumpAndSettle();
    expect(find.text('Jalur charging'), findsOneWidget);

    materials = (_) => rows([]);
    await open(tester, query: 'android');
    expect(find.text('Kelas Android'), findsOneWidget);
    expect(find.textContaining('Semua'), findsNothing);
  });

  testWidgets('a failure offers a retry, no match is told apart', (
    tester,
  ) async {
    materials = (_) => jsonBody({}, 500);
    await open(tester, query: 'charging');
    expect(find.text('Materi tidak ditemukan'), findsNothing);
    courses = materials = (_) => rows([]);
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Materi tidak ditemukan'), findsOneWidget);
    await tester.tap(find.text('Reset pencarian'));
    await tester.pumpAndSettle();
    expect(find.text('Pencarian populer'), findsOneWidget);
  });

  testWidgets('fits dark mode, a tablet and large text', (tester) async {
    for (final size in const [Size(393, 852), Size(820, 1180)]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await open(
          tester,
          query: 'charging',
          size: size,
          mode: mode,
          textScale: 2,
        );
        expect(tester.takeException(), isNull);
      }
    }
  });
}
