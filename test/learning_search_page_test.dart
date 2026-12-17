import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_search_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    SessionManager.isLoggedIn.value = false;
  });

  Widget wrapWithRouter({
    String initialQuery = 'skema power',
    Size size = const Size(393, 852),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) {
    ThemeManager.themeModeNotifier.value = themeMode;
    final router = GoRouter(
      initialLocation: '/learning-search',
      routes: [
        GoRoute(
          path: '/learning-search',
          builder: (_, _) => LearningSearchPage(initialQuery: initialQuery),
        ),
        GoRoute(
          path: '/video-player',
          builder: (_, _) => const Scaffold(body: Text('video_route')),
        ),
        GoRoute(
          path: '/hardware-solution',
          builder: (_, _) => const Scaffold(body: Text('hs_route')),
        ),
        GoRoute(
          path: '/ebooks',
          builder: (_, _) => const Scaffold(body: Text('ebooks_route')),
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

  testWidgets('02j renders Figma skema power grouped results and chip counts', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();

    expect(find.text('Cari materi'), findsOneWidget);
    expect(find.text('Semua 5'), findsOneWidget);
    expect(find.text('Android 2'), findsOneWidget);
    expect(find.text('iPhone 1'), findsOneWidget);
    expect(find.text('Free 1'), findsOneWidget);
    expect(find.text('HS 1'), findsOneWidget);

    expect(find.text('Materi'), findsOneWidget);
    expect(find.text('Hardware Solution'), findsOneWidget);
    expect(find.text('E-book'), findsOneWidget);

    expect(find.text('3.2 Membaca skema jalur power'), findsOneWidget);
    expect(find.text('Skema power iPhone X–13'), findsOneWidget);
    expect(find.text('Dasar membaca skema'), findsOneWidget);
    expect(find.text('Power IC · Samsung A52'), findsOneWidget);
    expect(find.text('Terkunci'), findsOneWidget);
    expect(find.text('Skema Android Lengkap'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('02j filter chips narrow results and support reset', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();

    await tester.tap(find.text('iPhone 1'));
    await tester.pumpAndSettle();

    expect(find.text('Skema power iPhone X–13'), findsOneWidget);
    expect(find.text('3.2 Membaca skema jalur power'), findsNothing);
    expect(find.text('Power IC · Samsung A52'), findsNothing);
    expect(find.text('Skema Android Lengkap'), findsNothing);

    await tester.ensureVisible(find.text('HS 1'));
    await tester.tap(find.text('HS 1'));
    await tester.pumpAndSettle();

    expect(find.text('Power IC · Samsung A52'), findsOneWidget);
    expect(find.text('Skema power iPhone X–13'), findsNothing);

    await tester.ensureVisible(find.text('Semua 5'));
    await tester.tap(find.text('Semua 5'));
    await tester.pumpAndSettle();

    expect(find.text('3.2 Membaca skema jalur power'), findsOneWidget);
    expect(find.text('Skema Android Lengkap'), findsOneWidget);
  });

  testWidgets('02j tapping locked HS card opens 02i HardwareLockedSheet', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Power IC · Samsung A52'));
    await tester.tap(find.text('Power IC · Samsung A52'));
    await tester.pumpAndSettle();

    expect(
      find.text('Prasyarat: Baca 3 materi pertama'),
      findsOneWidget,
    );
    expect(find.text('1/3 selesai'), findsOneWidget);
    expect(find.text('Lanjutkan kelas terkait'), findsOneWidget);

    await tester.tap(find.text('Lanjutkan kelas terkait'));
    await tester.pumpAndSettle();

    expect(find.text('video_route'), findsOneWidget);
  });

  testWidgets('02j handles query clear, empty state, and e-book route', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter(initialQuery: ''));
    await tester.pumpAndSettle();

    expect(find.text('Pencarian populer'), findsOneWidget);
    expect(find.text('Semua 10'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'skema xyz tidak ada');
    await tester.pumpAndSettle();

    expect(find.text('Materi tidak ditemukan'), findsOneWidget);

    await tester.tap(find.text('Reset pencarian'));
    await tester.pumpAndSettle();

    expect(find.text('Pencarian populer'), findsOneWidget);
    expect(find.text('Semua 10'), findsOneWidget);

    await tester.tap(find.text('skema power'));
    await tester.pumpAndSettle();

    expect(find.text('Semua 5'), findsOneWidget);

    await tester.ensureVisible(find.text('Skema Android Lengkap'));
    await tester.tap(find.text('Skema Android Lengkap'));
    await tester.pumpAndSettle();

    expect(find.text('ebooks_route'), findsOneWidget);
  });

  testWidgets('02j renders cleanly in dark mode, tablet, and 200% text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      wrapWithRouter(themeMode: ThemeMode.dark, textScale: 2.0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Cari materi'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(820, 1180));
    await tester.pumpWidget(
      wrapWithRouter(size: const Size(820, 1180), themeMode: ThemeMode.light),
    );
    await tester.pumpAndSettle();

    expect(find.text('3.2 Membaca skema jalur power'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
