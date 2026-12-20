import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/free_course_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

void main() {
  late FixtureAdapter adapter;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    adapter = FixtureAdapter(
      (_) => jsonBody({
        'success': true,
        'data': [
          for (final (id, category, title) in [
            (1, 'dasar', 'Dasar Multimeter untuk Teknisi Pemula'),
            (2, 'skema', 'Kenali Komponen Board iPhone'),
            (3, 'baterai', 'Diagnosa Kesehatan Baterai & Jalur VBAT'),
          ])
            {'id': id, 'category': category, 'title': title},
        ],
      }),
    );
  });

  Widget wrapWithRouter({
    Size size = const Size(393, 852),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: '/free-course',
      routes: [
        GoRoute(
          path: '/free-course',
          builder: (_, _) => FreeCoursePage(
            api: ApiClient(dio: Dio()..httpClientAdapter = adapter),
          ),
        ),
        GoRoute(
          path: '/quiz',
          builder: (_, _) => const Scaffold(body: Text('quiz_route')),
        ),
        GoRoute(
          path: '/video-player',
          builder: (_, _) => const Scaffold(body: Text('video_route')),
        ),
        GoRoute(
          path: '/main',
          builder: (_, _) => const Scaffold(body: Text('main_route')),
        ),
      ],
    );
    return MediaQuery(
      data: MediaQueryData(
        size: size,
        textScaler: TextScaler.linear(textScale),
      ),
      child: MaterialApp.router(
        theme: ThemeManager.lightTheme,
        darkTheme: ThemeManager.darkTheme,
        themeMode: themeMode,
        routerConfig: router,
      ),
    );
  }

  testWidgets('FreeCoursePage renders sections and supports category & search filters', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();

    expect(adapter.requests.single.path, '/courses/free-class');
    expect(find.text('Free Course'), findsOneWidget);
    expect(find.text('Kategori'), findsOneWidget);
    expect(find.text('Dasar servis'), findsOneWidget);
    expect(find.text('Bisnis konter'), findsOneWidget);
    expect(find.text('Terbaru'), findsOneWidget);
    expect(find.text('Dasar Multimeter untuk Teknisi Pemula'), findsWidgets);
    expect(find.text('Kenali Komponen Board iPhone'), findsOneWidget);

    await tester.tap(find.text('Baterai'));
    await tester.pumpAndSettle();
    expect(
      find.text('Diagnosa Kesehatan Baterai & Jalur VBAT'),
      findsWidgets,
    );

    await tester.enterText(find.byType(TextField), 'Flashing');
    await tester.pumpAndSettle();
    expect(find.text('Reset filter'), findsOneWidget);
    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();
    expect(find.text('Dasar Multimeter untuk Teknisi Pemula'), findsWidgets);
  });

  testWidgets('FreeCoursePage scrolls cleanly and navigates to Kuis kilat', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView).first, const Offset(0, -550));
    await tester.pumpAndSettle();
    expect(find.text('Kuis kilat hari ini'), findsOneWidget);
    expect(find.text('Paling banyak ditonton'), findsOneWidget);

    await tester.tap(find.text('Mulai'));
    await tester.pumpAndSettle();
    expect(find.text('quiz_route'), findsOneWidget);
  });

  testWidgets('FreeCoursePage reflows on tablet, dark mode, and 200 percent text', (
    tester,
  ) async {
    for (final width in [390.0, 820.0]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.binding.setSurfaceSize(Size(width, 844));
        await tester.pumpWidget(
          wrapWithRouter(
            size: Size(width, 844),
            themeMode: mode,
            textScale: 2.0,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
    await tester.binding.setSurfaceSize(null);
  });
}
