import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    PushNotificationService.clearAllForTesting();
    SessionManager.currentToken = 'token';
    SessionManager.userId = 5;
    SessionManager.isLoggedIn.value = true;
  });

  tearDown(() {
    PushNotificationService.dioOverride = null;
    PushNotificationService.clearAllForTesting();
    SessionManager.currentToken = null;
    SessionManager.userId = null;
    SessionManager.isLoggedIn.value = false;
  });

  test('the inbox reads every page of personal notifications, newest first', () async {
    // 45 notifications, newest has id 45; the server sends 20 per page.
    Map<String, dynamic> item(int id) => {
      'id': id,
      'title': 'Pesan $id',
      'body': 'Isi $id',
      'event_type': 'payment_settled',
      'created_at': DateTime.utc(2026, 12, 1).add(Duration(hours: id)).toIso8601String(),
    };
    final adapter = FixtureAdapter((r) {
      if (r.path != '/user/notifications') {
        return jsonBody({'success': true, 'data': []});
      }
      final page = int.parse(r.queryParameters['page']?.toString() ?? '1');
      final ids = [for (var id = 45 - (page - 1) * 20; id > 0 && id > 45 - page * 20; id--) id];
      return jsonBody({
        'success': true,
        'data': [for (final id in ids) item(id)],
        'meta': {'current_page': page, 'last_page': 3, 'per_page': 20, 'total': 45},
      });
    });
    PushNotificationService.dioOverride = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'))
      ..httpClientAdapter = adapter;

    await PushNotificationService.fetchNotificationsFromBackend();

    final titles = PushNotificationService.notifications.map((n) => n.title).toList();
    expect(titles.where((t) => t.startsWith('Pesan')), hasLength(45));
    expect(titles.first, 'Pesan 45');
    expect(titles.where((t) => t.startsWith('Pesan')).last, 'Pesan 1');
  });
}
