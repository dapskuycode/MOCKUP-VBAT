import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/bookmark_helper.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/subscription_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/widgets/kta_digital_card.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;
import 'lms_access_test.dart' show snapshot;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter server;
  late AppLifecycleListener listener;
  var paid = false;
  var online = true;

  ResponseBody answer(RequestOptions r) {
    if (!online) {
      throw DioException.connectionError(requestOptions: r, reason: 'offline');
    }
    final me = profile(7);
    if (!paid) (me['data'] as Map).remove('membership');
    return switch (r.path) {
      '/auth/me' => jsonBody(me),
      '/entitlements/access' => jsonBody(snapshot(android: paid)),
      _ => jsonBody({'success': true, 'data': <Object>[]}),
    };
  }

  Future<void> resume() async {
    final binding = TestWidgetsFlutterBinding.instance;
    binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpEventQueue();
  }

  int profileChecks() =>
      server.requests.where((r) => r.path == '/auth/me').length;

  void minutePasses() => SessionManager.lastResumeRefresh = SessionManager
      .lastResumeRefresh
      ?.subtract(const Duration(minutes: 1));

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({
      'learning_bookmarks_7': jsonEncode([
        {'id': 'saved-by-7'},
      ]),
    });
    paid = false;
    online = true;
    server = FixtureAdapter(answer);
    SessionManager.dioFactoryOverride = (o) =>
        Dio(o)..httpClientAdapter = server;
    AppConfigStore.dioOverride = Dio()
      ..httpClientAdapter = FixtureAdapter((_) => jsonBody({'data': {}}));
    SessionManager.lastResumeRefresh = null;
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
    listener = SessionManager.refreshOnResume();
  });

  tearDown(() async {
    listener.dispose();
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    AppConfigStore.dioOverride = null;
  });

  Future<void> signIn() async {
    expect(
      await SessionManager.saveSession(token: 'token7', name: '', email: ''),
      isTrue,
    );
    await pumpEventQueue();
    server.requests.clear();
  }

  test('returning to the app refreshes at most once a minute', () async {
    await signIn();
    await resume();
    expect(profileChecks(), 1);
    await resume();
    expect(profileChecks(), 1);
    minutePasses();
    await resume();
    expect(profileChecks(), 2);
  });

  test('an older profile reply cannot undo a newer one', () async {
    await signIn();
    final old = Completer<ResponseBody>();
    server.respond = (r) => r.path == '/auth/me' ? old.future : answer(r);
    final stale = answer(RequestOptions(path: '/auth/me'));
    final slow = SessionManager.fetchProfileFromBackend();
    await pumpEventQueue();
    paid = true;
    server.respond = answer;
    expect(await SessionManager.fetchProfileFromBackend(), isTrue);
    old.complete(stale);
    expect(await slow, isTrue);
    expect(SessionManager.membershipNumber, 'KTA-7');
  });

  test('a guest sends nothing', () async {
    await resume();
    expect(server.requests, isEmpty);
  });

  group('startup without network', () {
    Future<void> startOffline() async {
      await const FlutterSecureStorage().write(
        key: 'vbat_auth_token',
        value: 'token7',
      );
      online = false;
      await SessionManager.initSession();
      await BookmarkHelper.init();
      expect(SessionManager.isLoggedIn.value, isFalse);
    }

    test('returning online brings the session and its bookmarks back', () async {
      await startOffline();
      online = true;
      await resume();
      expect(SessionManager.isLoggedIn.value, isTrue);
      expect(SessionManager.userId, 7);
      expect(BookmarkHelper.isBookmarked('saved-by-7'), isTrue);
    });

    test('a retry that is still offline is not a login', () async {
      await startOffline();
      await resume();
      expect(SessionManager.isLoggedIn.value, isFalse);
      expect(SessionManager.currentToken, isNull);
      online = true;
      minutePasses();
      await resume();
      expect(SessionManager.isLoggedIn.value, isTrue);
    });

    test('a token the server rejects is dropped for good', () async {
      await startOffline();
      server.respond = (_) => jsonBody({'message': 'Unauthenticated.'}, 401);
      await resume();
      expect(SessionManager.isLoggedIn.value, isFalse);
      expect(
        await const FlutterSecureStorage().read(key: 'vbat_auth_token'),
        isNull,
      );
      server.requests.clear();
      minutePasses();
      await resume();
      expect(server.requests, isEmpty);
    });

    test('logging out cancels the retry', () async {
      await startOffline();
      online = true;
      await SessionManager.logout();
      await resume();
      expect(SessionManager.isLoggedIn.value, isFalse);
    });

    test('a failed new login is not brought back by the retry', () async {
      await startOffline();
      await SessionManager.saveSession(token: 'token8', name: '', email: '');
      online = true;
      await resume();
      expect(SessionManager.isLoggedIn.value, isFalse);
    });
  });

  testWidgets('a payment settled elsewhere shows KTA and premium on return', (
    tester,
  ) async {
    await tester.runAsync(signIn);
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: KtaDigitalCard())),
    );
    expect(find.text('KTA belum aktif'), findsOneWidget);
    paid = true;
    await tester.runAsync(resume);
    await tester.pump();
    expect(find.text('KTA-7'), findsOneWidget);
    expect(SessionManager.isPremium.value, isTrue);
  });

  testWidgets('the KTA appears even when the access check fails', (
    tester,
  ) async {
    await tester.runAsync(signIn);
    AppConfigStore.dioOverride!.httpClientAdapter = FixtureAdapter(
      (_) => jsonBody({'message': 'down'}, 503),
    );
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: KtaDigitalCard())),
    );
    paid = true;
    server.respond = (r) => r.path == '/entitlements/access'
        ? jsonBody({'message': 'down'}, 503)
        : answer(r);
    await tester.runAsync(resume);
    await tester.pump();
    expect(find.text('KTA-7'), findsOneWidget);
  });

  testWidgets('an open subscription page follows the refresh', (tester) async {
    await tester.runAsync(signIn);
    final api = ApiClient(dio: Dio()..httpClientAdapter = FixtureAdapter(answer));
    await tester.pumpWidget(
      MaterialApp(home: SubscriptionPage(apiClient: api)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Belum Berlangganan'), findsOneWidget);
    paid = true;
    await tester.runAsync(resume);
    await tester.pumpAndSettle();
    expect(find.text('Akses Premium Aktif'), findsOneWidget);
    expect(find.text('KTA-7 · Berlaku selamanya'), findsOneWidget);
  });
}
