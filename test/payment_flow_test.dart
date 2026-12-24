import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/checkout_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/payment_status_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/pricelist_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/transaction_history_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;
import 'pricelist_page_test.dart' show packageJson, paymentRepository;

const snapUrl = 'https://app.sandbox.midtrans.com/snap/v4/redirection/abc';

Map<String, dynamic> transactionJson(String status, {int id = 41}) => {
  'id': id,
  'external_reference': 'VBAT-20261222-$id',
  'amount': '800000.00',
  'status': status,
  'payment_method': 'all',
  'package': {'id': 1, 'code': 'android', 'name': 'Kelas Android'},
  'midtrans_response': {'token': 'abc', 'redirect_url': snapUrl},
  'created_at': '2026-12-22T03:00:00.000000Z',
};

void main() {
  late FixtureAdapter api;
  late FixtureAdapter session;
  late String status;
  late List<String> launched;
  const channel = MethodChannel('plugins.flutter.io/url_launcher');

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    status = 'pending';
    launched = [];
    api = FixtureAdapter(
      (r) => r.method == 'POST'
          ? jsonBody({
              'success': true,
              'data': {
                'transaction_id': 41,
                'order_id': 'VBAT-20261222-41',
                'amount': 800000,
                'payment_method': 'all',
                'snap_token': 'abc',
                'redirect_url': snapUrl,
              },
            }, 201)
          : jsonBody({'success': true, 'data': transactionJson(status)}),
    );
    session = FixtureAdapter(
      (r) => jsonBody(
        r.path == '/auth/me'
            ? profile(7)
            : {'success': true, 'status': 'success', 'data': {}},
      ),
    );
    SessionManager.dioFactoryOverride = (o) =>
        Dio(o)..httpClientAdapter = session;
    AppConfigStore.dioOverride = Dio()
      ..httpClientAdapter = FixtureAdapter((_) => jsonBody({'data': {}}));
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'launch') {
            launched.add((call.arguments as Map)['url'] as String);
          }
          return true;
        });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    AppConfigStore.features['payments_enabled'] = true;
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    AppConfigStore.dioOverride = null;
  });

  Future<void> signIn(WidgetTester tester) async {
    await tester.runAsync(
      () => SessionManager.saveSession(token: 't', name: '', email: ''),
    );
    expect(SessionManager.isLoggedIn.value, isTrue);
    session.requests.clear();
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  }

  group('checkout', () {
    Future<void> open(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 1600);
      addTearDown(tester.view.reset);
      final repo = paymentRepository(api);
      final router = GoRouter(
        initialLocation: '/checkout',
        routes: [
          GoRoute(
            path: '/checkout',
            builder: (_, _) => CheckoutPage(
              packageId: 1,
              packageTitle: 'Kelas Android',
              packagePrice: 'Rp800.000',
              repository: repo,
            ),
          ),
          GoRoute(
            path: '/login',
            builder: (_, _) => const Scaffold(body: Text('login_route')),
          ),
          GoRoute(
            path: '/payment-status',
            builder: (_, state) => Scaffold(
              body: Text(
                'status_${(state.extra as Map)['transactionId']}',
              ),
            ),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await settle(tester);
    }

    testWidgets('a guest is sent to login without any request', (tester) async {
      await open(tester);
      await tester.tap(find.text('Bayar sekarang'));
      await settle(tester);
      expect(find.text('login_route'), findsOneWidget);
      expect(api.requests, isEmpty);
      await close(tester);
    });

    testWidgets('disabled payments offer the admin and create nothing', (
      tester,
    ) async {
      AppConfigStore.features['payments_enabled'] = false;
      await signIn(tester);
      await open(tester);
      expect(find.text('Bayar sekarang'), findsNothing);
      await tester.tap(find.text('Hubungi admin'));
      await settle(tester);
      expect(
        Uri.parse(launched.single).path,
        '/${AppConfigStore.supportWhatsapp}',
      );
      expect(api.requests, isEmpty);
      await close(tester);
    });

    testWidgets('an untouched name opens Snap and the status of the new id', (
      tester,
    ) async {
      await signIn(tester);
      await open(tester);
      expect(find.textContaining('Kartu kredit'), findsNothing);
      await tester.tap(find.text('Bayar sekarang'));
      await settle(tester);
      expect(session.requests, isEmpty);
      expect((api.requests.single.data as Map)['payment_method'], 'all');
      expect(launched, [snapUrl]);
      expect(find.text('status_41'), findsOneWidget);
      await close(tester);
    });

    testWidgets('an edited name is saved alone, before the transaction', (
      tester,
    ) async {
      await signIn(tester);
      await open(tester);
      await tester.enterText(find.byType(TextField), 'Budi Santoso');
      await tester.tap(find.text('QRIS / e-wallet'));
      await settle(tester);
      await tester.tap(find.text('Bayar sekarang'));
      await settle(tester);
      final saved = session.requests.firstWhere(
        (r) => r.path == '/user/demographics',
      );
      // Any other key, even null, would erase that profile field on the server.
      expect(saved.data, {'name': 'Budi Santoso'});
      expect((api.requests.single.data as Map)['payment_method'], 'qris');
      await close(tester);
    });

    testWidgets('a name that cannot be saved creates no transaction', (
      tester,
    ) async {
      await signIn(tester);
      session.respond = (_) => jsonBody({'message': 'down'}, 500);
      await open(tester);
      await tester.enterText(find.byType(TextField), 'Budi Santoso');
      await settle(tester);
      await tester.tap(find.text('Bayar sekarang'));
      await settle(tester);
      expect(api.requests, isEmpty);
      expect(find.textContaining('Nama belum tersimpan'), findsOneWidget);
      expect(find.text('Bayar sekarang'), findsOneWidget);
      await close(tester);
    });
  });

  group('one open order per package', () {
    List<Map> orders() => [
      for (final r in api.requests)
        if (r.method == 'POST') r.data as Map,
    ];

    Future<void> open(WidgetTester tester, String location) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 1600);
      addTearDown(tester.view.reset);
      final repo = paymentRepository(api);
      Map<String, dynamic> extraOf(GoRouterState s) =>
          s.extra as Map<String, dynamic>? ?? const {};
      final router = GoRouter(
        initialLocation: location,
        routes: [
          GoRoute(
            path: '/pricelist',
            builder: (_, s) => PricelistPage(
              replacePending: extraOf(s)['replacePending'] == true,
              repository: repo,
            ),
          ),
          GoRoute(
            path: '/checkout',
            builder: (_, s) => CheckoutPage(
              packageId: 1,
              packageTitle: 'Kelas Android',
              packagePrice: 'Rp800.000',
              replacePending: extraOf(s)['replacePending'] == true,
              repository: repo,
            ),
          ),
          GoRoute(
            path: '/payment-status',
            builder: (_, s) => PaymentStatusPage(
              transactionId: 41,
              paymentMethod: extraOf(s)['paymentMethod'] as String?,
              fromCheckout: extraOf(s)['fromCheckout'] == true,
              repository: repo,
            ),
          ),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await settle(tester);
    }

    Future<void> tap(WidgetTester tester, String label) async {
      await tester.tap(find.text(label));
      await settle(tester);
    }

    testWidgets('changing the method replaces the order, going back does not', (
      tester,
    ) async {
      await signIn(tester);
      await open(tester, '/checkout');
      await tap(tester, 'Bayar sekarang');
      expect(orders().single.containsKey('replace_pending'), isFalse);

      await tap(tester, 'Ganti metode pembayaran');
      await tap(tester, 'QRIS / e-wallet');
      await tap(tester, 'Bayar sekarang');
      expect(orders().last, {
        'package_id': 1,
        'payment_method': 'qris',
        'replace_pending': true,
      });

      await tester.binding.handlePopRoute();
      await settle(tester);
      await tap(tester, 'Bayar sekarang');
      expect(orders(), hasLength(3));
      expect(orders().last.containsKey('replace_pending'), isFalse);
      await close(tester);
    });

    testWidgets('changing the method from the history also replaces it', (
      tester,
    ) async {
      await signIn(tester);
      final answer = api.respond;
      api.respond = (r) => r.path == '/payment/packages'
          ? jsonBody({
              'success': true,
              'data': [packageJson(id: 1)],
            })
          : answer(r);
      await open(tester, '/payment-status');
      await tap(tester, 'Ganti metode pembayaran');
      await tap(tester, 'Lanjut ke pembayaran · Rp2.500.000');
      await tap(tester, 'Bayar sekarang');
      expect(orders().single['replace_pending'], isTrue);
      await close(tester);
    });

    testWidgets('an order the server reuses shows its own method', (
      tester,
    ) async {
      await signIn(tester);
      final answer = api.respond;
      api.respond = (r) => r.method == 'POST'
          ? jsonBody({
              'success': true,
              'data': {
                'transaction_id': 41,
                'order_id': 'VBAT-20261222-41',
                'amount': 800000,
                'payment_method': 'qris',
                'redirect_url': snapUrl,
              },
            })
          : answer(r);
      await open(tester, '/checkout');
      await tap(tester, 'Bayar sekarang');
      expect(launched, [snapUrl]);
      expect(find.text('QRIS / e-wallet'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a package that is already owned opens no payment page', (
      tester,
    ) async {
      const message = 'Kamu sudah memiliki semua kelas di paket ini.';
      await signIn(tester);
      api.respond = (_) => jsonBody({
        'success': false,
        'error': {'code': 'PACKAGE_ALREADY_OWNED'},
        'message': message,
      }, 422);
      await open(tester, '/checkout');
      await tap(tester, 'Bayar sekarang');
      expect(find.text(message), findsOneWidget);
      expect(launched, isEmpty);
      expect(find.byType(PaymentStatusPage), findsNothing);
      await close(tester);
    });

    testWidgets('the app routes hand the replacement on', (tester) async {
      await signIn(tester);
      AppRouter.router.go(
        '/pricelist',
        extra: <String, dynamic>{'replacePending': true},
      );
      await tester.pumpWidget(
        MaterialApp.router(routerConfig: AppRouter.router),
      );
      await settle(tester);
      expect(
        tester.widget<PricelistPage>(find.byType(PricelistPage)).replacePending,
        isTrue,
      );
      AppRouter.router.go(
        '/checkout',
        extra: <String, dynamic>{
          'packageId': 1,
          'title': 'Kelas Android',
          'price': 'Rp800.000',
          'replacePending': true,
        },
      );
      await settle(tester);
      expect(
        tester.widget<CheckoutPage>(find.byType(CheckoutPage)).replacePending,
        isTrue,
      );
      await close(tester);
    });
  });

  group('payment status', () {
    Future<void> open(WidgetTester tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(420, 1000);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: PaymentStatusPage(
            transactionId: 41,
            repository: paymentRepository(api),
          ),
        ),
      );
      await settle(tester);
    }

    testWidgets('polling turns pending into success and then stops', (
      tester,
    ) async {
      List<String> refreshes() => [
        for (final r in session.requests)
          if (r.path == '/auth/me' || r.path == '/entitlements/access') r.path,
      ];
      await signIn(tester);
      await open(tester);
      expect(refreshes(), isEmpty);
      expect(find.text('Menunggu pembayaran'), findsOneWidget);
      expect(find.text('VBAT-20261222-41'), findsOneWidget);
      expect(find.text('Rp800.000'), findsOneWidget);

      status = 'settlement';
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text('Pembayaran berhasil'), findsOneWidget);
      expect(refreshes(), ['/auth/me', '/entitlements/access']);

      final asked = api.requests.length;
      await tester.pump(const Duration(minutes: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(api.requests.length, asked);
      expect(refreshes(), hasLength(2));
      await close(tester);
    });

    testWidgets('polling ends after three minutes', (tester) async {
      await open(tester);
      for (var i = 0; i < 36; i++) {
        await tester.pump(const Duration(seconds: 5));
      }
      await settle(tester);
      final asked = api.requests.length;
      expect(asked, 37);
      await tester.pump(const Duration(minutes: 1));
      expect(api.requests.length, asked);
      expect(find.text('Menunggu pembayaran'), findsOneWidget);
      await close(tester);
    });

    testWidgets('polling ends when the page closes', (tester) async {
      await open(tester);
      await close(tester);
      final asked = api.requests.length;
      await tester.pump(const Duration(seconds: 30));
      expect(api.requests.length, asked);
    });

    testWidgets('returning to the app checks once right away', (tester) async {
      await open(tester);
      final asked = api.requests.length;
      status = 'settlement';
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(api.requests.length, asked + 1);
      expect(find.text('Pembayaran berhasil'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a failed poll keeps the pending status and recovers', (
      tester,
    ) async {
      await open(tester);
      final answer = api.respond;
      api.respond = (_) => jsonBody({'message': 'down'}, 500);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text('Menunggu pembayaran'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      api.respond = answer;
      status = 'expired';
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text('Kedaluwarsa'), findsOneWidget);
      await close(tester);
    });

    for (final ended in ['expired', 'cancelled']) {
      testWidgets('a payment that turns $ended while polling opens nothing', (
        tester,
      ) async {
        List<String> refreshes() => [
          for (final r in session.requests)
            if (r.path == '/auth/me' || r.path == '/entitlements/access')
              r.path,
        ];
        await signIn(tester);
        await open(tester);
        expect(find.text('Lanjutkan pembayaran'), findsOneWidget);

        status = ended;
        await tester.pump(const Duration(seconds: 5));
        await settle(tester);
        expect(find.text('Pembayaran berhasil'), findsNothing);
        expect(find.text('Lanjutkan pembayaran'), findsNothing);
        expect(find.text('Mulai lagi'), findsOneWidget);
        // No access refresh: only a settlement opens the class.
        expect(refreshes(), isEmpty);
        expect(SessionManager.isPremium.value, isFalse);

        // Polling has stopped, also when the app returns.
        final asked = api.requests.length;
        await tester.pump(const Duration(minutes: 1));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await settle(tester);
        expect(api.requests.length, asked);
        await close(tester);
      });
    }

    for (final (ended, label, again) in [
      ('refund', 'Dana dikembalikan', false),
      ('expired', 'Kedaluwarsa', true),
      ('cancelled', 'Dibatalkan', true),
      ('failed', 'Gagal', false),
    ]) {
      testWidgets('a $ended payment reads "$label"', (tester) async {
        status = ended;
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(420, 1000);
        addTearDown(tester.view.reset);
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => PaymentStatusPage(
                transactionId: 41,
                fromCheckout: true,
                repository: paymentRepository(api),
              ),
            ),
            GoRoute(
              path: '/pricelist',
              builder: (_, _) => const Scaffold(body: Text('pricelist_route')),
            ),
          ],
        );
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        await settle(tester);
        expect(find.text(label), findsOneWidget);
        expect(find.text('Coba lagi'), ended == 'failed' ? findsOneWidget : findsNothing);
        expect(find.text('Mulai lagi'), again ? findsOneWidget : findsNothing);
        if (again) {
          await tester.tap(find.text('Mulai lagi'));
          await settle(tester);
          expect(find.text('pricelist_route'), findsOneWidget);
        }
        await close(tester);
      });
    }

    testWidgets('a slow answer is not asked for again', (tester) async {
      final slow = Completer<ResponseBody>();
      api.respond = (_) => slow.future;
      await open(tester);
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(api.requests, hasLength(1));
      slow.complete(
        jsonBody({'success': true, 'data': transactionJson('settlement')}),
      );
      await settle(tester);
      expect(find.text('Pembayaran berhasil'), findsOneWidget);
      await close(tester);
    });

    testWidgets('a pending payment can be continued in Snap', (tester) async {
      await open(tester);
      await tester.tap(find.text('Lanjutkan pembayaran'));
      await settle(tester);
      expect(launched, [snapUrl]);
      await close(tester);
    });
  });

  testWidgets('a status link without a transaction opens the history', (
    tester,
  ) async {
    await signIn(tester);
    AppRouter.router.go('/payment-status');
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: AppRouter.router),
    );
    await settle(tester);
    expect(find.byType(PaymentStatusPage), findsNothing);
    expect(find.byType(TransactionHistoryPage), findsOneWidget);
    await close(tester);
  });
}
