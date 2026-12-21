import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/checkout_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/pricelist_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

Map<String, dynamic> packageJson({
  int id = 3,
  String code = 'bundling',
  String name = 'Android + iPhone Bundle',
  Map<String, dynamic> extra = const {},
}) => {
  'id': id,
  'code': code,
  'name': name,
  'description': 'Akses kelas Android dan iPhone sekaligus',
  'price': '2500000.00',
  'type': 'one_time',
  'subscription_months': null,
  'original_price': '5000000.00',
  'access_days': null,
  'renewal_only': false,
  ...extra,
};

PaymentRepository paymentRepository(FixtureAdapter adapter) =>
    PaymentRepository(
      api: ApiClient(dio: Dio()..httpClientAdapter = adapter),
    );

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  test('strike price needs a reference above the payable price', () {
    PaymentPackageModel parse(Map<String, dynamic> extra) =>
        PaymentPackageModel.fromJson(packageJson(extra: extra));

    expect(parse({}).strikePrice, 5000000);
    expect(parse({'original_price': null}).strikePrice, isNull);
    expect(parse({'original_price': '1000.00'}).strikePrice, isNull);

    final promo = parse({'original_price': null, 'final_price': 2000000});
    expect(promo.payablePrice, 2000000);
    expect(promo.strikePrice, 2500000);
  });

  testWidgets('shows server packages and pays for the selected package id', (
    tester,
  ) async {
    final adapter = FixtureAdapter(
      (r) => r.method == 'POST'
          ? jsonBody({
              'success': false,
              'error': {'code': 'RENEWAL_NOT_ELIGIBLE'},
              'message': 'Paket perpanjangan hanya untuk pengguna lama.',
            }, 422)
          : jsonBody({
              'success': true,
              'data': [
                packageJson(),
                packageJson(
                  id: 9,
                  code: 'perpanjangan-tahunan',
                  name: 'Perpanjangan Tahunan',
                  extra: {
                    'final_price': 75000,
                    'original_price': null,
                    'price': '100000.00',
                    'access_days': 365,
                    'renewal_only': true,
                  },
                ),
              ],
            }),
    );
    SessionManager.isLoggedIn.value = true;
    SessionManager.userName = 'Budi';
    addTearDown(() {
      SessionManager.isLoggedIn.value = false;
      SessionManager.userNameNotifier.value = '';
    });
    final repo = paymentRepository(adapter);
    final router = GoRouter(
      initialLocation: '/pricelist',
      routes: [
        GoRoute(
          path: '/pricelist',
          builder: (_, _) => PricelistPage(repository: repo),
        ),
        GoRoute(
          path: '/checkout',
          builder: (_, state) {
            final extra = state.extra as Map<String, dynamic>;
            return CheckoutPage(
              packageId: extra['packageId'] as int,
              packageTitle: extra['title'] as String,
              packagePrice: extra['price'] as String,
              packageSummary: extra['summary'] as String?,
              repository: repo,
            );
          },
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('Lanjut ke pembayaran · Rp2.500.000'), findsOneWidget);
    expect(find.text('Rp5.000.000'), findsOneWidget);
    expect(find.text('Rp100.000'), findsOneWidget);

    await tester.tap(find.text('Perpanjangan Tahunan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut ke pembayaran · Rp75.000'));
    await tester.pumpAndSettle();

    expect(find.text('Rp75.000'), findsOneWidget);
    expect(
      find.textContaining('Akses 365 hari · Khusus perpanjangan'),
      findsOneWidget,
    );

    await tester.tap(find.text('Bayar sekarang'));
    await tester.pumpAndSettle();

    expect((adapter.requests.last.data as Map)['package_id'], 9);
    expect(
      find.text('Paket perpanjangan hanya untuk pengguna lama.'),
      findsOneWidget,
    );
  });

  testWidgets('failed catalog offers a retry instead of static prices', (
    tester,
  ) async {
    var online = false;
    final repo = paymentRepository(
      FixtureAdapter(
        (_) => online
            ? jsonBody({
                'success': true,
                'data': [packageJson()],
              })
            : jsonBody({'message': 'down'}, 500),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(home: PricelistPage(repository: repo)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Rp'), findsNothing);

    online = true;
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Android + iPhone Bundle'), findsOneWidget);
  });
}
