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
    Size size = const Size(393, 852),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) {
    final router = GoRouter(
      initialLocation: '/offline-downloads',
      routes: [
        GoRoute(
          path: '/offline-downloads',
          builder: (_, _) => const OfflineDownloadsPage(),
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

  testWidgets('OfflineDownloadsPage shows storage without controls that do nothing', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapPage());
    await tester.pumpAndSettle();

    expect(find.text('Unduhan'), findsOneWidget);
    expect(find.text('Penyimpanan'), findsOneWidget);
    expect(find.text('Belum ada unduhan offline'), findsOneWidget);
    // Nothing reads a Wi-Fi-only choice or a video quality, and videos are online only.
    expect(find.byType(Switch), findsNothing);
    expect(find.textContaining('Wi-Fi'), findsNothing);
    expect(find.textContaining('Kualitas unduhan'), findsNothing);
    expect(find.textContaining('Video'), findsNothing);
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
