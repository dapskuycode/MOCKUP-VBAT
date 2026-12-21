import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/subscription_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;
import 'pricelist_page_test.dart' show packageJson;

const free = {'has_access': true, 'state': 'accessible', 'expires_at': null};
const owned = {'has_access': true, 'state': 'accessible', 'expires_at': null};
const locked = {
  'has_access': false,
  'state': 'locked_entitlement',
  'expires_at': null,
};
const ended = {
  'has_access': false,
  'state': 'expired',
  'expires_at': '2027-01-01T12:00:00+07:00',
  'offer_renewal': true,
};
const running = {
  'has_access': true,
  'state': 'accessible',
  'expires_at': '2027-01-01T12:00:00+07:00',
};

ApiClient subscriptionApi({
  Map<String, dynamic> android = locked,
  Map<String, dynamic> iphone = locked,
  bool renewal = false,
}) => ApiClient(
  dio: Dio()
    ..httpClientAdapter = FixtureAdapter(
      (r) => r.path == '/entitlements/access'
          ? jsonBody({
              'success': true,
              'data': {
                'server_time': '2026-12-22T10:00:00+07:00',
                'access': {
                  'free_class': free,
                  'android': android,
                  'iphone': iphone,
                  'hardware_solution': locked,
                },
              },
            })
          : jsonBody({
              'success': true,
              'data': [
                // Cheaper than the renewal, so "cheapest package" is wrong.
                packageJson(id: 1, code: 'promo', extra: {'price': '50000.00'}),
                if (renewal)
                  packageJson(
                    id: 9,
                    code: 'perpanjangan-tahunan',
                    name: 'Perpanjangan Tahunan',
                    extra: {
                      'price': '100000.00',
                      'original_price': null,
                      'access_days': 365,
                      'renewal_only': true,
                    },
                  ),
              ],
            }),
    ),
);

void main() {
  setUp(() {
    SessionManager.isLoggedIn.value = true;
    SessionManager.isActiveMember.value = true;
    SessionManager.membershipNumberNotifier.value = 'KTA-7';
  });

  tearDown(() {
    SessionManager.isLoggedIn.value = false;
    SessionManager.isPremium.value = false;
    SessionManager.isActiveMember.value = false;
    SessionManager.membershipNumberNotifier.value = '';
  });

  Future<void> open(WidgetTester tester, ApiClient api) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 1200);
    addTearDown(tester.view.reset);
    final router = GoRouter(
      initialLocation: '/subscription',
      routes: [
        GoRoute(
          path: '/subscription',
          builder: (_, _) => SubscriptionPage(apiClient: api),
        ),
        GoRoute(
          path: '/checkout',
          builder: (_, state) => Scaffold(
            body: Text('checkout_${(state.extra as Map)['packageId']}'),
          ),
        ),
        GoRoute(
          path: '/pricelist',
          builder: (_, _) => const Scaffold(body: Text('pricelist_route')),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('expired access offers the renewal package and keeps the KTA', (
    tester,
  ) async {
    SessionManager.isPremium.value = true; // stale
    await open(
      tester,
      subscriptionApi(android: ended, iphone: ended, renewal: true),
    );
    expect(find.text('KTA-7 · Berlaku selamanya'), findsOneWidget);
    expect(find.text('Akses Berakhir'), findsOneWidget);
    expect(find.text('Berakhir 01/01/2027'), findsOneWidget);
    await tester.tap(find.text('Perpanjang Rp100.000/tahun'));
    await tester.pumpAndSettle();
    expect(find.text('checkout_9'), findsOneWidget);
  });

  testWidgets('a renewal is offered before the free period ends', (
    tester,
  ) async {
    SessionManager.isPremium.value = true;
    await open(
      tester,
      subscriptionApi(android: running, iphone: running, renewal: true),
    );
    expect(find.text('Aktif hingga 01/01/2027'), findsOneWidget);
    expect(find.text('Perpanjang Rp100.000/tahun'), findsOneWidget);
  });

  testWidgets('permanent access offers no renewal', (tester) async {
    SessionManager.isPremium.value = true;
    await open(
      tester,
      subscriptionApi(android: owned, iphone: owned, renewal: true),
    );
    expect(find.text('Akses selamanya'), findsOneWidget);
    expect(find.textContaining('erpanjang'), findsNothing);
    expect(find.text('Lihat paket belajar'), findsNothing);
  });

  testWidgets('one permanent class does not hide that the other one ends', (
    tester,
  ) async {
    SessionManager.isPremium.value = true;
    await open(
      tester,
      subscriptionApi(android: owned, iphone: running, renewal: true),
    );
    expect(
      find.text('Android: Akses selamanya\niPhone: Aktif hingga 01/01/2027'),
      findsOneWidget,
    );
    expect(find.text('Perpanjang Rp100.000/tahun'), findsOneWidget);
  });

  testWidgets('without a renewal package the button lists the packages', (
    tester,
  ) async {
    SessionManager.membershipNumberNotifier.value = '';
    await open(tester, subscriptionApi());
    expect(find.text('VBAT-XXXX-XXXX · KTA belum aktif'), findsOneWidget);
    expect(find.text('Belum Berlangganan'), findsOneWidget);
    expect(find.textContaining('Akses selamanya'), findsNothing);
    expect(find.textContaining('Rp50.000'), findsNothing);
    expect(find.textContaining('video offline'), findsNothing);
    expect(
      find.text('Simpan modul PDF untuk dibaca offline'),
      findsOneWidget,
    );
    await tester.tap(find.text('Lihat paket belajar'));
    await tester.pumpAndSettle();
    expect(find.text('pricelist_route'), findsOneWidget);
  });

  testWidgets('an unconfirmed alumnus learns why and can ask the admin', (
    tester,
  ) async {
    await open(
      tester,
      subscriptionApi(android: {...locked, 'reason': 'email_unverified'}),
    );
    expect(
      find.textContaining('Akun alumni Anda menunggu konfirmasi admin'),
      findsOneWidget,
    );
    expect(find.text('Hubungi admin'), findsOneWidget);
    expect(find.text('Lihat paket belajar'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await open(tester, subscriptionApi());
    expect(find.text('Hubungi admin'), findsNothing);
  });

  testWidgets('a failed load says so and can be retried', (tester) async {
    final api = subscriptionApi(android: owned, iphone: owned);
    final adapter = api.dio.httpClientAdapter as FixtureAdapter;
    final answer = adapter.respond;
    adapter.respond = (_) => jsonBody({'message': 'down'}, 500);
    await open(tester, api);
    expect(find.text('Belum Berlangganan'), findsNothing);
    adapter.respond = answer;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Akses selamanya'), findsOneWidget);
  });
}
