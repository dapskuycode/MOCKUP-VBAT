import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/core/utils/analytics_tracker.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

class _FakeAdapter implements HttpClientAdapter {
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString('{}', 200, headers: {
      Headers.contentTypeHeader: ['application/json'],
    });
  }

  @override
  void close({bool force = false}) {}
}

Map<String, dynamic> _body(RequestOptions o) =>
    o.data is String ? jsonDecode(o.data as String) : o.data as Map<String, dynamic>;

void main() {
  late _FakeAdapter adapter;

  setUp(() {
    adapter = _FakeAdapter();
    AnalyticsTracker.dio.httpClientAdapter = adapter;
    SessionManager.currentToken = 'tok-123';
    SessionManager.userId = 7;
    SessionManager.userEmail = 'a@b.c';
  });

  tearDown(() {
    SessionManager.currentToken = null;
    SessionManager.userId = null;
    SessionManager.userEmail = null;
  });

  test('payload_has_no_user_id_or_email', () async {
    await AnalyticsTracker.trackProductClick(productName: 'Batt');
    await AnalyticsTracker.trackWishlist(productId: 1, isAdded: true);

    final track = adapter.requests.firstWhere((r) => r.path == '/track');
    final wish = adapter.requests.firstWhere((r) => r.path == '/wishlist/toggle');
    for (final r in [track, wish]) {
      expect(_body(r).containsKey('user_id'), isFalse);
      expect(_body(r).containsKey('email'), isFalse);
    }
    expect(wish.headers['Authorization'], 'Bearer tok-123');
  });

  test('trackWishlist skips API when not logged in', () async {
    SessionManager.currentToken = null;
    await AnalyticsTracker.trackWishlist(productId: 1, isAdded: true);
    expect(adapter.requests.where((r) => r.path == '/wishlist/toggle'), isEmpty);
  });
}
