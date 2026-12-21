import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/shop/data/repositories/feed_repository.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/official_store_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/shop_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

/// As `OfficialStoreApiController::index` sends it.
Map<String, dynamic> officialJson(
  int id,
  String name, {
  String category = 'Merchandise',
  String? link = 'https://tokopedia.com/vbat/topi',
}) => {
  'id': id,
  'slug': 'produk-$id',
  'name': name,
  'category': category,
  'price': 99000,
  'badge': 'Resmi',
  'description': null,
  'image_url': null,
  'fulfillment_type': 'marketplace',
  'marketplace_url': link,
  'store': 'VBAT Official',
  'tier': 'Diamond',
  'ratingInfo': 'Beli di marketplace',
};

void main() {
  late FixtureAdapter server;
  late ResponseBody Function() store;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    store = () => jsonBody({
      'success': true,
      'data': [
        officialJson(1, 'Topi VBAT'),
        officialJson(2, 'Kaos VBAT', category: 'Kaos & Apparel', link: null),
      ],
    });
    server = FixtureAdapter(
      (o) => o.path == '/shop/official-store'
          ? store()
          : jsonBody({'message': 'Not found'}, 404),
    );
    FeedRepository.dio.httpClientAdapter = FixtureAdapter(
      (_) => jsonBody({'success': true, 'data': [], 'meta': {}}),
    );
  });

  ApiClient api() => ApiClient(dio: Dio()..httpClientAdapter = server);

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(393, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => page),
            GoRoute(
              path: '/official-store',
              builder: (_, _) => const Text('toko resmi'),
            ),
          ],
        ),
      ),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('a product opens its own marketplace after confirming', (
    tester,
  ) async {
    await show(tester, OfficialStorePage(apiClient: api()));
    await tester.tap(find.text('Topi VBAT'));
    await tester.pumpAndSettle();
    expect(find.text('Buka Tokopedia'), findsOneWidget);
    expect(find.textContaining('Shopee'), findsOneWidget, reason: 'the note');
    // The server wishlist knows partner products only.
    expect(find.text('Simpan ke wishlist'), findsNothing);
  });

  testWidgets('a product without a link cannot be tapped', (tester) async {
    await show(tester, OfficialStorePage(apiClient: api()));
    final card = tester.widget<SirkuitProductCard>(
      find.widgetWithText(SirkuitProductCard, 'Kaos VBAT'),
    );
    expect(card.onTap, isNull);
    expect(card.ratingInfo, 'Tautan belum tersedia');
  });

  testWidgets('categories are those of the products', (tester) async {
    await show(tester, OfficialStorePage(apiClient: api()));
    expect(find.text('E-book'), findsNothing);
    final chip = find.widgetWithText(SirkuitChip, 'Kaos & Apparel');
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.text('Kaos VBAT'), findsOneWidget);
    expect(find.text('Topi VBAT'), findsNothing);
  });

  testWidgets('a failure and an empty store differ', (tester) async {
    store = () => jsonBody({}, 500);
    await show(tester, OfficialStorePage(apiClient: api()));
    store = () => jsonBody({'data': []});
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum ada produk resmi'), findsOneWidget);
  });

  testWidgets('the shop links to the store only when it has products', (
    tester,
  ) async {
    for (final answer in [
      () => jsonBody({'data': []}),
      () => jsonBody({}, 500),
    ]) {
      final filled = store;
      store = answer;
      await show(tester, ShopPage(apiClient: api()));
      expect(find.text('Toko Resmi VBAT'), findsNothing);
      store = filled;
    }
    await show(tester, ShopPage(apiClient: api()));
    await tester.tap(find.text('Toko Resmi VBAT'));
    await tester.pumpAndSettle();
    expect(find.text('toko resmi'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
  });
}
