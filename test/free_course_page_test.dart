import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/free_course_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

/// As `CourseApiController::freeClass` sends it.
Map<String, dynamic> freeClass(
  int id,
  String title, {
  String category = 'Umum',
  int? firstMaterialId = 41,
}) => {
  'id': id,
  'title': title,
  'type': 'free_class',
  'is_free_class': true,
  'category': category,
  'thumbnail_url': null,
  'materials_count': 3,
  'duration_seconds': 200,
  'first_material_id': firstMaterialId,
};

void main() {
  late FixtureAdapter server;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    server = FixtureAdapter(
      (_) => jsonBody({
        'success': true,
        'data': [
          freeClass(1, 'Dasar Multimeter'),
          freeClass(2, 'Kenali Board', category: 'iPhone'),
          freeClass(3, 'Belum Berisi', firstMaterialId: null),
        ],
      }),
    );
  });

  Future<void> open(
    WidgetTester tester, {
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
              builder: (_, _) => FreeCoursePage(
                api: ApiClient(dio: Dio()..httpClientAdapter = server),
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

  testWidgets('shows server fields only and filters by server category', (
    tester,
  ) async {
    await open(tester);
    expect(server.requests.single.path, '/courses/free-class');
    expect(find.text('Umum · 3 materi'), findsOneWidget);
    expect(find.text('4 mnt'), findsNWidgets(2));
    expect(find.text('2 kelas'), findsOneWidget);
    for (final invented in ['Bisnis konter', 'Kuis kilat', 'Tips', 'ditonton']) {
      expect(find.textContaining(invented), findsNothing);
    }

    await tester.tap(find.text('iPhone'));
    await tester.pumpAndSettle();
    expect(find.text('Kenali Board'), findsOneWidget);
    expect(find.text('Dasar Multimeter'), findsNothing);

    await tester.enterText(find.byType(TextField), 'flashing');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();
    expect(find.text('Dasar Multimeter'), findsOneWidget);
  });

  testWidgets('one category shows no filter', (tester) async {
    server.respond = (_) => jsonBody({
      'data': [freeClass(1, 'Dasar Multimeter')],
    });
    await open(tester);
    expect(find.text('Dasar Multimeter'), findsOneWidget);
    expect(find.text('Kategori'), findsNothing);
  });

  testWidgets('a class opens its first material, or its page without one', (
    tester,
  ) async {
    for (final (title, target) in [
      ('Dasar Multimeter', '/courses/1?materialId=41'),
      ('Belum Berisi', '/courses/3'),
    ]) {
      await open(tester);
      await tester.tap(find.text('Lihat semua ›'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('di $target'), findsOneWidget);
    }
  });

  testWidgets('a failure and an empty list differ', (tester) async {
    server.respond = (_) => jsonBody({}, 500);
    await open(tester);
    server.respond = (_) => jsonBody({'data': []});
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada kelas gratis'), findsOneWidget);
  });

  testWidgets('fits dark mode, a tablet and large text', (tester) async {
    for (final width in [390.0, 820.0]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await open(tester, size: Size(width, 844), mode: mode, textScale: 2);
        expect(tester.takeException(), isNull);
      }
    }
  });
}
