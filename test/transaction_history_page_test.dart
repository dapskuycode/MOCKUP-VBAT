import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/transaction_history_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;
import 'payment_flow_test.dart' show transactionJson;
import 'pricelist_page_test.dart' show paymentRepository;

Map<String, dynamic> historyJson(
  List<Map<String, dynamic>> items, {
  int page = 1,
  int lastPage = 1,
}) => {'current_page': page, 'data': items, 'last_page': lastPage};

String ref(int id) => 'VBAT-20261222-$id';

void main() {
  int pageOf(RequestOptions r) => r.queryParameters['page'] as int;

  Future<void> open(WidgetTester tester, FixtureAdapter adapter) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(420, 900);
    addTearDown(tester.view.reset);
    final repo = paymentRepository(adapter);
    final router = GoRouter(
      initialLocation: '/transaction-history',
      routes: [
        GoRoute(
          path: '/transaction-history',
          builder: (_, _) => TransactionHistoryPage(repository: repo),
        ),
        GoRoute(
          path: '/pricelist',
          builder: (_, _) => const Scaffold(body: Text('pricelist_route')),
        ),
        GoRoute(
          path: '/payment-status',
          builder: (context, state) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(),
              child: Text('status_${(state.extra as Map)['transactionId']}'),
            ),
          ),
        ),
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets('a failed load shows a retry and no sample transactions', (
    tester,
  ) async {
    final adapter = FixtureAdapter((_) => jsonBody({'message': 'down'}, 500));
    await open(tester, adapter);
    expect(find.textContaining('TRX-'), findsNothing);
    expect(find.textContaining('Rp'), findsNothing);
    expect(find.text('Belum ada transaksi'), findsNothing);
    expect(adapter.requests, hasLength(1));

    adapter.respond = (_) => jsonBody(historyJson([transactionJson('settlement')]));
    await tester.ensureVisible(find.text('Coba lagi'));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text(ref(41)), findsOneWidget);
    expect(find.text('Rp800.000'), findsOneWidget);
  });

  testWidgets('returning to the app reloads the open history', (tester) async {
    var status = 'pending';
    final adapter = FixtureAdapter(
      (_) => jsonBody(historyJson([transactionJson(status)])),
    );
    await open(tester, adapter);
    expect(find.text('Lanjutkan pembayaran'), findsOneWidget);
    status = 'settlement';
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan pembayaran'), findsNothing);
    expect(find.text(ref(41)), findsOneWidget);
    expect(adapter.requests.map(pageOf), [1, 1]);
  });

  testWidgets('a pending transaction opens its own status, then refreshes', (
    tester,
  ) async {
    var status = 'pending';
    final adapter = FixtureAdapter(
      (_) => jsonBody(historyJson([transactionJson(status)])),
    );
    await open(tester, adapter);
    await tester.tap(find.text('Lanjutkan pembayaran'));
    await tester.pumpAndSettle();
    expect(find.text('status_41'), findsOneWidget);

    status = 'settlement';
    await tester.tap(find.text('status_41'));
    await tester.pumpAndSettle();
    expect(find.text('Lanjutkan pembayaran'), findsNothing);
    expect(find.text(ref(41)), findsOneWidget);
  });

  for (final (status, label, again) in [
    ('refund', 'Dana dikembalikan', false),
    ('expired', 'Kedaluwarsa', true),
    ('cancelled', 'Dibatalkan', true),
    ('failed', 'Gagal', false),
  ]) {
    testWidgets('a $status transaction reads "$label"', (tester) async {
      await open(
        tester,
        FixtureAdapter((_) => jsonBody(historyJson([transactionJson(status)]))),
      );
      final pill = find.byType(SirkuitStatusPill);
      expect(find.descendant(of: pill, matching: find.text(label)), findsOneWidget);
      expect(find.text('Lanjutkan pembayaran'), findsNothing);
      expect(find.text('Mulai lagi'), again ? findsOneWidget : findsNothing);
      if (!again) return;
      await tester.tap(find.text('Mulai lagi'));
      await tester.pumpAndSettle();
      expect(find.text('pricelist_route'), findsOneWidget);
    });
  }

  testWidgets('scrolling loads page two once and drops repeated rows', (
    tester,
  ) async {
    // A purchase made in between shifts row 20 onto page two.
    final adapter = FixtureAdapter(
      (r) => pageOf(r) == 1
          ? jsonBody(
              historyJson([
                for (var i = 1; i <= 20; i++) transactionJson('settlement', id: i),
              ], lastPage: 2),
            )
          : jsonBody(
              historyJson([
                transactionJson('settlement', id: 20),
                transactionJson('settlement', id: 21),
              ], page: 2, lastPage: 2),
            ),
    );
    await open(tester, adapter);
    expect(adapter.requests.map(pageOf), [1]);
    await tester.fling(find.byType(ListView), const Offset(0, -6000), 5000);
    await tester.pumpAndSettle();
    await tester.fling(find.byType(ListView), const Offset(0, -6000), 5000);
    await tester.pumpAndSettle();
    expect(adapter.requests.map(pageOf), [1, 2]);
    expect(find.text(ref(20)), findsOneWidget);
    expect(find.text(ref(21)), findsOneWidget);
  });

  testWidgets('a filter looks for matches on later pages', (tester) async {
    final adapter = FixtureAdapter(
      (r) => jsonBody(
        historyJson(
          pageOf(r) == 1
              ? [
                  for (var i = 1; i <= 20; i++)
                    transactionJson('settlement', id: i),
                ]
              : [transactionJson('expired', id: 21)],
          page: pageOf(r),
          lastPage: 2,
        ),
      ),
    );
    await open(tester, adapter);
    await tester.ensureVisible(find.text('Gagal'));
    await tester.tap(find.text('Gagal'));
    await tester.pumpAndSettle();
    expect(find.text(ref(21)), findsOneWidget);
    expect(find.text('Belum ada transaksi'), findsNothing);
  });

  testWidgets('a failed second page keeps the list and waits for a retry', (
    tester,
  ) async {
    var online = false;
    final adapter = FixtureAdapter(
      (r) => pageOf(r) == 1
          ? jsonBody(historyJson([transactionJson('settlement')], lastPage: 2))
          : online
          ? jsonBody(
              historyJson(
                [transactionJson('settlement', id: 40)],
                page: 2,
                lastPage: 2,
              ),
            )
          : jsonBody({'message': 'down'}, 500),
    );
    await open(tester, adapter);
    expect(find.text(ref(41)), findsOneWidget);
    expect(adapter.requests.map(pageOf), [1, 2]);
    online = true;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text(ref(40)), findsOneWidget);
  });
}
