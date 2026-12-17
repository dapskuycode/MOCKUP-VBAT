import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/offline_downloads_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    OfflineMediaManager.clearMemory();
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
  });

  Widget wrapPage({
    List<OfflineDownloadTask> initialDownloads = const [],
    Size size = const Size(393, 852),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: '/offline-downloads',
      routes: [
        GoRoute(
          path: '/offline-downloads',
          builder: (_, _) =>
              OfflineDownloadsPage(initialDownloads: initialDownloads),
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

  testWidgets('OfflineDownloadsPage renders storage card, Wi-Fi switch, and quality sheet', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapPage());
    await tester.pumpAndSettle();

    expect(find.text('Unduhan'), findsOneWidget);
    expect(find.text('Penyimpanan'), findsOneWidget);
    expect(find.text('Unduh hanya lewat Wi-Fi'), findsOneWidget);
    expect(find.text('Kualitas unduhan 480p (hemat) ›'), findsOneWidget);
    expect(find.text('Belum ada unduhan offline'), findsOneWidget);

    await tester.tap(find.text('Kualitas unduhan 480p (hemat) ›'));
    await tester.pumpAndSettle();
    expect(find.text('Kualitas unduhan video'), findsOneWidget);
    await tester.tap(find.text('720p (HD)'));
    await tester.pumpAndSettle();
    expect(find.text('Kualitas unduhan 720p (HD) ›'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
  });

  testWidgets('OfflineDownloadsPage shows active queue pause/resume and clear all', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      wrapPage(
        initialDownloads: const [
          OfflineDownloadTask(
            id: 'dl-1',
            title: 'Bab 4 · Jalur Face ID iPhone X–13',
            progress: 0.62,
            downloadedMb: 118,
            totalMb: 190,
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sedang diunduh (1)'), findsOneWidget);
    expect(find.text('Bab 4 · Jalur Face ID iPhone X–13'), findsOneWidget);
    expect(find.text('62% · 118 dari 190 MB · Wi-Fi'), findsOneWidget);

    await tester.tap(find.text('Jeda semua'));
    await tester.pumpAndSettle();
    expect(find.text('Dijeda · 118 dari 190 MB'), findsOneWidget);
    expect(find.text('Lanjutkan semua'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Hapus semua unduhan'), findsOneWidget);
    await tester.tap(find.text('Hapus semua unduhan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hapus semua'));
    await tester.pumpAndSettle();
    expect(find.text('Sedang diunduh (1)'), findsNothing);
  });

  testWidgets('OfflineDownloadsPage reflows on tablet, dark mode, and 200 percent text', (
    tester,
  ) async {
    for (final width in [390.0, 820.0]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.binding.setSurfaceSize(Size(width, 844));
        await tester.pumpWidget(
          wrapPage(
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
