import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  var offline = false;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    offline = false;
    adapter = FixtureAdapter((r) {
      if (offline) {
        throw DioException.connectionError(requestOptions: r, reason: 'offline');
      }
      return r.path == '/auth/me' ? jsonBody(profile(7)) : jsonBody({'success': true});
    });
    SessionManager.dioFactoryOverride = (o) => Dio(o)..httpClientAdapter = adapter;
    expect(await SessionManager.saveSession(token: 'old-token', name: '', email: ''), isTrue);
  });

  tearDown(() => SessionManager.dioFactoryOverride = null);

  List<String> revocations() => [
    for (final r in adapter.requests)
      if (r.path == '/lms/notifications/push-token/revoke' || r.path == '/auth/logout')
        '${r.path} ${r.headers['Authorization']}',
  ];

  test('a logout without a signal revokes the push token and session once the phone is online', () async {
    offline = true;
    await SessionManager.logout();
    expect(SessionManager.isLoggedIn.value, isFalse);

    // Still offline at the next start: nothing is lost.
    adapter.requests.clear();
    await SessionManager.retryPendingRevoke();
    offline = false;
    adapter.requests.clear();
    await SessionManager.retryPendingRevoke();
    expect(revocations(), [
      '/lms/notifications/push-token/revoke Bearer old-token',
      '/auth/logout Bearer old-token',
    ]);

    // Done once: the next start sends nothing.
    adapter.requests.clear();
    await SessionManager.retryPendingRevoke();
    expect(revocations(), isEmpty);
  });

  test('a retry at startup waits for the real device id and keeps the item until the server confirms', () async {
    offline = true;
    await SessionManager.logout();
    offline = false;
    // A fresh start: the device id is not loaded yet.
    SharedPreferences.setMockInitialValues({
      'vbat_device_id': 'vbat-0123456789abcdef0123456789abcdef',
    });
    OfflineMediaManager.currentDeviceId = 'vbat-device-default';

    var status = 500;
    adapter.respond = (r) => jsonBody({'success': status == 200}, status);
    adapter.requests.clear();
    await SessionManager.retryPendingRevoke();
    final push = adapter.requests.singleWhere(
      (r) => r.path == '/lms/notifications/push-token/revoke',
    );
    expect((push.data as Map)['device_id'], 'vbat-0123456789abcdef0123456789abcdef');

    // A server error is no confirmation: the next start tries again.
    adapter.requests.clear();
    await SessionManager.retryPendingRevoke();
    expect(revocations(), hasLength(1));

    status = 200;
    await SessionManager.retryPendingRevoke();
    adapter.requests.clear();
    await SessionManager.retryPendingRevoke();
    expect(revocations(), isEmpty);
  });

  test('a logout with a signal leaves nothing pending', () async {
    await SessionManager.logout();
    expect(revocations(), contains('/auth/logout Bearer old-token'));
    adapter.requests.clear();
    await SessionManager.retryPendingRevoke();
    expect(revocations(), isEmpty);
  });
}
