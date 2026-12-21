import 'dart:async';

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

  Future<void> signIn() async {
    await SessionManager.saveSession(
      token: 'fixture-token',
      name: '',
      email: '',
    );
    await pumpEventQueue();
  }

  test('signing in loads the wishlist of that account', () async {
    await SessionManager.logout(revoke: false);
    server.respond = (_) => jsonBody({
      'status': 'success',
      'data': [
        {'id': 14, 'name': 'LCD'},
      ],
    });
    await signIn();
    expect(WishlistHelper.items.single['name'], 'LCD');
    expect(WishlistHelper.itemsCountNotifier.value, 1);
  });

  testWidgets('an ad without a product does not offer the wishlist', (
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
    unawaited(
      WishlistHelper.showMarketplaceSheet(context, 'Sponsor', 'https://shopee.co.id/x'),
    );
    await tester.pumpAndSettle();
    expect(find.text('Buka Shopee'), findsOneWidget);
    expect(find.text('Simpan ke wishlist'), findsNothing);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();

    unawaited(
      WishlistHelper.showMarketplaceSheet(
        context,
        'LCD',
        'https://shopee.co.id/x',
        productId: 14,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Simpan ke wishlist'), findsOneWidget);
    Navigator.of(context).pop();
    await tester.pumpAndSettle();
  });

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    SessionManager.dioFactoryOverride = (o) => Dio(o)
      ..httpClientAdapter = FixtureAdapter(
        (r) => jsonBody(
          r.path == '/auth/me' ? profile(7) : {'success': true, 'data': {}},
        ),
      );
    server = FixtureAdapter((_) => jsonBody({'status': 'success', 'data': []}));
    WishlistHelper.dioOverride = Dio()..httpClientAdapter = server;
    AnalyticsTracker.dio.httpClientAdapter = server;
    await signIn();
    server.requests.clear();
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

  testWidgets('saving and removing name the product by its id', (tester) async {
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
    Iterable<Object?> sent() => server.requests
        .where((r) => r.path == '/wishlist/toggle')
        .map((r) => r.data);

    WishlistHelper.toggleWishlist(context, {'id': 14, 'name': 'LCD'});
    // The heart on another page may not know the id; the saved copy does.
    WishlistHelper.toggleWishlist(context, {'name': 'LCD'});
    WishlistHelper.toggleWishlist(context, {'id': '0', 'name': 'Tanpa id'});
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(sent(), [
      {'product_id': 14, 'product_name': 'LCD'},
      {'product_id': 14, 'product_name': 'LCD'},
      {'product_name': 'Tanpa id'},
    ]);

    server.requests.clear();
    WishlistHelper.items
      ..clear()
      ..add({'id': '15', 'name': 'Baterai'});
    WishlistHelper.removeItem(0);
    await tester.pumpAndSettle();
    expect(sent(), [
      {'product_id': 15, 'product_name': 'Baterai'},
    ]);
  });

  test('an answer for the previous account is dropped', () async {
    // Forget what the sign-in load stored.
    await (await SharedPreferences.getInstance()).clear();
    final reply = Completer<ResponseBody>();
    server.respond = (_) => reply.future;
    final loading = WishlistHelper.loadForCurrentUser();
    await pumpEventQueue();
    await SessionManager.logout(revoke: false);
    reply.complete(
      jsonBody({
        'status': 'success',
        'data': [
          {'id': 14, 'name': 'LCD'},
        ],
      }),
    );
    await loading;
    expect(WishlistHelper.items, isEmpty);
    expect(WishlistHelper.itemsCountNotifier.value, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getKeys().where((k) => k.startsWith('user_wishlist_')),
      isEmpty,
    );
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