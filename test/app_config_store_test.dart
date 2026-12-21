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
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/help_center_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/profile_page.dart';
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

  group('VIP number', () {
    void serveVip() => config.respond = (r) => configBody({
      'vip_whatsapp': r.headers['Authorization'] == 'Bearer token7'
          ? '62811000'
          : null,
    });

    test('has no built-in value for guests', () {
      expect(AppConfigStore.vipWhatsapp, isNull);
    });

    test('arrives with login and is cleared on logout', () async {
      serveVip();
      await signIn();
      expect(AppConfigStore.vipWhatsapp, '62811000');
      await SessionManager.logout();
      expect(AppConfigStore.vipWhatsapp, isNull);
    });

    test('is cleared when the server ends the session', () async {
      serveVip();
      await signIn();
      SessionManager.dioFactoryOverride = (options) => Dio(options)
        ..httpClientAdapter = FixtureAdapter(
          (_) => jsonBody({'message': 'Unauthenticated.'}, 401),
        );
      await SessionManager.fetchProfileFromBackend();
      expect(AppConfigStore.vipWhatsapp, isNull);
    });

    test('does not leak to the next account when the config fails', () async {
      serveVip();
      await signIn();
      config.respond = (_) => jsonBody({'message': 'Unavailable'}, 503);
      await signIn(id: 8);
      expect(AppConfigStore.vipWhatsapp, isNull);
    });

    test('a late response cannot bring it back after logout', () async {
      final pending = Completer<ResponseBody>();
      config.respond = (_) => pending.future;
      await signIn();
      await SessionManager.logout();
      pending.complete(configBody({'vip_whatsapp': '62811000'}));
      await pumpEventQueue();
      expect(AppConfigStore.vipWhatsapp, isNull);
    });
  });

  group('Pak Tomi button', () {
    const pages = <String, (Widget, String)>{
      'Profile': (ProfilePage(), 'Konsultasi WA Pak Tomi'),
      'Help Center': (HelpCenterPage(), 'Chat Pak Tomi (WhatsApp)'),
      'Info': (ForumPage(), 'Konsultasi WhatsApp VIP'),
    };

    Future<void> open(WidgetTester tester, Widget page) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 3000);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(home: page));
      await tester.pump(const Duration(milliseconds: 100));
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    }

    void serve(String? vip) => config.respond = (_) =>
        configBody({'support_whatsapp': '62800', 'vip_whatsapp': vip});

    for (final MapEntry(key: name, value: (page, label)) in pages.entries) {
      testWidgets('$name hides it from a KTA holder without access', (
        tester,
      ) async {
        serve('62811000');
        await tester.runAsync(() => signIn(android: false));
        expect(SessionManager.hasPermanentMembership, isTrue);
        await open(tester, page);
        expect(find.text(label), findsNothing);
        await close(tester);
      });

      testWidgets('$name hides it while the server sends no number', (
        tester,
      ) async {
        serve(null);
        await tester.runAsync(signIn);
        await open(tester, page);
        expect(find.text(label), findsNothing);
        await close(tester);
      });

      testWidgets('$name opens the VIP number and drops it with access', (
        tester,
      ) async {
        final launched = <String>[];
        const channel = MethodChannel('plugins.flutter.io/url_launcher');
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'launch') {
            launched.add((call.arguments as Map)['url'] as String);
          }
          return true;
        });
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

        serve(null);
        await tester.runAsync(signIn);
        await open(tester, page);
        serve('62811000');
        await tester.runAsync(() => AppConfigStore.ensureLoaded(force: true));
        await tester.pump();
        await tester.tap(find.text(label));
        await tester.pump(const Duration(milliseconds: 100));
        expect(Uri.parse(launched.single).path, '/62811000');

        SessionManager.isPremium.value = false;
        await tester.pump();
        expect(find.text(label), findsNothing);
        await close(tester);
      });
    }
  });
}
