import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/results_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/certificate_verification_page.dart';
import 'package:vbat_ponsel/features/onboarding/presentation/pages/splash_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/membership_verification_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

const token = '0b6f3f0e-6a1c-4a57-9a3e-1f2d3c4b5a69';
const number = 'VBAT-2026-0B6F3F0E';

/// `CertificateController::verify`.
Map<String, dynamic> byNumber({
  bool valid = true,
  String? expires,
  String? revoked,
}) => {
  'success': true,
  'data': {
    'certificate_number': number,
    'title': 'Kelulusan Kelas Fixture',
    'user_name': 'Siswa Fixture',
    'type': 'course_completion',
    'issued_at': '2026-11-11T20:30:00.000000Z',
    'expires_at': expires,
    'is_valid': valid,
    'revoked_at': revoked,
  },
};

/// `LmsCredentialService::data`, public variant.
Map<String, dynamic> byToken({String status = 'valid', String? revoked}) => {
  'success': true,
  'data': {
    'id': 9,
    'title': 'Kelulusan Kelas Fixture',
    'type': 'course_completion',
    'number': number,
    'issued_at': '2026-11-11T20:30:00+00:00',
    'expires_at': null,
    'status': status,
    'revoked_at': revoked,
    'is_valid': status == 'valid',
    'learner_name': 'Siswa Fixture',
    'course_title': 'Kelas Fixture',
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter server;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    SessionManager.isLoggedIn.value = false; // anyone may scan a certificate
    server = FixtureAdapter((_) => jsonBody(byToken()));
  });

  Future<void> open(
    WidgetTester tester,
    String code, {
    Size size = const Size(393, 1400),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1.0,
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    ThemeManager.themeModeNotifier.value = themeMode;
    await tester.pumpWidget(
      MediaQuery(
        data: MediaQueryData(
          size: size,
          textScaler: TextScaler.linear(textScale),
        ),
        child: MaterialApp.router(
          theme: ThemeManager.lightTheme,
          darkTheme: ThemeManager.darkTheme,
          themeMode: themeMode,
          routerConfig: GoRouter(
            initialLocation: '/verify',
            routes: [
              GoRoute(
                path: '/verify',
                builder: (_, _) => CertificateVerificationPage(
                  code: code,
                  repository: ResultsRepository(
                    ApiClient(dio: Dio()..httpClientAdapter = server),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  void expectNoIdentity() {
    expect(find.text('Nama'), findsNothing);
    expect(find.text('SERTIFIKAT KOMPETENSI'), findsNothing);
    expect(find.textContaining('Siswa'), findsNothing);
  }

  testWidgets('a QR token shows the name, class, number and date of the server', (
    tester,
  ) async {
    await open(tester, token);
    expect(server.requests.single.path, '/lms/credentials/verify/$token');
    expect(server.requests.single.headers['Accept'], 'application/json');
    expect(find.text('Sertifikat ini asli dan valid'), findsOneWidget);
    expect(find.text('Siswa Fixture'), findsNWidgets(2));
    expect(find.text('Kelas Fixture'), findsNWidgets(2));
    expect(find.text(number), findsNWidgets(2));
    expect(
      find.text('12 Nov 2026, 03.30'),
      findsNWidgets(3),
      reason: 'WIB, whatever the phone uses',
    );
    expect(find.text('Aktif, berlaku selamanya'), findsOneWidget);
    expect(
      find.text(
        '${AppConfigStore.publicWebUrl}/verify/$token'.replaceFirst(
          RegExp('https?://'),
          '',
        ),
      ),
      findsOneWidget,
    );
    expect(find.text('Predikat'), findsNothing, reason: 'not sent');
    expect(find.text('Integritas'), findsNothing, reason: 'not checked');
    expect(tester.takeException(), isNull);
  });

  testWidgets('a printed number uses the number endpoint', (tester) async {
    server.respond = (_) => jsonBody(byNumber());
    await open(tester, ' $number ');
    expect(server.requests.single.path, '/certificates/verify/$number');
    expect(find.text('Sertifikat ini asli dan valid'), findsOneWidget);
    expect(find.text('Siswa Fixture'), findsNWidgets(2));
  });

  testWidgets('a number cannot reach another endpoint', (tester) async {
    server.respond = (_) => jsonBody({'success': false}, 404);
    await open(tester, '../../auth/me?x=1');
    expect(
      server.requests.single.uri.path,
      endsWith('/certificates/verify/..%2F..%2Fauth%2Fme%3Fx%3D1'),
    );
  });

  testWidgets('an unknown or private code is not found, without any name', (
    tester,
  ) async {
    server.respond = (_) => jsonBody({'success': false}, 404);
    await open(tester, 'AND-2026-00418');
    expect(find.text('Sertifikat tidak ditemukan'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
    expectNoIdentity();
  });

  for (final (name, code, body) in [
    ('token', token, byToken(status: 'revoked')),
    ('number', number, byNumber(valid: false)),
  ]) {
    testWidgets('a revoked certificate says so, by $name', (tester) async {
      server.respond = (_) => jsonBody(body);
      await open(tester, code);
      expect(find.text('Sertifikat dicabut'), findsOneWidget);
      expect(find.text('Dicabut'), findsOneWidget);
      expect(find.textContaining('asli dan valid'), findsNothing);
    });
  }

  const revokedAt = '2026-12-01T03:00:00.000000Z';
  for (final (name, code, body) in [
    ('token', token, byToken(status: 'revoked', revoked: revokedAt)),
    ('number', number, byNumber(valid: false, revoked: revokedAt)),
    (
      'number after it expired',
      number,
      byNumber(
        valid: false,
        expires: '2020-01-01T00:00:00Z',
        revoked: revokedAt,
      ),
    ),
  ]) {
    testWidgets('a revocation shows its date and no certificate, by $name', (
      tester,
    ) async {
      server.respond = (_) => jsonBody(body);
      await open(tester, code);
      expect(find.text('Sertifikat dicabut'), findsOneWidget);
      expect(find.text('Dicabut 1 Des 2026, 10.00'), findsOneWidget);
      expect(find.text('SERTIFIKAT KOMPETENSI'), findsNothing);
      expect(find.textContaining('asli dan valid'), findsNothing);
      expect(find.textContaining('berakhir'), findsNothing);
    });
  }

  testWidgets('an expired certificate is not called revoked', (tester) async {
    server.respond = (_) =>
        jsonBody(byNumber(valid: false, expires: '2020-01-01T00:00:00Z'));
    await open(tester, number);
    expect(find.text('Masa berlaku sertifikat berakhir'), findsOneWidget);
    expect(find.text('Berakhir 1 Jan 2020, 07.00'), findsOneWidget);
    expect(find.textContaining('icabut'), findsNothing);
  });

  testWidgets('a failing network or a broken answer offers a retry', (
    tester,
  ) async {
    server.respond = (o) => throw DioException.connectionError(
      requestOptions: o,
      reason: 'offline',
    );
    await open(tester, token);
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Sertifikat tidak ditemukan'), findsNothing);
    expectNoIdentity();

    server.respond = (_) => jsonBody({'success': true, 'data': {}});
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);
    expectNoIdentity();

    server.respond = (_) => jsonBody(byToken());
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Sertifikat ini asli dan valid'), findsOneWidget);
  });

  testWidgets('06c reflows cleanly in dark mode, tablet, and 200% text scale', (
    tester,
  ) async {
    await open(
      tester,
      token,
      size: const Size(393, 852),
      themeMode: ThemeMode.dark,
      textScale: 2,
    );
    expect(find.text('Sertifikat ini asli dan valid'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await open(tester, token, size: const Size(820, 1180));
    expect(find.text('Sertifikat ini asli dan valid'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('membership QR (T43)', () {
    const kta = 'VBAT-202612-ABC123';

    /// `MembershipController::verify`: the name is masked by the server.
    Map<String, dynamic> member({
      bool active = true,
      String status = 'active',
      String? expires,
    }) => {
      'success': true,
      'data': {
        'membership_number': kta,
        'user_name': 'Andi T.',
        'status': status,
        'is_active': active,
        'issued_at': '2026-12-01T03:00:00.000000Z',
        'expires_at': expires,
        'is_permanent': expires == null,
      },
    };

    Future<void> openMember(
      WidgetTester tester,
      String number, {
      Size size = const Size(393, 1400),
      double textScale = 1.0,
    }) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: MaterialApp(
            theme: ThemeManager.lightTheme,
            home: MembershipVerificationPage(
              number: number,
              repository: ResultsRepository(
                ApiClient(dio: Dio()..httpClientAdapter = server),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the masked name of the server and active status', (
      tester,
    ) async {
      server.respond = (_) => jsonBody(member());
      await openMember(tester, kta);
      expect(server.requests.single.path, '/membership/verify/$kta');
      expect(find.text('KTA aktif dan terverifikasi'), findsOneWidget);
      expect(find.text('Andi T.'), findsOneWidget);
      expect(find.text(kta), findsOneWidget);
      expect(find.text('1 Des 2026, 10.00'), findsOneWidget, reason: 'WIB');
      expect(find.text('Berlaku selamanya'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('an inactive card says so and is not called valid', (
      tester,
    ) async {
      server.respond = (_) => jsonBody(
        member(active: false, status: 'active', expires: '2026-01-01T00:00:00Z'),
      );
      await openMember(tester, kta);
      expect(find.text('KTA tidak aktif'), findsOneWidget);
      expect(find.text('Berakhir 1 Jan 2026, 07.00'), findsOneWidget);
      expect(find.textContaining('terverifikasi'), findsNothing);
    });

    testWidgets('an unknown number is not found, without any name', (
      tester,
    ) async {
      server.respond = (_) =>
          jsonBody({'success': false, 'message': 'Membership not found'}, 404);
      await openMember(tester, 'VBAT-000000-NOPE00');
      expect(find.text('KTA tidak ditemukan'), findsOneWidget);
      expect(find.text('Coba lagi'), findsNothing);
      expect(find.text('Nama'), findsNothing);
    });

    testWidgets('a number cannot reach another endpoint', (tester) async {
      server.respond = (_) => jsonBody({'success': false}, 404);
      await openMember(tester, '../../auth/me');
      expect(
        server.requests.single.uri.path,
        endsWith('/membership/verify/..%2F..%2Fauth%2Fme'),
      );
    });

    testWidgets('a network error or a broken answer offers a retry', (
      tester,
    ) async {
      server.respond = (o) => throw DioException.connectionError(
        requestOptions: o,
        reason: 'offline',
      );
      await openMember(tester, kta);
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Andi T.'), findsNothing);

      server.respond = (_) => jsonBody({'success': true, 'data': {}});
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Andi T.'), findsNothing);

      server.respond = (_) => jsonBody(member());
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('KTA aktif dan terverifikasi'), findsOneWidget);
    });

    testWidgets('fits at 200% text and in dark mode', (tester) async {
      server.respond = (_) => jsonBody(member());
      ThemeManager.themeModeNotifier.value = ThemeMode.dark;
      await openMember(tester, kta, size: const Size(320, 900), textScale: 2);
      expect(find.text('KTA aktif dan terverifikasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  // Runs after the page tests: the real router is created once per file.
  group('app links through the real router', () {
    const link = '/membership/verify/VBAT-202612-ABC123';

    testWidgets('a link that starts the app is still open after the splash', (
      tester,
    ) async {
      tester.platformDispatcher.defaultRouteNameTestValue = link;
      addTearDown(tester.platformDispatcher.clearDefaultRouteNameTestValue);
      await tester.pumpWidget(MaterialApp.router(routerConfig: AppRouter.router));
      await tester.pump(const Duration(seconds: 6));
      expect(find.byType(SplashPage), findsNothing);
      expect(find.byType(MembershipVerificationPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a link that arrives during the splash replaces it', (
      tester,
    ) async {
      AppRouter.router.go('/');
      await tester.pumpWidget(MaterialApp.router(routerConfig: AppRouter.router));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(SplashPage), findsOneWidget);
      // How the Android embedding hands over a link while the app runs.
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'flutter/navigation',
        const JSONMethodCodec().encodeMethodCall(
          const MethodCall('pushRouteInformation', {
            'location': 'https://vbat.example/verify/$number',
            'state': null,
          }),
        ),
        (_) {},
      );
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 500));
      }
      // Long past the splash timer: it would have gone to /main.
      expect(find.byType(SplashPage, skipOffstage: false), findsNothing);
      expect(find.byType(CertificateVerificationPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    test('Android claims only the verify paths of the configured host', () {
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      expect(manifest, contains('android:autoVerify="true"'));
      expect(manifest, contains('android:host="\${appLinkHost}"'));
      expect(manifest, contains('android:pathPrefix="/verify/"'));
      expect(manifest, contains('android:pathPrefix="/membership/verify/"'));
      expect(manifest, isNot(contains('android:scheme="http"')));
      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, contains('dartDefines["APP_LINK_HOST"]'));
      // Without a host the filter points at a name that can never resolve.
      expect(gradle, contains('.invalid'));
    });
  });
}