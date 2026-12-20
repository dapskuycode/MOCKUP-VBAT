import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/certificate_verification_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_completed_page.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    SessionManager.isLoggedIn.value = false;
  });

  Widget wrapWithRouter({
    String initialLocation = '/verify-certificate',
    bool isValid = true,
    Size size = const Size(393, 852),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) {
    ThemeManager.themeModeNotifier.value = themeMode;
    final router = GoRouter(
      initialLocation: initialLocation,
      routes: [
        GoRoute(
          path: '/verify-certificate',
          builder: (_, _) => CertificateVerificationPage(
            code: 'AND-2026-00418',
            learnerName: 'Andi Pratama Wijaya',
            courseTitle: 'Teknisi Android Tingkat Dasar',
            certificateNumber: 'VBAT/AND/2026/00418',
            issuedDateShort: '12 Desember 2026',
            predicateLabel: 'Sangat Baik (86)',
            verificationUrl: 'https://vbat.id/verify/AND-2026-00418',
            isValid: isValid,
          ),
        ),
        GoRoute(
          path: '/course-completed',
          builder: (_, _) => const CourseCompletedPage(
            learnerName: 'Andi Pratama Wijaya',
            courseLabel: 'Kelas Android Tingkat Dasar',
            certificateCourseTitle: 'Teknisi Android Tingkat Dasar',
            trackLabel: 'Android',
            predicate: 'Sangat Baik',
            score: 86,
            certificateNumber: 'VBAT/AND/2026/00418',
            verificationUrl: 'https://vbat.id/verify/AND-2026-00418',
          ),
        ),
        GoRoute(
          path: '/certificate',
          builder: (_, _) => const Scaffold(body: Text('certificate_route')),
        ),
        GoRoute(
          path: '/hardware-solution',
          builder: (_, _) => const Scaffold(body: Text('hs_route')),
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

  testWidgets('06c renders Figma address bar, valid banner, A4 preview, and detail rows', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter());
    await tester.pumpAndSettle();

    expect(find.text('vbat.id/verify/AND-2026-00418'), findsOneWidget);
    expect(find.text('Sertifikat ini asli dan valid'), findsOneWidget);
    expect(
      find.text('Tanda tangan digital cocok dengan data penerbit.'),
      findsOneWidget,
    );
    expect(find.text('SERTIFIKAT KOMPETENSI'), findsOneWidget);

    expect(find.text('Nama'), findsOneWidget);
    expect(find.text('Andi Pratama Wijaya'), findsNWidgets(2));
    expect(find.text('Kelas'), findsOneWidget);
    expect(find.text('Teknisi Android Tingkat Dasar'), findsNWidgets(2));
    expect(find.text('Nomor'), findsOneWidget);
    expect(find.text('VBAT/AND/2026/00418'), findsNWidgets(2));
    expect(find.text('Terbit'), findsOneWidget);
    expect(find.text('12 Desember 2026'), findsOneWidget);
    expect(find.text('ID dokumen'), findsOneWidget);
    expect(find.text('Predikat'), findsOneWidget);
    expect(find.text('Sangat Baik (86)'), findsOneWidget);
    expect(find.text('Ditandatangani'), findsOneWidget);
    expect(find.text('Tomi · Instruktur Utama'), findsOneWidget);
    expect(find.text('Direktur LPK Quantum'), findsOneWidget);

    await tester.ensureVisible(find.text('Integritas'));
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Aktif, berlaku selamanya'), findsOneWidget);
    expect(find.text('Integritas'), findsOneWidget);
    expect(
      find.text('Tanda tangan cocok, dokumen tidak diubah'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('06c renders revoked status cleanly when isValid is false', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(wrapWithRouter(isValid: false));
    await tester.pumpAndSettle();

    expect(find.text('Sertifikat tidak valid atau dicabut'), findsOneWidget);
    await tester.ensureVisible(find.text('Dicabut / Tidak aktif'));
    expect(find.text('Dicabut / Tidak aktif'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('06a verification URL opens 06c and supports back navigation', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      wrapWithRouter(initialLocation: '/course-completed'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('https://vbat.id/verify/AND-2026-00418'));
    await tester.pumpAndSettle();

    expect(find.text('Sertifikat ini asli dan valid'), findsOneWidget);
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Selamat, Andi!'), findsOneWidget);
  });

  testWidgets('06c reflows cleanly in dark mode, tablet, and 200% text scale', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      wrapWithRouter(themeMode: ThemeMode.dark, textScale: 2.0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sertifikat ini asli dan valid'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.binding.setSurfaceSize(const Size(820, 1180));
    await tester.pumpWidget(
      wrapWithRouter(size: const Size(820, 1180), themeMode: ThemeMode.light),
    );
    await tester.pumpAndSettle();

    expect(find.text('vbat.id/verify/AND-2026-00418'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
