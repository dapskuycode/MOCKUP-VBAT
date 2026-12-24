import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/bookmark_helper.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';

import 'lms_access_test.dart' show snapshot;

class FixtureAdapter implements HttpClientAdapter {
  FutureOr<ResponseBody> Function(RequestOptions) respond;
  final requests = <RequestOptions>[];
  FixtureAdapter(this.respond);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return await respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody jsonBody(Object body, [int status = 200]) =>
    ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );

Map<String, dynamic> profile(int id) => {
  'success': true,
  'data': {
    'id': id,
    'email': 'user$id@example.test',
    'name': 'User $id',
    'role': 'student',
    'membership': 'KTA-$id',
    'is_active_member': true,
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    adapter = FixtureAdapter((options) => jsonBody({'success': true}));
    SessionManager.dioFactoryOverride = (options) =>
        Dio(options)..httpClientAdapter = adapter;
    await SessionManager.logout();
    adapter.requests.clear();
  });

  tearDown(() async {
    await SessionManager.logout();
    SessionManager.dioFactoryOverride = null;
  });

  test(
    'failed login never manufactures a session, even for old demo credentials',
    () async {
      adapter.respond = (_) => jsonBody({'message': 'Login gagal'}, 422);
      final prefs = await SharedPreferences.getInstance();
      final repository = AuthRepositoryImpl(sharedPreferences: prefs);
      final result = await repository.login('andi@teknisi.id', 'password');
      expect(result.isLeft(), isTrue);
      expect(SessionManager.isLoggedIn.value, isFalse);
      expect(SessionManager.currentToken, isNull);
      expect(prefs.getString('cached_token'), isNull);
      expect(
        await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
        isNull,
      );
    },
  );

  test(
    'login verifies identity through me and stores token outside preferences',
    () async {
      adapter.respond = (request) => request.path == '/auth/login'
          ? jsonBody({
              'success': true,
              'data': {
                'token': 'server-token',
                'user': {
                  'id': 99,
                  'email': 'claimed@example.test',
                  'name': 'Claim',
                  'role': 'super_admin',
                },
              },
            })
          : jsonBody(profile(7));
      final result = await SessionManager.loginWithApi(
        'user7@example.test',
        'password',
      );
      expect(result['success'], isTrue);
      expect(SessionManager.userId, 7);
      expect(SessionManager.userRole, 'student');
      expect(SessionManager.userEmail, 'user7@example.test');
      expect(SessionManager.isPremium.value, isFalse);
      expect(SessionManager.canAccessCourse('android'), isFalse);
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer server-token',
      );
      expect(
        await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
        'server-token',
      );
      expect(
        (await SharedPreferences.getInstance()).getString('vbat_auth_token'),
        isNull,
      );
    },
  );

  test(
    'stored token is not considered logged in before server verification',
    () async {
      await const FlutterSecureStorage().write(
        key: 'vbat_auth_token',
        value: 'pending',
      );
      final started = Completer<void>();
      final response = Completer<ResponseBody>();
      adapter.respond = (_) {
        started.complete();
        return response.future;
      };
      final operation = SessionManager.initSession();
      await started.future;
      expect(SessionManager.isLoggedIn.value, isFalse);
      response.complete(jsonBody(profile(7)));
      await operation;
      expect(SessionManager.isLoggedIn.value, isTrue);
    },
  );

  test(
    'expired token clears both secure and legacy storage and account state',
    () async {
      SharedPreferences.setMockInitialValues({
        'vbat_auth_token': 'expired',
        'vbat_user_id': 7,
      });
      adapter.respond = (_) => jsonBody({'message': 'Unauthenticated'}, 401);
      await SessionManager.initSession();
      expect(SessionManager.isLoggedIn.value, isFalse);
      expect(SessionManager.currentToken, isNull);
      expect(SessionManager.userId, isNull);
      expect(
        await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
        isNull,
      );
      expect(
        (await SharedPreferences.getInstance()).getString('vbat_auth_token'),
        isNull,
      );
    },
  );

  test(
    'network failure leaves auth unverified instead of reporting success',
    () async {
      await const FlutterSecureStorage().write(
        key: 'vbat_auth_token',
        value: 'stored',
      );
      adapter.respond = (request) => throw DioException(
        requestOptions: request,
        type: DioExceptionType.connectionError,
      );
      await SessionManager.initSession();
      expect(SessionManager.isLoggedIn.value, isFalse);
      expect(SessionManager.currentToken, isNull);
    },
  );

  test('logout invalidates an in-flight profile response', () async {
    await const FlutterSecureStorage().write(
      key: 'vbat_auth_token',
      value: 'old',
    );
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    adapter.respond = (request) {
      if (request.path == '/auth/logout') return jsonBody({'success': true});
      started.complete();
      return response.future;
    };
    final restore = SessionManager.initSession();
    await started.future;
    await SessionManager.logout();
    response.complete(jsonBody(profile(7)));
    await restore;
    expect(SessionManager.isLoggedIn.value, isFalse);
    expect(SessionManager.userId, isNull);
    expect(
      await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
      isNull,
    );
  });

  test('logout also cancels a login response that arrives late', () async {
    final started = Completer<void>();
    final response = Completer<ResponseBody>();
    adapter.respond = (request) {
      if (request.path != '/auth/login') return jsonBody(profile(7));
      started.complete();
      return response.future;
    };
    final login = SessionManager.loginWithApi('user7@example.test', 'password');
    await started.future;
    await SessionManager.logout();
    response.complete(
      jsonBody({
        'success': true,
        'data': {
          'token': 'late-token',
          'user': {'id': 7, 'name': 'User 7', 'email': 'user7@example.test'},
        },
      }),
    );
    expect((await login)['success'], isFalse);
    expect(SessionManager.isLoggedIn.value, isFalse);
    expect(
      await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
      isNull,
    );
  });

  test('failed account switch cannot restore the old accounts token', () async {
    await const FlutterSecureStorage().write(
      key: 'vbat_auth_token',
      value: 'old-token',
    );
    adapter.respond = (_) => jsonBody({'message': 'Unavailable'}, 503);
    expect(
      await SessionManager.saveSession(token: 'new-token', name: '', email: ''),
      isFalse,
    );
    expect(SessionManager.isLoggedIn.value, isFalse);
    expect(
      await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
      isNull,
    );
  });

  testWidgets('old demo credentials remain on login after server rejection', (
    tester,
  ) async {
    adapter.respond = (_) => jsonBody({'message': 'Login ditolak'}, 422);
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.enterText(find.byType(TextField).at(0), 'andi@teknisi.id');
    await tester.enterText(find.byType(TextField).at(1), 'password');
    await tester.pump();
    await tester.ensureVisible(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.tap(find.widgetWithText(ElevatedButton, 'Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Login ditolak'), findsOneWidget);
    expect(SessionManager.isLoggedIn.value, isFalse);
    expect(SessionManager.currentToken, isNull);
  });

  test(
    'switching accounts resets profile and learning state and scopes bookmarks',
    () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'learning_bookmarks_7',
        jsonEncode([
          {'id': 'owned-by-7'},
        ]),
      );
      var id = 7;
      adapter.respond = (_) => jsonBody(profile(id));
      expect(
        await SessionManager.saveSession(token: 'token7', name: '', email: ''),
        isTrue,
      );
      expect(BookmarkHelper.isBookmarked('owned-by-7'), isTrue);
      SessionManager.activeEntitlements.value = {'free_class', 'android'};
      SessionManager.learningProgress.value = 1;
      WishlistHelper.items.add({'name': 'Private wishlist'});
      id = 8;
      expect(
        await SessionManager.saveSession(token: 'token8', name: '', email: ''),
        isTrue,
      );
      expect(SessionManager.userId, 8);
      expect(SessionManager.canAccessCourse('android'), isFalse);
      expect(SessionManager.learningProgress.value, 0);
      expect(WishlistHelper.items, isEmpty);
      expect(BookmarkHelper.items, isEmpty);
    },
  );

  test('profile update does not send client account selectors', () async {
    adapter.respond = (_) => jsonBody(profile(7));
    await SessionManager.saveSession(token: 'token', name: '', email: '');
    adapter.requests.clear();
    adapter.respond = (request) => request.path == '/user/demographics'
        ? jsonBody({'status': 'success'})
        : jsonBody(profile(7));
    expect(await SessionManager.syncProfileToBackend(name: 'New'), isTrue);
    final data = adapter.requests.first.data as Map;
    expect(data.containsKey('email'), isFalse);
    expect(data.containsKey('user_id'), isFalse);
  });

  testWidgets('SSO cannot open fabricated account picker or create a session', (
    tester,
  ) async {
    // Without auth_providers from the server there is no social button at all.
    await tester.pumpWidget(const MaterialApp(home: LoginPage()));
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan dengan Google'), findsNothing);
    expect(SessionManager.isLoggedIn.value, isFalse);
    expect(adapter.requests, isEmpty);
    expect(find.textContaining('1-Tap Akun Demo'), findsNothing);
  });

  test(
    'profile update failure does not replace the verified profile',
    () async {
      adapter.respond = (_) => jsonBody(profile(7));
      await SessionManager.saveSession(token: 'token7', name: '', email: '');
      adapter.respond = (_) => jsonBody({'message': 'Unavailable'}, 503);
      expect(
        await SessionManager.syncProfileToBackend(name: 'Unconfirmed'),
        isFalse,
      );
      expect(SessionManager.userName, 'User 7');
    },
  );

  test('registration starts the same verified session as a login', () async {
    adapter.respond = (request) => request.path == '/auth/register'
        ? jsonBody({
            'success': true,
            'data': {
              'token': 'new-token',
              'user': {'id': 99, 'name': 'Budi', 'role': 'super_admin'},
            },
          }, 201)
        : jsonBody(profile(7));
    final result = await SessionManager.registerWithApi(
      name: ' Budi ',
      email: ' user7@example.test ',
      password: 'Secret123!',
      passwordConfirmation: 'Secret123!',
    );
    expect(result['success'], isTrue);
    expect(adapter.requests.first.data, {
      'name': 'Budi',
      'email': 'user7@example.test',
      'password': 'Secret123!',
      'password_confirmation': 'Secret123!',
    });
    // The role comes from /auth/me, never from the register answer.
    expect(SessionManager.isLoggedIn.value, isTrue);
    expect(SessionManager.userId, 7);
    expect(SessionManager.userRole, 'student');
    expect(
      await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
      'new-token',
    );
  });

  test('a refused registration leaves no session and explains itself', () async {
    Future<Map<String, dynamic>> register() => SessionManager.registerWithApi(
      name: 'Budi',
      email: 'user7@example.test',
      password: 'Secret123!',
      passwordConfirmation: 'Secret123!',
    );
    adapter.respond = (_) => jsonBody({
      'message': 'Email sudah terdaftar.',
      'errors': {
        'email': ['Email sudah terdaftar.'],
      },
    }, 422);
    expect(await register(), {
      'success': false,
      'message': 'Email sudah terdaftar.',
    });

    // Laravel's throttle answers in English.
    adapter.respond = (_) => jsonBody({'message': 'Too Many Attempts.'}, 429);
    final throttled = await register();
    expect(throttled['success'], isFalse);
    expect(throttled['message'], contains('Terlalu banyak percobaan'));

    // A token whose profile cannot be loaded is not a session.
    adapter.respond = (request) => request.path == '/auth/register'
        ? jsonBody({
            'success': true,
            'data': {
              'token': 'new-token',
              'user': {'id': 7, 'name': 'Budi'},
            },
          }, 201)
        : jsonBody({'message': 'down'}, 500);
    final unverified = await register();
    expect(unverified['success'], isFalse);
    expect(unverified['message'], contains('Silakan masuk kembali'));

    expect(SessionManager.isLoggedIn.value, isFalse);
    expect(
      await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
      isNull,
    );
  });

  test('forgot and reset password post to the reset API', () async {
    adapter.respond = (_) => jsonBody({
      'success': true,
      'message': 'Jika email terdaftar, kode dikirim.',
    });
    final forgot = await SessionManager.forgotPasswordWithApi(' a@b.co ');
    expect(forgot, {
      'success': true,
      'message': 'Jika email terdaftar, kode dikirim.',
    });
    expect(adapter.requests.last.path, '/auth/forgot-password');
    expect(adapter.requests.last.data, {'email': 'a@b.co'});

    final reset = await SessionManager.resetPasswordWithApi(
      email: 'a@b.co',
      code: '012345',
      password: 'Secret123!',
      passwordConfirmation: 'Secret123!',
    );
    expect(reset['success'], isTrue);
    expect(adapter.requests.last.path, '/auth/reset-password');
    expect(adapter.requests.last.data, {
      'email': 'a@b.co',
      'code': '012345',
      'password': 'Secret123!',
      'password_confirmation': 'Secret123!',
    });
  });

  test('reset password surfaces 422 field errors and 429 throttling', () async {
    adapter.respond = (_) => jsonBody({
      'message': 'The given data was invalid.',
      'errors': {
        'code': ['Kode tidak valid atau kedaluwarsa.'],
      },
    }, 422);
    Future<Map<String, dynamic>> reset() => SessionManager.resetPasswordWithApi(
      email: 'a@b.co',
      code: '000000',
      password: 'x',
      passwordConfirmation: 'x',
    );
    expect(await reset(), {
      'success': false,
      'message': 'Kode tidak valid atau kedaluwarsa.',
    });

    adapter.respond = (_) => jsonBody({'message': 'Too Many Attempts.'}, 429);
    final throttled = await reset();
    expect(throttled['success'], isFalse);
    expect(throttled['message'], startsWith('Terlalu banyak percobaan'));
  });

  group('verified session', () {
    Future<String?> storedToken() =>
        const FlutterSecureStorage().read(key: 'vbat_auth_token');

    Future<void> signIn({
      bool android = false,
      bool iphone = false,
      String? expires,
    }) async {
      adapter.respond = (request) => switch (request.path) {
        '/auth/me' => jsonBody(profile(7)),
        '/entitlements/access' => jsonBody(
          snapshot(android: android, iphone: iphone, expires: expires),
        ),
        _ => jsonBody({'success': true}),
      };
      expect(
        await SessionManager.saveSession(token: 'token7', name: '', email: ''),
        isTrue,
      );
    }

    final unreachable = <String, FutureOr<ResponseBody> Function(RequestOptions)>{
      'offline': (o) => throw DioException.connectionError(
        requestOptions: o,
        reason: 'offline',
      ),
      'server error': (_) => jsonBody({'message': 'Unavailable'}, 503),
      'unexpected body': (_) => jsonBody({'success': false}),
      'unreadable profile': (_) => jsonBody({
        'success': true,
        'data': {'id': 'x'},
      }),
    };

    for (final MapEntry(key: name, value: respond) in unreachable.entries) {
      test('profile refresh keeps the session: $name', () async {
        await signIn(android: true);
        adapter.respond = respond;
        expect(await SessionManager.fetchProfileFromBackend(), isFalse);
        expect(SessionManager.isLoggedIn.value, isTrue);
        expect(SessionManager.currentToken, 'token7');
        expect(SessionManager.membershipNumber, 'KTA-7');
        expect(await storedToken(), 'token7');
      });

      test('cached token is not a login at startup: $name', () async {
        await signIn(android: true);
        adapter.respond = respond;
        await SessionManager.initSession();
        expect(SessionManager.isLoggedIn.value, isFalse);
        expect(SessionManager.currentToken, isNull);
        expect(SessionManager.canAccessCourse('android'), isFalse);
        expect(await storedToken(), 'token7', reason: 'retried next start');
      });
    }

    for (final status in [401, 403]) {
      test('a $status on profile refresh ends the session', () async {
        await signIn(android: true);
        adapter.respond = (_) => jsonBody({'message': 'Ditolak'}, status);
        expect(await SessionManager.fetchProfileFromBackend(), isFalse);
        expect(SessionManager.isLoggedIn.value, isFalse);
        expect(SessionManager.currentToken, isNull);
        expect(await storedToken(), isNull);
      });
    }

    test('active android access marks the user as premium', () async {
      await signIn(android: true);
      expect(SessionManager.isPremium.value, isTrue);
    });

    test('no active access is not premium but keeps the KTA', () async {
      await signIn();
      expect(SessionManager.isPremium.value, isFalse);
      expect(SessionManager.hasPermanentMembership, isTrue);
    });

    test('premium ends by itself when the access period runs out', () async {
      await signIn(
        android: true,
        expires: DateTime.now()
            .add(const Duration(milliseconds: 400))
            .toUtc()
            .toIso8601String(),
      );
      expect(SessionManager.isPremium.value, isTrue);
      adapter.respond = (_) => jsonBody(snapshot());
      await Future<void>.delayed(const Duration(milliseconds: 700));
      expect(SessionManager.isPremium.value, isFalse);
      expect(SessionManager.isLoggedIn.value, isTrue);
    });

    for (final MapEntry(key: name, value: respond) in unreachable.entries) {
      test('verified access survives a failed check: $name', () async {
        await signIn(android: true);
        adapter.respond = respond;
        expect(await SessionManager.refreshAccess(), isFalse);
        expect(SessionManager.isPremium.value, isTrue);
        expect(SessionManager.canAccessCourse('android'), isTrue);
        expect(SessionManager.activeEntitlements.value, contains('android'));
      });
    }

    for (final status in [401, 403]) {
      test('a $status on the access check clears access', () async {
        await signIn(android: true);
        adapter.respond = (_) => jsonBody({'message': 'Ditolak'}, status);
        expect(await SessionManager.refreshAccess(), isFalse);
        expect(SessionManager.isPremium.value, isFalse);
        expect(SessionManager.canAccessCourse('android'), isFalse);
      });
    }

    test('offline, each grant ends at its own server date', () async {
      await signIn(
        android: true,
        iphone: true,
        expires: DateTime.now()
            .add(const Duration(milliseconds: 600))
            .toUtc()
            .toIso8601String(),
      );
      adapter.respond = unreachable['offline']!;
      expect(await SessionManager.refreshAccess(), isFalse);
      expect(SessionManager.activeEntitlements.value, contains('android'));
      await Future<void>.delayed(const Duration(milliseconds: 900));
      expect(SessionManager.activeEntitlements.value, {'free_class', 'iphone'});
      expect(SessionManager.isPremium.value, isTrue);
    });

    test('access that was never verified opens nothing', () async {
      adapter.respond = (request) => request.path == '/auth/me'
          ? jsonBody(profile(7))
          : jsonBody({'message': 'Unavailable'}, 503);
      expect(
        await SessionManager.saveSession(token: 'token7', name: '', email: ''),
        isTrue,
      );
      expect(SessionManager.isPremium.value, isFalse);
      expect(SessionManager.canAccessCourse('android'), isFalse);
    });

    test('premium does not survive logout or an account switch', () async {
      await signIn(android: true);
      await SessionManager.logout();
      expect(SessionManager.isPremium.value, isFalse);

      await signIn(android: true);
      await signIn();
      expect(SessionManager.isPremium.value, isFalse);
    });
  });
}
