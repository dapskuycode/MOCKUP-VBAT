import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/analytics_tracker.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter server;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    SessionManager.dioFactoryOverride = (o) => Dio(o)
      ..httpClientAdapter = FixtureAdapter(
        (r) => jsonBody(
          r.path == '/auth/me' ? profile(7) : {'success': true, 'data': {}},
        ),
      );
    await SessionManager.saveSession(
      token: 'fixture-token',
      name: '',
      email: '',
    );
    server = FixtureAdapter((_) => jsonBody({'status': 'success', 'data': []}));
    WishlistHelper.dioOverride = Dio()..httpClientAdapter = server;
    AnalyticsTracker.dio.httpClientAdapter = server;
    WishlistHelper.clear();
  });
  tearDown(() async {
    WishlistHelper.dioOverride = null;
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });

  testWidgets('a product with a numeric or missing id can be saved and removed', (
    tester,
  ) async {
    late BuildContext context;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (c) {
              context = c;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    // The pages pass the decoded API value straight through, like this.
    final Map<String, dynamic> product = {'id': 14, 'name': 'LCD'};
    bool toggle() => WishlistHelper.toggleWishlist(context, {
      'id': product['id'],
      'name': 'LCD',
    });
    expect(toggle(), isTrue);
    expect(WishlistHelper.items.single, {'id': '14', 'name': 'LCD'});
    expect(WishlistHelper.isWishlisted('LCD'), isTrue);
    expect(toggle(), isFalse);
    expect(WishlistHelper.items, isEmpty);
    product['id'] = null;
    expect(toggle(), isTrue);
    expect(WishlistHelper.items.single['id'], '');
    await tester.pumpAndSettle(const Duration(seconds: 5));
  });

  test('loads products whose id is a number or a text', () async {
    server.respond = (_) => jsonBody({
      'status': 'success',
      'data': [
        {'id': 14, 'name': 'LCD', 'price': 'Rp100.000'},
        {'id': '15', 'name': 'Baterai'},
      ],
    });
    await WishlistHelper.loadForCurrentUser();
    expect(server.requests.single.path, '/wishlist/user');
    expect(WishlistHelper.items.map((i) => i['id']), ['14', '15']);
    expect(WishlistHelper.itemsCountNotifier.value, 2);
  });

  test('an empty server list clears the local copy for good', () async {
    server.respond = (_) => jsonBody({
      'status': 'success',
      'data': [
        {'id': '14', 'name': 'LCD'},
      ],
    });
    await WishlistHelper.loadForCurrentUser();
    expect(WishlistHelper.items, hasLength(1));

    server.respond = (_) => jsonBody({'status': 'success', 'data': []});
    await WishlistHelper.loadForCurrentUser();
    expect(WishlistHelper.items, isEmpty);
    expect(WishlistHelper.itemsCountNotifier.value, 0);

    server.respond = (_) => jsonBody({'status': 'error'}, 503);
    await WishlistHelper.loadForCurrentUser();
    expect(WishlistHelper.items, isEmpty, reason: 'also gone from storage');
  });

  test('a failing server keeps the local copy', () async {
    server.respond = (_) => jsonBody({
      'status': 'success',
      'data': [
        {'id': '14', 'name': 'LCD'},
      ],
    });
    await WishlistHelper.loadForCurrentUser();
    server.respond = (_) => jsonBody({'status': 'error'}, 503);
    await WishlistHelper.loadForCurrentUser();
    expect(WishlistHelper.items.single['name'], 'LCD');
  });
}