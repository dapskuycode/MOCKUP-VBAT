import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/video_player_page.dart';
import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

Map<String, dynamic> snapshot({bool android = false, String? expires}) => {
  'success': true,
  'data': {
    'server_time': DateTime.now().toUtc().toIso8601String(),
    'access': {
      'android': {'has_access': android, 'expires_at': expires},
      'iphone': {'has_access': false, 'expires_at': null},
      'hardware_solution': {'has_access': false, 'expires_at': null},
    },
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    adapter = FixtureAdapter(
      (request) =>
          jsonBody(request.path == '/auth/me' ? profile(7) : snapshot()),
    );
    SessionManager.dioFactoryOverride = (options) =>
        Dio(options)..httpClientAdapter = adapter;
    await SessionManager.logout();
    await SessionManager.saveSession(
      token: 'fixture-token',
      name: '',
      email: '',
    );
    adapter.requests.clear();
  });
  tearDown(() async {
    await SessionManager.logout();
    SessionManager.dioFactoryOverride = null;
  });

  test(
    'only server grants authorize exact package names; local flags have no effect',
    () async {
      SessionManager.activeEntitlements.value = {
        'bundling',
        'android',
        'iphone',
      };
      SessionManager.isPremium.value = true;
      SessionManager.learningProgress.value = 1;
      expect(SessionManager.canAccessCourse('android'), isFalse);
      expect(SessionManager.isHardwareSolutionUnlocked, isFalse);
      adapter.respond = (_) => jsonBody(snapshot(android: true));
      expect(await SessionManager.refreshAccess(), isTrue);
      expect(SessionManager.canAccessCourse('android'), isTrue);
      for (final type in [
        'iphone',
        'bundling',
        'premium',
        'android-anything',
        'not_free',
        'hardware_solution',
      ]) {
        expect(SessionManager.canAccessCourse(type), isFalse, reason: type);
      }
      expect(SessionManager.canAccessCourse('free_class'), isTrue);
    },
  );

  test('expired server grants and network failures clear access', () async {
    adapter.respond = (_) => jsonBody(
      snapshot(
        android: true,
        expires: DateTime.now()
            .subtract(const Duration(seconds: 1))
            .toUtc()
            .toIso8601String(),
      ),
    );
    await SessionManager.refreshAccess();
    expect(SessionManager.canAccessCourse('android'), isFalse);
    adapter.respond = (_) => jsonBody(snapshot(android: true));
    await SessionManager.refreshAccess();
    expect(SessionManager.canAccessCourse('android'), isTrue);
    adapter.respond = (_) => jsonBody({'message': 'Unavailable'}, 503);
    expect(await SessionManager.refreshAccess(), isFalse);
    expect(SessionManager.canAccessCourse('android'), isFalse);
  });

  test('late access response cannot restore a logged out session', () async {
    final pending = Completer<ResponseBody>();
    adapter.respond = (request) => request.path == '/entitlements/access'
        ? pending.future
        : jsonBody({'success': true});
    final access = SessionManager.refreshAccess();
    await Future<void>.delayed(Duration.zero);
    await SessionManager.logout();
    pending.complete(jsonBody(snapshot(android: true)));
    expect(await access, isFalse);
    expect(SessionManager.canAccessCourse('android'), isFalse);
  });

  test('a newer denial wins over an older in-flight grant', () async {
    final pending = Completer<ResponseBody>();
    adapter.respond = (_) => pending.future;
    final older = SessionManager.refreshAccess();
    await Future<void>.delayed(Duration.zero);
    adapter.respond = (_) => jsonBody(snapshot());
    await SessionManager.refreshAccess();
    pending.complete(jsonBody(snapshot(android: true)));
    expect(await older, isFalse);
    expect(SessionManager.canAccessCourse('android'), isFalse);
  });

  test('purchase confirmation never creates local access or KTA', () async {
    final membership = SessionManager.membershipNumber;
    expect(
      await SessionManager.activateMembershipOnBackend('bundling'),
      isFalse,
    );
    expect(SessionManager.canAccessCourse('android'), isFalse);
    expect(SessionManager.membershipNumber, membership);
    expect(adapter.requests, isEmpty);
  });

  test(
    'video grant sends bearer only to same-origin signed media endpoint',
    () async {
      final mediaUrl =
          '${SessionManager.apiBaseUrl}/media/serve/video/42?signature=fixture';
      adapter.respond = (request) => request.method == 'POST'
          ? jsonBody({
              'results': {
                '42': {'access': true, 'media_url': mediaUrl},
              },
            })
          : jsonBody({'video_id': 'dQw4w9WgXcQ'});
      expect(await SessionManager.authorizedVideoId(42), 'dQw4w9WgXcQ');
      expect(adapter.requests.length, 2);
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer fixture-token',
      );
      expect(adapter.requests.last.followRedirects, isFalse);
      expect(mediaUrl.contains('fixture-token'), isFalse);
      adapter.requests.clear();
      adapter.respond = (_) => jsonBody({
        'results': {
          '42': {
            'access': true,
            'media_url': 'https://evil.test/media?signature=fixture',
          },
        },
      });
      expect(await SessionManager.authorizedVideoId(42), isNull);
      expect(adapter.requests.length, 1);
    },
  );

  testWidgets(
    'missing backend material never plays a fallback or opens external YouTube',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: VideoPlayerPage(videoUrl: 'dQw4w9WgXcQ', isFreeClass: true),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('ID materi tidak valid'), findsOneWidget);
      expect(find.text('Buka sesi baru'), findsOneWidget);
      expect(adapter.requests, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
