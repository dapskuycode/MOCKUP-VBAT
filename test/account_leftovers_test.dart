import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    adapter = FixtureAdapter((r) {
      if (r.path == '/auth/me') {
        final id = r.headers['Authorization'] == 'Bearer token-b' ? 8 : 7;
        return jsonBody(profile(id));
      }
      if (r.path == '/lms/materials/12/complete') {
        return jsonBody({
          'success': true,
          'data': {
            'progress': {'completed': true},
          },
        });
      }
      return jsonBody({'success': true, 'data': {}});
    });
    SessionManager.dioFactoryOverride = (o) => Dio(o)..httpClientAdapter = adapter;
  });

  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });

  test('the next account does not see the previous recent searches', () async {
    expect(await SessionManager.saveSession(token: 'token-a', name: '', email: ''), isTrue);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('vbat_recent_searches', ['lcd iphone 11']);
    await SessionManager.logout(revoke: false);
    expect(prefs.getStringList('vbat_recent_searches'), isNull);

    // Searches made as a guest do not follow into an account either.
    await prefs.setStringList('vbat_recent_searches', ['baterai']);
    expect(await SessionManager.saveSession(token: 'token-b', name: '', email: ''), isTrue);
    expect(prefs.getStringList('vbat_recent_searches'), isNull);
  });

  test('a material the previous account completed still refreshes the next account streak', () async {
    final api = ApiClient(
      dio: Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'))
        ..httpClientAdapter = adapter,
    );
    Future<int> streakRequestsAfterCompletion() async {
      final before = adapter.requests.where((r) => r.path == '/streaks').length;
      await api.post('/lms/materials/12/complete');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return adapter.requests.where((r) => r.path == '/streaks').length - before;
    }

    expect(await SessionManager.saveSession(token: 'token-a', name: '', email: ''), isTrue);
    expect(await streakRequestsAfterCompletion(), 1);
    await SessionManager.logout(revoke: false);
    expect(await SessionManager.saveSession(token: 'token-b', name: '', email: ''), isTrue);
    expect(await streakRequestsAfterCompletion(), 1);
  });
}
