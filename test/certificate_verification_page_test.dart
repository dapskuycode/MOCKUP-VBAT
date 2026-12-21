import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/results_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/certificate_verification_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

const token = '0b6f3f0e-6a1c-4a57-9a3e-1f2d3c4b5a69';
const number = 'VBAT-2026-0B6F3F0E';

/// `CertificateController::verify`.
Map<String, dynamic> byNumber({bool valid = true, String? expires}) => {
  'success': true,
  'data': {
    'certificate_number': number,
    'title': 'Kelulusan Kelas Fixture',
    'user_name': 'Siswa Fixture',
    'type': 'course_completion',
    'issued_at': '2026-11-11T20:30:00.000000Z',
    'expires_at': expires,
    'is_valid': valid,
  },
};

/// `LmsCredentialService::data`, public variant.
Map<String, dynamic> byToken({String status = 'valid'}) => {
  'success': true,
  'data': {
    'id': 9,
    'title': 'Kelulusan Kelas Fixture',
    'type': 'course_completion',
    'number': number,
    'issued_at': '2026-11-11T20:30:00+00:00',
    'expires_at': null,
    'status': status,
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
}