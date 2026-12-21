import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_syllabus_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/widgets/kta_digital_card.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;
import 'lms_access_test.dart' show snapshot;
import 'student_courses_test.dart' show syllabusJson;

ResponseBody configBody(Map<String, dynamic> data) =>
    jsonBody({'success': true, 'data': data});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter config;

  Future<void> signIn({int id = 7, bool android = true}) async {
    SessionManager.dioFactoryOverride = (options) => Dio(options)
      ..httpClientAdapter = FixtureAdapter(
        (r) => switch (r.path) {
          '/auth/me' => jsonBody(profile(id)),
          '/entitlements/access' => jsonBody(snapshot(android: android)),
          _ => jsonBody({'success': true}),
        },
      );
    expect(
      await SessionManager.saveSession(token: 'token$id', name: '', email: ''),
      isTrue,
    );
    await pumpEventQueue();
  }

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    config = FixtureAdapter((_) => configBody({}));
    AppConfigStore.dioOverride = Dio()..httpClientAdapter = config;
    await AppConfigStore.ensureLoaded(force: true);
    config.requests.clear();
  });

  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    AppConfigStore.dioOverride = null;
  });

  group('publicWebUrl', () {
    final origin = Uri.parse(AppConfig.apiBaseUrl).origin;

    test('is the API origin when the server does not send one', () {
      expect(AppConfigStore.publicWebUrl, origin);
    });

    test('follows the server and never ends with a slash', () async {
      config.respond = (_) =>
          configBody({'public_web_url': 'https://contoh.test/'});
      await AppConfigStore.ensureLoaded(force: true);
      expect(AppConfigStore.publicWebUrl, 'https://contoh.test');
    });

    for (final bad in ['', 'contoh.test', 'javascript:alert(1)', 'https://']) {
      test('ignores an unusable value: "$bad"', () async {
        config.respond = (_) => configBody({'public_web_url': bad});
        await AppConfigStore.ensureLoaded(force: true);
        expect(AppConfigStore.publicWebUrl, origin);
      });
    }

    test('keeps the last known value when offline', () async {
      config.respond = (_) =>
          configBody({'public_web_url': 'https://contoh.test'});
      await AppConfigStore.ensureLoaded(force: true);
      config.respond = (o) => throw DioException.connectionError(
        requestOptions: o,
        reason: 'offline',
      );
      await AppConfigStore.ensureLoaded(force: true);
      expect(AppConfigStore.publicWebUrl, 'https://contoh.test');
    });
  });

  test('login reloads the config with the token of the new user', () async {
    await signIn();
    expect(config.requests.map((r) => r.path), ['/app-config']);
    expect(config.requests.single.headers['Authorization'], 'Bearer token7');
  });

  group('shared links', () {
    late List<String> copied;
    setUp(() {
      copied = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'Clipboard.setData') {
              copied.add((call.arguments as Map)['text'] as String);
            }
            return null;
          });
    });
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    testWidgets('KTA link uses a web URL that arrives after the card is shown', (
      tester,
    ) async {
      await tester.runAsync(signIn);
      await tester.pumpWidget(
        const MaterialApp(home: Scaffold(body: KtaDigitalCard())),
      );
      expect(
        find.byKey(ValueKey('${AppConfigStore.publicWebUrl}/membership/verify/KTA-7')),
        findsOneWidget,
      );
      config.respond = (_) =>
          configBody({'public_web_url': 'https://contoh.test'});
      await tester.runAsync(() => AppConfigStore.ensureLoaded(force: true));
      await tester.pump();
      expect(
        find.byKey(
          const ValueKey('https://contoh.test/membership/verify/KTA-7'),
        ),
        findsOneWidget,
        reason: 'the printed QR must be rebuilt',
      );
      await tester.tap(find.byType(KtaDigitalCard));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Salin link verifikasi'));
      await tester.pumpAndSettle();
      expect(copied, ['https://contoh.test/membership/verify/KTA-7']);
    });

    testWidgets('course link uses the server-provided web URL', (tester) async {
      config.respond = (_) =>
          configBody({'public_web_url': 'https://contoh.test'});
      await tester.runAsync(signIn);
      final repository = CourseRepositoryImpl(
        apiClient: ApiClient(
          dio: Dio()
            ..httpClientAdapter = FixtureAdapter((_) => jsonBody(syllabusJson())),
        ),
      );
      await tester.pumpWidget(
        MaterialApp(
          home: CourseSyllabusPage(courseId: 1, repository: repository),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Bagikan kelas'));
      await tester.pumpAndSettle();
      expect(copied, ['https://contoh.test/courses/1']);
    });
  });
}
