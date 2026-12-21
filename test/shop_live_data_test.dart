import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/utils/ad_link_handler.dart';
import 'package:vbat_ponsel/core/utils/analytics_tracker.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/product_fields.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/shop/data/repositories/feed_repository.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/best_deals_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/brand_detail_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/brand_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/discount_event_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/product_detail_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/shop_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/sponsor_detail_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

/// As `SponsorProduct::toArray()` sends it: decimals are texts.
Map<String, dynamic> productJson({
  int id = 14,
  String name = 'LCD Uji',
  String? shopee = 'https://shopee.co.id/lcd-uji',
  String? tokopedia,
  String? rating,
  int? sold,
  String? discount,
}) => {
  'id': id,
  'sponsor_id': 3,
  'name': name,
  'description': 'Deskripsi server',
  'price': '450000.00',
  'discount_price': discount,
  'rating': rating,
  'sold_count': sold,
  'image_path': null,
  'shopee_url': shopee,
  'tokopedia_url': tokopedia,
  'sponsor': {'id': 3, 'name': 'Toko Uji', 'tier': 'gold'},
};

/// As `CampaignApiController::getAllProducts` sends it.
Map<String, dynamic> catalogJson({String? rating, String? sold}) => {
  'id': 14,
  'name': 'LCD Uji',
  'category': 'LCD',
  'price': 450000,
  'discount_price': 450000,
  'discount_percentage': 0,
  'image': null,
  'shopee_url': null,
  'tokopedia_url': 'https://tokopedia.com/lcd-uji',
  'rating': rating,
  'sold': sold,
  'sponsor': {'id': 3, 'name': 'Toko Uji', 'tier': 'gold'},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter server;
  late GoRouter router;
  final answers = <String, FutureOr<ResponseBody> Function()>{};
  Object? extra;

  ApiClient api() => ApiClient(dio: Dio()..httpClientAdapter = server);

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    answers.clear();
    answers['/track'] = answers['/events'] = () => jsonBody({});
    extra = null;
    server = FixtureAdapter(
      (o) => answers[o.path]?.call() ?? jsonBody({'message': 'Not found'}, 404),
    );
    AnalyticsTracker.dio.httpClientAdapter = server;
    FeedRepository.dio.httpClientAdapter = FixtureAdapter(
      (_) => jsonBody({'success': true, 'data': [], 'meta': {}}),
    );
  });
  tearDown(() => AppConfigStore.features['follow_enabled'] = false);

  Future<void> show(
    WidgetTester tester,
    Widget page, {
    Size size = const Size(393, 1800),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget record(BuildContext _, GoRouterState state) {
      extra = state.extra;
      return Text('di ${state.uri}');
    }

    router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => page),
        GoRoute(path: '/product-detail', builder: record),
        GoRoute(path: '/sponsor-detail', builder: record),
        GoRoute(path: '/brands', builder: record),
        GoRoute(path: '/discount-event', builder: record),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 6));
  }

  group('product fields', () {
    test('prices arrive as numbers, decimals or rupiah', () {
      expect(parsePrice(45000), 45000);
      expect(parsePrice('45000.00'), 45000);
      expect(parsePrice('Rp1.250.000'), 1250000);
      expect(parsePrice(null), 0);
    });
    test('an empty or zero rating and sales count is not a number to show', () {
      expect(productRatingInfo({'rating': null, 'sold': null}), isNull);
      expect(productRatingInfo({'rating': '0.00', 'sold': '0+'}), isNull);
      expect(
        productRatingInfo({'rating': '4.80', 'sold': '', 'sold_count': 120}),
        '4.8 · 120 terjual',
      );
    });
  });

  group('brand', () {
    testWidgets('models come from the server and can be filtered', (
      tester,
    ) async {
      answers['/device-brands/oppo/models'] = () => jsonBody({
        'success': true,
        'data': {
          'brand': {'id': 1, 'name': 'Oppo', 'slug': 'oppo'},
          'models': [
            {
              'id': 1,
              'series': 'Find',
              'name': 'Find X8',
              'has_course': true,
              'has_sparepart': false,
              'is_latest': true,
            },
            {
              'id': 2,
              'series': 'A',
              'name': 'A3x',
              'has_course': false,
              'has_sparepart': true,
              'is_latest': false,
            },
          ],
        },
      });
      await show(tester, BrandDetailPage(brandName: 'Oppo', apiClient: api()));
      expect(find.text('Find X8'), findsOneWidget);
      expect(find.text('A3x'), findsOneWidget);
      expect(find.text('2 model tersedia'), findsOneWidget);
      expect(find.textContaining('Reno'), findsNothing);
      expect(find.textContaining('BraderParts'), findsNothing);

      await tester.tap(find.text('Ada kursus').first);
      await tester.pump();
      expect(find.text('Find X8'), findsOneWidget);
      expect(find.text('A3x'), findsNothing);
    });

    testWidgets('unknown, failing and empty brands are told apart', (
      tester,
    ) async {
      await show(tester, BrandDetailPage(brandName: 'Xyz', apiClient: api()));
      expect(find.text('Brand tidak ditemukan'), findsOneWidget);

      answers['/device-brands/abc/models'] = () => jsonBody({}, 500);
      await show(tester, BrandDetailPage(brandName: 'Abc', apiClient: api()));
      expect(find.text('Coba lagi'), findsOneWidget);
      answers['/device-brands/abc/models'] = () => jsonBody({
        'data': {'models': []},
      });
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada model'), findsOneWidget);
    });
  });

  group('brand list', () {
    testWidgets('holds only the brands of the server, A to Z', (tester) async {
      Map<String, dynamic> brand(int id, String name, bool popular) => {
        'id': id,
        'name': name,
        'slug': name.toLowerCase(),
        'logo_url': null,
        'is_popular': popular,
      };
      answers['/device-brands'] = () => jsonBody({
        'success': true,
        'data': {
          'popular': [],
          'all': [brand(1, 'Zeta', true), brand(2, 'Alfa', false)],
        },
      });
      await show(tester, BrandPage(apiClient: api()));
      expect(find.text('Zeta'), findsNWidgets(2), reason: 'popular and list');
      expect(find.text('Alfa'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Alfa')).dy,
        lessThan(tester.getTopLeft(find.text('Zeta').last).dy),
      );
      expect(find.text('Samsung'), findsNothing);
      expect(find.textContaining('BraderParts'), findsNothing);
    });

    testWidgets('a failure and an empty list differ', (tester) async {
      answers['/device-brands'] = () => jsonBody({}, 500);
      await show(tester, BrandPage(apiClient: api()));
      expect(find.text('Samsung'), findsNothing);
      answers['/device-brands'] = () => jsonBody({
        'data': {'popular': [], 'all': []},
      });
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Belum ada brand'), findsOneWidget);
    });
  });

  group('store', () {
    Map<String, dynamic> storefront() => {
      'success': true,
      'data': {
        'sponsor': {
          'id': 3,
          'name': 'Toko Uji',
          'tier': 'gold',
          'description': 'Toko dari server',
          'logo_url': null,
          'header_image_url': null,
          'website_url': null,
          'marketplace_url': 'https://shopee.co.id/toko-uji',
          'city': {'id': 9, 'name': 'Pontianak'},
          'province': {'id': 2, 'name': 'Kalimantan Barat'},
        },
        'badge': {'label': 'Gold', 'color': '#FD761A', 'icon_url': null},
        'products': [productJson(discount: '405000.00')],
      },
      'meta': {'total_products': 7},
    };

    testWidgets('an id alone loads the storefront', (tester) async {
      answers['/sponsors/3/storefront'] = () => jsonBody(storefront());
      await show(tester, SponsorDetailPage(sponsorId: 3, apiClient: api()));
      expect(find.text('Toko dari server'), findsOneWidget);
      expect(find.textContaining('Pontianak'), findsOneWidget);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('LCD Uji'), findsOneWidget);
      expect(find.text('Rp405.000'), findsOneWidget);
      expect(find.text('-10%'), findsOneWidget);
      expect(find.textContaining('terjual'), findsNothing);

      await tester.tap(find.text('LCD Uji'));
      await tester.pumpAndSettle();
      expect((extra! as Map)['id'], 14);
      await close(tester);
    });

    testWidgets('an unknown store and a failing server differ', (tester) async {
      await show(tester, SponsorDetailPage(sponsorId: 99, apiClient: api()));
      expect(find.text('Toko tidak ditemukan'), findsOneWidget);
      answers['/sponsors/98/storefront'] = () => jsonBody({}, 500);
      await show(
        tester,
        SponsorDetailPage(
          key: const ValueKey(98),
          sponsorId: 98,
          apiClient: api(),
        ),
      );
      expect(find.text('Coba lagi'), findsOneWidget);
      await close(tester);
    });

    testWidgets('Ikuti shows only when the server allows it', (tester) async {
      answers['/sponsors/3/storefront'] = () => jsonBody(storefront());
      answers['/products/14'] = () => jsonBody({'data': productJson()});
      await show(tester, SponsorDetailPage(sponsorId: 3, apiClient: api()));
      expect(find.text('Ikuti'), findsNothing);
      AppConfigStore.features['follow_enabled'] = true;
      AppConfigStore.revision.value++;
      await tester.pump();
      expect(find.text('Ikuti'), findsOneWidget);

      await show(tester, ProductDetailPage(productId: 14, apiClient: api()));
      expect(find.text('Ikuti'), findsOneWidget);
      AppConfigStore.features['follow_enabled'] = false;
      AppConfigStore.revision.value++;
      await tester.pump();
      expect(find.text('Ikuti'), findsNothing);
      await close(tester);
    });
  });

  group('product', () {
    testWidgets('an id alone loads the product with the event price', (
      tester,
    ) async {
      answers['/products/14'] = () => jsonBody({
        'success': true,
        'data': {
          ...productJson(rating: '4.80', sold: 120),
          'event_price': 360000,
          'related_products': [],
        },
      });
      await show(tester, ProductDetailPage(productId: 14, apiClient: api()));
      expect(find.text('LCD Uji'), findsOneWidget);
      expect(find.text('Rp360.000'), findsOneWidget);
      expect(find.text('Rp450.000'), findsOneWidget);
      expect(find.text('-20%'), findsOneWidget);
      expect(find.text('4.8'), findsOneWidget);
      expect(find.text('Toko Uji'), findsOneWidget);
      expect(find.text('Beli di Shopee'), findsOneWidget);
      await close(tester);
    });

    testWidgets('no link means the buy button is off', (tester) async {
      answers['/products/14'] = () => jsonBody({
        'data': productJson(shopee: null),
      });
      await show(tester, ProductDetailPage(productId: 14, apiClient: api()));
      final button = tester.widget<SirkuitButton>(
        find.widgetWithText(SirkuitButton, 'Tautan belum tersedia'),
      );
      expect(button.onPressed, isNull);
      expect(find.byIcon(Icons.star_rounded), findsNothing);
      await close(tester);
    });

    testWidgets('an unknown product and a failing server differ', (
      tester,
    ) async {
      await show(tester, ProductDetailPage(productId: 99, apiClient: api()));
      expect(find.text('Produk tidak ditemukan'), findsOneWidget);

      answers['/products/98'] = () => jsonBody({}, 500);
      await show(
        tester,
        ProductDetailPage(
          key: const ValueKey(98),
          productId: 98,
          apiClient: api(),
        ),
      );
      answers['/products/98'] = () => jsonBody({'data': productJson(id: 98)});
      await tester.tap(find.text('Coba lagi'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('LCD Uji'), findsOneWidget);
      await close(tester);
    });
  });

  group('shop', () {
    Map<String, dynamic> events(Duration left) => {
      'has_active_event': true,
      'events': [
        {
          'id': 1,
          'name': 'Promo Uji',
          'value': 25,
          'banner_text': 'Teks promo',
          'end_at': DateTime.now().add(left).toUtc().toIso8601String(),
          'products': [],
        },
      ],
    };
    final clock = RegExp(r'\d{2,}:\d{2}:\d{2}');

    testWidgets('no event, no countdown, no invented numbers', (tester) async {
      answers['/shop/events/active'] = () =>
          jsonBody({'has_active_event': false, 'events': [], 'data': null});
      answers['/shop/best-deals'] = () => jsonBody({
        'data': [catalogJson()],
      });
      answers['/shop/products'] = () => jsonBody({
        'data': [catalogJson()],
      });
      await show(tester, ShopPage(apiClient: api()));
      expect(find.textContaining(clock), findsNothing);
      expect(find.textContaining('terjual'), findsNothing);

      await tester.tap(find.text('LCD Uji').first);
      await tester.pumpAndSettle();
      final opened = extra! as Map;
      expect(opened['id'], 14);
      expect(opened['rating'], isNull);
      expect(opened['sold'], isNull);
      expect(opened['link'], 'https://tokopedia.com/lcd-uji');
      await close(tester);
    });

    testWidgets('the countdown follows the end of the event', (tester) async {
      answers['/shop/events/active'] = () => jsonBody(
        events(const Duration(hours: 50, minutes: 30, seconds: 30)),
      );
      answers['/shop/products'] = () => jsonBody({
        'data': [catalogJson(rating: '4.8', sold: '120')],
      });
      await show(tester, ShopPage(apiClient: api()));
      expect(find.textContaining('Promo Uji · berakhir 50:30:'), findsOneWidget);
      expect(find.text('4.8 · 120 terjual'), findsOneWidget);
      // Not one of the event's products, so its price stays as it is.
      expect(find.text('-25%'), findsNothing);
      await close(tester);
    });

    testWidgets('an event that is over disappears', (tester) async {
      answers['/shop/events/active'] = () =>
          jsonBody(events(const Duration(seconds: -5)));
      await show(tester, ShopPage(apiClient: api()));
      expect(find.textContaining('Promo Uji'), findsNothing);
      expect(find.textContaining(clock), findsNothing);
      await close(tester);
    });

    testWidgets('a failing catalog offers a retry', (tester) async {
      answers['/shop/products'] = () => jsonBody({}, 500);
      await show(tester, ShopPage(apiClient: api()));
      expect(find.text('Coba lagi'), findsOneWidget);
      expect(find.text('Belum ada produk'), findsNothing);
      await close(tester);
    });

    testWidgets('"Semua brand" opens the brand list', (tester) async {
      answers['/sponsors/partners'] = () => jsonBody({
        'data': [
          {'id': 3, 'name': 'Toko Uji', 'tier': 'gold', 'products': []},
        ],
      });
      await show(tester, ShopPage(apiClient: api()));
      await tester.tap(find.text('Semua brand'));
      await tester.pumpAndSettle();
      expect(find.text('di /brands'), findsOneWidget);
      await close(tester);
    });

    testWidgets('best deals tell a failure from an empty list', (tester) async {
      answers['/shop/best-deals'] = () => jsonBody({}, 500);
      await show(tester, BestDealsPage(apiClient: api()));
      expect(find.text('Belum ada produk'), findsNothing);
      expect(find.textContaining('produk diskon'), findsNothing);
      answers['/shop/best-deals'] = () => jsonBody({'data': []});
      await tester.tap(find.text('Coba lagi'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Belum ada produk'), findsOneWidget);
      expect(find.text('Coba lagi'), findsNothing);
      await close(tester);
    });

    testWidgets('the event page tells a failure from no event', (tester) async {
      answers['/shop/events/active'] = () => jsonBody({}, 500);
      await show(tester, DiscountEventPage(apiClient: api()));
      expect(find.text('Belum ada produk'), findsNothing);
      expect(find.textContaining('Belum ada event'), findsNothing);
      answers['/shop/events/active'] = () =>
          jsonBody({'has_active_event': false, 'events': [], 'data': null});
      await tester.tap(find.text('Coba lagi'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Belum ada produk'), findsOneWidget);
      expect(
        find.text('Belum ada event diskon aktif saat ini'),
        findsOneWidget,
      );
      await close(tester);
    });

    testWidgets('the event page loads the event that was tapped', (
      tester,
    ) async {
      Map<String, dynamic> event(int id, {bool active = true}) => {
        'id': id,
        'name': 'Promo $id',
        'banner_text': 'Teks $id',
        'end_at': null,
        'is_active': active,
        'products': [
          {...catalogJson(), 'name': 'LCD $id'},
        ],
      };
      answers['/shop/events/active'] = () =>
          jsonBody({'has_active_event': true, 'data': event(1)});
      answers['/shop/events/2'] = () => jsonBody({'data': event(2)});
      await show(
        tester,
        DiscountEventPage(
          initialEventData: const {'id': 2, 'name': 'Promo 2'},
          apiClient: api(),
        ),
      );
      expect(find.text('LCD 2'), findsOneWidget);
      expect(find.text('LCD 1'), findsNothing);

      await show(
        tester,
        DiscountEventPage(
          key: const ValueKey('link'),
          eventId: 2,
          apiClient: api(),
        ),
      );
      expect(find.text('Teks 2'), findsOneWidget);

      // Deleted, or switched off since the list was loaded.
      answers['/shop/events/3'] = () =>
          jsonBody({'data': event(3, active: false)});
      for (final id in [3, 99]) {
        await show(
          tester,
          DiscountEventPage(key: ValueKey(id), eventId: id, apiClient: api()),
        );
        expect(find.text('Event ini sudah berakhir'), findsOneWidget);
        expect(find.text('LCD $id'), findsNothing);
        expect(find.text('Coba lagi'), findsNothing);
      }
      await close(tester);
    });

    testWidgets('the event page has no countdown without an end', (
      tester,
    ) async {
      await show(
        tester,
        const DiscountEventPage(initialEventData: {'name': 'Promo Uji'}),
      );
      expect(find.text('Berakhir dalam'), findsNothing);
      await show(
        tester,
        DiscountEventPage(
          key: const ValueKey('end'),
          initialEventData: {
            'name': 'Promo Uji',
            'end_at': DateTime.now()
                .add(const Duration(hours: 5, minutes: 1))
                .toIso8601String(),
          },
        ),
      );
      expect(find.text('Berakhir dalam'), findsOneWidget);
      expect(find.text('05'), findsOneWidget);
      await close(tester);
    });
  });

  testWidgets('ads and push links open product and store by id', (tester) async {
    for (final (link, target) in [
      ('product:14', '/product-detail?id=14'),
      ('vbat://product/14', '/product-detail?id=14'),
      ('/product-detail?id=14', '/product-detail?id=14'),
      ('sponsor:3', '/sponsor-detail?id=3'),
      ('event:2', '/discount-event?id=2'),
    ]) {
      late BuildContext context;
      await show(
        tester,
        Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      );
      if (context.mounted) unawaited(AdLinkHandler.open(context, link));
      await tester.pumpAndSettle();
      expect(find.text('di $target'), findsOneWidget, reason: link);
    }
  });

  testWidgets('the real routes accept an id without extra', (tester) async {
    SessionManager.isLoggedIn.value = false;
    Future<void> open(String location) async {
      AppRouter.router.go(location);
      await tester.pumpWidget(
        MaterialApp.router(routerConfig: AppRouter.router),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }

    await open('/product-detail?id=14');
    expect(
      tester.widget<ProductDetailPage>(find.byType(ProductDetailPage)).productId,
      14,
    );
    await open('/sponsor-detail?id=3');
    expect(
      tester.widget<SponsorDetailPage>(find.byType(SponsorDetailPage)).sponsorId,
      3,
    );
    await open('/product-detail');
    expect(find.text('Produk tidak ditemukan'), findsOneWidget);
    await open('/sponsor-detail');
    expect(find.text('Toko tidak ditemukan'), findsOneWidget);
    await close(tester);
  });
}
