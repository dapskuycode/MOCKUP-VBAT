import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/notifikasi/presentation/pages/notification_page.dart';

class _Adapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int registerStatus = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final register = options.path == '/lms/notifications/push-token';
    return ResponseBody.fromString(
      jsonEncode({
        'success': true,
        'status': 'success',
        'data': register
            ? {}
            : [
                {
                  'id': 1,
                  'title': 'Info kelas',
                  'body': 'Materi baru',
                  'type': 'info',
                  'created_at': '2026-12-20T00:00:00Z',
                },
              ],
      }),
      register ? registerStatus : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _Adapter adapter;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    adapter = _Adapter();
    PushNotificationService.dioOverride = Dio(
      BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'),
    )..httpClientAdapter = adapter;
    PushNotificationService.clearAllForTesting();
    PushNotificationService.pushRegistered = false;
    SessionManager.currentToken = 'token';
    SessionManager.isLoggedIn.value = true;
  });

  tearDown(() {
    PushNotificationService.dioOverride = null;
    PushNotificationService.clearAllForTesting();
    PushNotificationService.pushRegistered = false;
    SessionManager.currentToken = null;
    SessionManager.isLoggedIn.value = false;
    OfflineMediaManager.currentDeviceId = 'vbat-device-default';
  });

  test('registration sends the real token in the server format', () async {
    OfflineMediaManager.currentDeviceId = 'device-a';
    expect(await PushNotificationService.registerPushToken('real-token'), true);
    expect(PushNotificationService.pushRegistered, true);
    expect(adapter.requests.single.data, {
      'device_id': 'device-a',
      'push_token': 'real-token',
      'platform': 'android',
    });

    adapter.registerStatus = 422;
    expect(await PushNotificationService.registerPushToken('bad'), false);
  });

  testWidgets('the app never claims push is on when it is not', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: NotificationPage()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Aktifkan'));
    await tester.pumpAndSettle();

    expect(find.textContaining('belum bisa diaktifkan'), findsOneWidget);
    expect(find.text('Aktifkan'), findsOneWidget);
    expect(
      adapter.requests.where((r) => r.path.contains('push-token')),
      isEmpty,
    );
  });
}
