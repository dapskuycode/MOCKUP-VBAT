import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_completed_page.dart';

import 'results_test.dart' show credential;

const link = 'https://contoh.test/verify/0b6f3f0e-6a1c-4a57-9a3e-1f2d3c4b5a69';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    SessionManager.isLoggedIn.value = false;
  });

  Widget wrapWithRouter({
    int? courseId,
    bool isPublic = true,
    bool hardwareUnlocked = true,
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
            certificate: {
              ...credential(),
              'learner_name': 'Siswa Fixture',
              'course_title': 'Kelas Fixture',
              'is_public': isPublic,
              'verification_url': link,
            },
            courseId: courseId,
            hardwareUnlocked: hardwareUnlocked,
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
          path: '/verify/:code',
          builder: (_, state) =>
              Scaffold(body: Text('verify_${state.pathParameters['code']}')),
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

    expect(find.text('Selamat, Siswa!'), findsOneWidget);
    expect(
      find.text('Kamu lulus Kelas Fixture.'),
      findsOneWidget,
    );
    expect(find.text('SERTIFIKAT KOMPETENSI'), findsOneWidget);
    final Text certHeading = tester.widget<Text>(
      find.text('SERTIFIKAT KOMPETENSI'),
    );
    expect(certHeading.style?.fontFamily, 'Cinzel');
    final Text recipientText = tester.widget<Text>(
      find.text('Siswa Fixture'),
    );
    expect(recipientText.style?.fontFamily, 'PlayfairDisplay');
    expect(find.text('Nomor  VBAT-FIXTURE'), findsOneWidget);
    expect(find.text('Siswa Fixture'), findsOneWidget);
    expect(find.text('Kelas Fixture'), findsOneWidget);
    expect(find.text('Tomi'), findsOneWidget);
    expect(find.text('Nama Direktur'), findsNothing);
    expect(find.text('11 Nov 2026, 17.00'), findsNWidgets(2));
    expect(find.text('VERIFIKASI KEASLIAN'), findsOneWidget);
    expect(find.text(link), findsOneWidget);

    expect(
      find.text('Hardware Solution Kelas Fixture sekarang terbuka'),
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

    await tester.tap(find.text('Hardware Solution Kelas Fixture sekarang terbuka'));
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
    expect(attemptedUri?.queryParameters['text'], contains(link));
    expect(
      find.text('Teks kelulusan disalin untuk dibagikan.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Lihat sertifikat'));
    await tester.pumpAndSettle();

    expect(find.text('certificate_route'), findsOneWidget);
  });

  testWidgets('a public certificate opens its verification page', (
    tester,
  ) async {
    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(link));
    await tester.tap(find.text(link));
    await tester.pumpAndSettle();
    expect(find.text('verify_VBAT-FIXTURE'), findsOneWidget);
  });

  testWidgets('a private certificate shares no link that nobody can open', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    Uri? shared;
    await tester.pumpWidget(
      wrapWithRouter(
        isPublic: false,
        hardwareUnlocked: false,
        onLaunchShareUrl: (uri) async {
          shared = uri;
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(link), findsNothing);
    expect(find.textContaining('Hardware Solution'), findsNothing);
    await tester.tap(find.text('Bagikan ke WhatsApp'));
    await tester.pumpAndSettle();
    expect(shared!.queryParameters['text'], isNot(contains('http')));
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

    expect(find.text('Selamat, Siswa!'), findsOneWidget);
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
