import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart'
    show GoogleSignInExceptionCode;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/google_auth.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/register_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/edit_profile_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter config;
  late FixtureAdapter server;
  late FutureOr<ResponseBody> Function(RequestOptions) callback;
  bool hasPassword = true;

  /// What the account picker does when it opens; null means the user closed it.
  late Future<GoogleCredential?> Function() picker;
  var googleSignOuts = 0;
  var pickerOpened = 0;

  Future<void> serverSends(Map<String, dynamic> data) async {
    config.respond = (_) => jsonBody({'success': true, 'data': data});
    await AppConfigStore.ensureLoaded(force: true);
  }

  Map<String, dynamic> account() => {
    'success': true,
    'data': {
      'token': 'google-token',
      'user': {'id': 7, 'name': 'User 7', 'email': 'user7@example.test'},
    },
  };

  Map<String, dynamic> refusal(String code, String message) => {
    'success': false,
    'error': {'code': code},
    'message': message,
  };

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    hasPassword = true;
    callback = (_) => jsonBody(account());
    server = FixtureAdapter(
      (r) => switch (r.path) {
        '/auth/oauth/callback' => callback(r),
        '/auth/me' => jsonBody({
          ...profile(7),
          'data': {...profile(7)['data'] as Map, 'has_password': hasPassword},
        }),
        _ => jsonBody({'success': true}),
      },
    );
    SessionManager.dioFactoryOverride = (o) =>
        Dio(o)..httpClientAdapter = server;
    config = FixtureAdapter((_) => jsonBody({'success': true, 'data': {}}));
    AppConfigStore.dioOverride = Dio()..httpClientAdapter = config;
    AppConfig.googleServerClientId = 'web-client.apps.googleusercontent.com';
    pickerOpened = googleSignOuts = 0;
    picker = () async =>
        (idToken: 'id-token-from-google', email: 'user7@gmail.com');
    GoogleAuth.signInOverride = () {
      pickerOpened++;
      return picker();
    };
    GoogleAuth.signOutOverride = () async => googleSignOuts++;
  });

  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    AppConfigStore.dioOverride = null;
    AppConfig.googleServerClientId = '';
    GoogleAuth.signInOverride = null;
    GoogleAuth.signOutOverride = null;
  });

  group('sign-in methods follow auth_providers', () {
    Future<void> expectNoSocial(WidgetTester tester) async {
      for (final page in [const LoginPage(), const RegisterPage()]) {
        await tester.pumpWidget(MaterialApp(home: page));
        await tester.pump();
        expect(find.text('atau'), findsNothing);
        expect(find.textContaining('Google'), findsNothing);
        expect(find.byTooltip('Lanjutkan dengan Google'), findsNothing);
      }
    }

    testWidgets('a missing field shows no social button and no divider', (
      tester,
    ) async {
      await tester.runAsync(() => serverSends({}));
      await expectNoSocial(tester);
    });

    testWidgets('an empty list shows no social button and no divider', (
      tester,
    ) async {
      await tester.runAsync(() => serverSends({'auth_providers': []}));
      await expectNoSocial(tester);
    });

    testWidgets('google without a client id in the build shows nothing', (
      tester,
    ) async {
      AppConfig.googleServerClientId = '';
      await tester.runAsync(
        () => serverSends({
          'auth_providers': ['google'],
        }),
      );
      await expectNoSocial(tester);
    });

    testWidgets('google shows only the Google button', (tester) async {
      await tester.runAsync(
        () => serverSends({
          'auth_providers': ['google', 'facebook'],
        }),
      );
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await tester.pump();
      expect(find.text('atau'), findsOneWidget);
      expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
      for (final other in ['Apple', 'Facebook', 'WhatsApp']) {
        expect(find.textContaining(other), findsNothing);
      }

      await tester.pumpWidget(const MaterialApp(home: RegisterPage()));
      await tester.pump();
      expect(find.text('atau'), findsOneWidget);
      expect(find.byTooltip('Lanjutkan dengan Google'), findsOneWidget);
      for (final other in ['Apple', 'Facebook', 'WhatsApp']) {
        expect(find.byTooltip('Lanjutkan dengan $other'), findsNothing);
        expect(find.textContaining(other), findsNothing);
      }
    });

    testWidgets('the button disappears when the server switches it off', (
      tester,
    ) async {
      await tester.runAsync(
        () => serverSends({
          'auth_providers': ['google'],
        }),
      );
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await tester.pump();
      expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
      await tester.runAsync(() => serverSends({'auth_providers': []}));
      await tester.pump();
      expect(find.text('Lanjutkan dengan Google'), findsNothing);
      expect(find.text('atau'), findsNothing);
    });
  });

  group('loginWithGoogle', () {
    List<RequestOptions> callbacks() =>
        server.requests.where((r) => r.path == '/auth/oauth/callback').toList();

    test('sends only the ID token and starts the same verified session', () async {
      final result = await SessionManager.loginWithGoogle();
      expect(result['success'], isTrue);
      final sent = callbacks().single;
      expect(sent.method, 'POST');
      expect(sent.data, {
        'provider': 'google',
        'id_token': 'id-token-from-google',
      });
      // Identity comes from /auth/me with the new token, as for a password login.
      expect(
        server.requests.last.headers['Authorization'],
        'Bearer google-token',
      );
      expect(SessionManager.isLoggedIn.value, isTrue);
      expect(SessionManager.userId, 7);
      expect(
        await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
        'google-token',
      );
    });

    test('a closed account picker is silent and sends nothing', () async {
      picker = () async => null;
      final result = await SessionManager.loginWithGoogle();
      expect(result['success'], isFalse);
      expect(result['cancelled'], isTrue);
      expect(result['message'], isNull);
      expect(server.requests, isEmpty);
    });

    test('a phone without Google Play services gets a message', () async {
      picker = () => throw const GoogleAuthException('Tidak ada Play.');
      final result = await SessionManager.loginWithGoogle();
      expect(result['success'], isFalse);
      expect(result['message'], 'Tidak ada Play.');
      expect(server.requests, isEmpty);
    });

    for (final (status, code, message) in [
      (401, 'INVALID_ID_TOKEN', 'Masuk dengan Google gagal. Coba lagi.'),
      (403, 'GOOGLE_SIGN_IN_NOT_ALLOWED', 'Akun ini masuk dengan email dan kata sandi.'),
      (503, 'OAUTH_UNAVAILABLE', 'Google sedang tidak dapat dihubungi. Coba lagi nanti.'),
      (409, 'ACCOUNT_LINK_REQUIRED', 'Email ini sudah terdaftar. Masuk dengan email dan kata sandi.'),
    ]) {
      test('$status shows the server message and leaves no session', () async {
        callback = (_) => jsonBody(refusal(code, message), status);
        final result = await SessionManager.loginWithGoogle();
        expect(result['success'], isFalse);
        expect(result['message'], message);
        expect(result['code'], code);
        expect(SessionManager.isLoggedIn.value, isFalse);
        expect(SessionManager.currentToken, isNull);
        expect(googleSignOuts, 1, reason: 'the next try may pick another account');
      });
    }

    test('Google errors become Indonesian messages; only cancel is silent', () {
      expect(GoogleAuth.messageFor(GoogleSignInExceptionCode.canceled), isNull);
      expect(
        GoogleAuth.messageFor(
          GoogleSignInExceptionCode.providerConfigurationError,
        ),
        contains('Layanan Google Play'),
      );
      for (final code in GoogleSignInExceptionCode.values) {
        if (code == GoogleSignInExceptionCode.canceled) continue;
        expect(GoogleAuth.messageFor(code), contains('Google'));
      }
    });

    test('without a client id, logout never touches the plugin', () async {
      GoogleAuth.signOutOverride = null;
      AppConfig.googleServerClientId = '';
      await GoogleAuth.signOut();
    });

    test('429 is explained in Indonesian', () async {
      callback = (_) => jsonBody({'message': 'Too Many Attempts.'}, 429);
      final result = await SessionManager.loginWithGoogle();
      expect(result['message'], contains('Terlalu banyak percobaan'));
    });

    test('logout signs out of Google so the next user can pick', () async {
      await SessionManager.loginWithGoogle();
      googleSignOuts = 0;
      await SessionManager.logout(revoke: false);
      expect(googleSignOuts, 1);
    });
  });

  group('login page', () {
    Future<void> open(WidgetTester tester, Widget home) async {
      tester.view.physicalSize = const Size(420, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(
        () => serverSends({
          'auth_providers': ['google'],
        }),
      );
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: GoRouter(
            initialLocation: '/start',
            routes: [
              GoRoute(path: '/main', builder: (_, _) => const Text('utama')),
              GoRoute(
                path: '/start',
                builder: (context, _) => TextButton(
                  onPressed: () => context.push('/login'),
                  child: const Text('buka'),
                ),
              ),
              GoRoute(
                path: '/login',
                builder: (_, state) => LoginPage(
                  email: state.extra is String ? state.extra as String : null,
                ),
              ),
              GoRoute(path: '/register', builder: (_, _) => const RegisterPage()),
            ],
          ),
        ),
      );
      await tester.tap(find.text('buka'));
      await tester.pumpAndSettle();
      if (home is RegisterPage) {
        await tester.ensureVisible(find.text('Daftar'));
        await tester.tap(find.text('Daftar'));
        await tester.pumpAndSettle();
      }
    }

    Future<void> tapGoogle(WidgetTester tester) async {
      final button = find.text('Lanjutkan dengan Google').evaluate().isEmpty
          ? find.byTooltip('Lanjutkan dengan Google')
          : find.text('Lanjutkan dengan Google');
      await tester.ensureVisible(button);
      await tester.runAsync(() async {
        await tester.tap(button);
        for (var i = 0; i < 5; i++) {
          await pumpEventQueue();
        }
      });
      await tester.pumpAndSettle();
    }

    testWidgets('a closed picker shows nothing and stays on the page', (
      tester,
    ) async {
      picker = () async => null;
      await open(tester, const LoginPage());
      await tapGoogle(tester);
      expect(pickerOpened, 1);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
    });

    testWidgets('success closes the login page like a password login', (
      tester,
    ) async {
      await open(tester, const LoginPage());
      await tapGoogle(tester);
      expect(find.byType(LoginPage), findsNothing);
      expect(find.text('buka'), findsOneWidget);
      expect(SessionManager.isLoggedIn.value, isTrue);
    });

    testWidgets('409 asks for the password with the e-mail filled in', (
      tester,
    ) async {
      callback = (_) => jsonBody(
        refusal(
          'ACCOUNT_LINK_REQUIRED',
          'Email ini sudah terdaftar. Masuk dengan email dan kata sandi.',
        ),
        409,
      );
      await open(tester, const LoginPage());
      await tapGoogle(tester);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.widgetWithText(TextField, 'user7@gmail.com'), findsOneWidget);
      expect(find.text('Email ini sudah terdaftar. Masuk dengan email dan kata sandi.'), findsOneWidget);
      expect(SessionManager.isLoggedIn.value, isFalse);
    });

    testWidgets('409 on the register page returns to the login page with the e-mail', (
      tester,
    ) async {
      callback = (_) => jsonBody(
        refusal(
          'ACCOUNT_LINK_REQUIRED',
          'Email ini sudah terdaftar. Masuk dengan email dan kata sandi.',
        ),
        409,
      );
      await open(tester, const RegisterPage());
      expect(find.byType(RegisterPage), findsOneWidget);
      await tapGoogle(tester);
      expect(find.byType(RegisterPage), findsNothing);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.widgetWithText(TextField, 'user7@gmail.com'), findsOneWidget);
    });

    testWidgets('a refusal shows the server message', (tester) async {
      callback = (_) => jsonBody(
        refusal(
          'GOOGLE_SIGN_IN_NOT_ALLOWED',
          'Akun ini sudah dihapus. Hubungi CS untuk bantuan.',
        ),
        403,
      );
      await open(tester, const LoginPage());
      await tapGoogle(tester);
      expect(find.text('Akun ini sudah dihapus. Hubungi CS untuk bantuan.'), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget);
    });
  });

  group('delete account without a password', () {
    Future<void> openDialog(WidgetTester tester) async {
      tester.view.physicalSize = const Size(393, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(SessionManager.loginWithGoogle);
      server.requests.clear();
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => EditProfilePage(
                  apiClient: ApiClient(dio: Dio()..httpClientAdapter = server),
                ),
              ),
              GoRoute(path: '/login', builder: (_, _) => const Text('masuk')),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Hapus akun saya'));
      await tester.tap(find.text('Hapus akun saya'));
      await tester.pumpAndSettle();
    }

    Future<void> confirm(WidgetTester tester) async {
      await tester.runAsync(() async {
        await tester.tap(find.text('Hapus Akun'));
        for (var i = 0; i < 5; i++) {
          await pumpEventQueue();
        }
      });
      await tester.pumpAndSettle();
    }

    List<RequestOptions> deletes() =>
        server.requests.where((r) => r.method == 'DELETE').toList();

    testWidgets('asks for a fresh Google sign-in instead of a password', (
      tester,
    ) async {
      hasPassword = false;
      await openDialog(tester);
      expect(find.text('Kata sandi saat ini'), findsNothing);
      expect(find.textContaining('akun Google'), findsWidgets);
      picker = () async =>
          (idToken: 'fresh-id-token', email: 'user7@gmail.com');
      final before = pickerOpened;
      await confirm(tester);
      expect(pickerOpened, before + 1);
      expect(deletes().single.data, {'id_token': 'fresh-id-token'});
      expect(find.text('masuk'), findsOneWidget);
      expect(SessionManager.isLoggedIn.value, isFalse);
    });

    testWidgets('closing the picker deletes nothing', (tester) async {
      hasPassword = false;
      await openDialog(tester);
      picker = () async => null;
      await confirm(tester);
      expect(deletes(), isEmpty);
      expect(SessionManager.isLoggedIn.value, isTrue);
    });

    testWidgets('a refused confirmation shows the server reason', (
      tester,
    ) async {
      hasPassword = false;
      await openDialog(tester);
      final previous = server.respond;
      server.respond = (r) => r.method == 'DELETE'
          ? jsonBody({
              'message':
                  'Konfirmasi Google gagal. Pilih akun Google yang terhubung lalu coba lagi.',
              'errors': {
                'id_token': [
                  'Konfirmasi Google gagal. Pilih akun Google yang terhubung lalu coba lagi.',
                ],
              },
            }, 422)
          : previous(r);
      await confirm(tester);
      expect(
        find.text(
          'Konfirmasi Google gagal. Pilih akun Google yang terhubung lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(SessionManager.isLoggedIn.value, isTrue);
    });

    testWidgets('an account with a password still asks for it', (
      tester,
    ) async {
      await openDialog(tester);
      expect(find.text('Kata sandi saat ini'), findsOneWidget);
      // Refused, so the dialog stays open with the server's reason.
      final previous = server.respond;
      server.respond = (r) => r.method == 'DELETE'
          ? jsonBody({'message': 'Kata sandi salah.'}, 422)
          : previous(r);
      await tester.enterText(find.byType(TextField).last, 'rahasia12');
      await confirm(tester);
      expect(deletes().single.data, {'current_password': 'rahasia12'});
      expect(find.text('Kata sandi salah.'), findsOneWidget);
      expect(pickerOpened, 1, reason: 'only the sign-in opened the picker');
    });

    testWidgets('a password deletion that succeeds closes the dialog cleanly', (
      tester,
    ) async {
      await openDialog(tester);
      await tester.enterText(find.byType(TextField).last, 'rahasia12');
      await confirm(tester);
      expect(deletes().single.data, {'current_password': 'rahasia12'});
      expect(find.text('masuk'), findsOneWidget);
      expect(SessionManager.isLoggedIn.value, isFalse);
      // The dialog animated out without touching a disposed controller.
      expect(tester.takeException(), isNull);
    });
  });
}
