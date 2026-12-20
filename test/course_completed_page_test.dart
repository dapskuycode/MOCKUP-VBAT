import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_completed_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    SessionManager.isLoggedIn.value = false;
  });

  Widget wrapWithRouter({
    int? courseId,
    Future<bool> Function(Uri uri)? onLaunchShareUrl,
    Size size = const Size(393, 852),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) {
    ThemeManager.themeModeNotifier.value = themeMode;
    final router = GoRouter(
      initialLocation: '/course-completed',
      routes: [
        GoRoute(
          path: '/course-completed',
          builder: (_, _) => CourseCompletedPage(
            learnerName: 'Andi Pratama Wijaya',
            courseLabel: 'Kelas Android Tingkat Dasar',
            certificateCourseTitle: 'Teknisi Android Tingkat Dasar',
            trackLabel: 'Android',
            predicate: 'Sangat Baik',
            score: 86,
            certificateNumber: 'VBAT/AND/2026/00418',
            verificationUrl: 'https://vbat.id/verify/AND-2026-00418',
            courseId: courseId,
            onLaunchShareUrl: onLaunchShareUrl,
          ),
        ),
        GoRoute(
          path: '/hardware-solution',
          builder: (_, state) => Scaffold(
            body: Text(
              'hs_route_${state.uri.queryParameters['courseId'] ?? 'all'}',
            ),
          ),
        ),
        GoRoute(
          path: '/certificate',
          builder: (_, _) => const Scaffold(body: Text('certificate_route')),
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

  testWidgets('06a renders Figma completion greeting, A4 certificate, and CTAs', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();

    expect(find.text('Selamat, Andi!'), findsOneWidget);
    expect(
      find.text(
        'Kamu lulus Kelas Android Tingkat Dasar dengan predikat Sangat Baik (nilai 86).',
      ),
      findsOneWidget,
    );
    expect(find.text('SERTIFIKAT KOMPETENSI'), findsOneWidget);
    final Text certHeading = tester.widget<Text>(
      find.text('SERTIFIKAT KOMPETENSI'),
    );
    expect(certHeading.style?.fontFamily, 'Cinzel');
    final Text recipientText = tester.widget<Text>(
      find.text('Andi Pratama Wijaya'),
    );
    expect(recipientText.style?.fontFamily, 'PlayfairDisplay');
    expect(find.text('Nomor  VBAT/AND/2026/00418'), findsOneWidget);
    expect(find.text('Andi Pratama Wijaya'), findsOneWidget);
    expect(find.text('Teknisi Android Tingkat Dasar'), findsOneWidget);
    expect(find.text('Tomi'), findsOneWidget);
    expect(find.text('Nama Direktur'), findsOneWidget);
    expect(find.text('VERIFIKASI KEASLIAN'), findsOneWidget);
    expect(find.text('https://vbat.id/verify/AND-2026-00418'), findsOneWidget);

    expect(
      find.text('Hardware Solution Android sekarang terbuka'),
      findsOneWidget,
    );
    expect(find.text('Buka ›'), findsOneWidget);
    expect(find.text('Lihat sertifikat'), findsOneWidget);
    expect(find.text('Bagikan ke WhatsApp'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('06a banner navigates to /hardware-solution with courseId', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter(courseId: 12));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hardware Solution Android sekarang terbuka'));
    await tester.pumpAndSettle();

    expect(find.text('hs_route_12'), findsOneWidget);
  });

  testWidgets('06a primary CTA navigates to /certificate and share handles fallback', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    Uri? attemptedUri;
    await tester.pumpWidget(
      wrapWithRouter(
        onLaunchShareUrl: (uri) async {
          attemptedUri = uri;
          return false;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bagikan ke WhatsApp'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(attemptedUri?.host, 'wa.me');
    expect(
      find.text('Teks kelulusan & tautan sertifikat disalin untuk dibagikan.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Lihat sertifikat'));
    await tester.pumpAndSettle();

    expect(find.text('certificate_route'), findsOneWidget);
  });

  testWidgets('06a reflows cleanly in dark mode, tablet, and 200% text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      wrapWithRouter(themeMode: ThemeMode.dark, textScale: 2.0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Selamat, Andi!'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(820, 1180));
    await tester.pumpWidget(
      wrapWithRouter(size: const Size(820, 1180), themeMode: ThemeMode.light),
    );
    await tester.pumpAndSettle();

    expect(find.text('SERTIFIKAT KOMPETENSI'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
