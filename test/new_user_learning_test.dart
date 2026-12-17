import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_page.dart';

class _EmptyCourseAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path.contains('/auth/me')) {
      return ResponseBody.fromString(
        '{"success":true,"data":{"id":7,"email":"andi@example.com","name":"Andi","role":"student","membership":"KTA-7","is_active_member":true}}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json; charset=utf-8'],
        },
      );
    }
    if (options.path.contains('/entitlements/access')) {
      return ResponseBody.fromString(
        '{"success":true,"data":{"server_time":"2026-12-17T00:00:00Z","access":{}}}',
        200,
        headers: {
          Headers.contentTypeHeader: ['application/json; charset=utf-8'],
        },
      );
    }
    return ResponseBody.fromString(
      '{"success":true,"data":[],"meta":{"scope":"mine","current_page":1,"last_page":1}}',
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json; charset=utf-8'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late CourseRepositoryImpl repository;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    final adapter = _EmptyCourseAdapter();
    SessionManager.dioFactoryOverride = (options) =>
        Dio(options)..httpClientAdapter = adapter;
    await SessionManager.saveSession(
      token: 'new-user-token',
      name: 'Andi',
      email: 'andi@example.com',
    );
    repository = CourseRepositoryImpl(
      apiClient: ApiClient(
        dio: Dio(BaseOptions(baseUrl: 'https://test.vbat.local/api/v1'))
          ..httpClientAdapter = adapter,
      ),
    );
  });

  Widget wrapWithRouter({
    Size size = const Size(393, 852),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: '/belajar',
      routes: [
        GoRoute(
          path: '/belajar',
          builder: (_, _) => LearningPage(repository: repository),
        ),
        GoRoute(
          path: '/free-course',
          builder: (_, _) => const Scaffold(body: Text('free_course_route')),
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

  testWidgets('02f Belajar new user state renders starter grid and locked HS sheet', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();

    expect(find.text('Halo, Andi'), findsOneWidget);
    expect(
      find.text('Mulai dari Free Course, gratis tanpa langganan'),
      findsOneWidget,
    );
    expect(find.text('Kelas Android'), findsOneWidget);
    expect(find.text('Kelas iPhone'), findsOneWidget);
    expect(find.text('Free Course'), findsWidgets);
    expect(find.text('Hardware Solution'), findsOneWidget);
    expect(
      find.text('Selesaikan Kelas Android atau iPhone dulu'),
      findsOneWidget,
    );
    expect(find.text('Kelas Saya'), findsOneWidget);
    expect(find.text('Jelajahi'), findsOneWidget);
    expect(find.text('Gratis'), findsOneWidget);
    expect(find.text('Unduhan'), findsOneWidget);

    await tester.tap(find.text('Hardware Solution'));
    await tester.pumpAndSettle();
    expect(find.text('Hardware Solution Terkunci'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    await tester.tap(
      find.text('Mulai dari Free Course, gratis tanpa langganan'),
    );
    await tester.pumpAndSettle();
    expect(find.text('free_course_route'), findsOneWidget);
  });

  testWidgets('02f Belajar new user reflows cleanly on tablet, dark mode, 200 percent text', (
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
