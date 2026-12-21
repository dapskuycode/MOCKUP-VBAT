import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/payment_status_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/subscription_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/widgets/kta_digital_card.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;
import 'lms_access_test.dart' show snapshot;
import 'payment_flow_test.dart' show transactionJson;
import 'pricelist_page_test.dart' show paymentRepository;
import 'subscription_page_test.dart' show subscriptionApi;

void main() {
  var active = false;

  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    active = false;
    SessionManager.dioFactoryOverride = (o) => Dio(o)
      ..httpClientAdapter = FixtureAdapter((r) {
        final me = profile(7);
        (me['data'] as Map)['is_active_member'] = active;
        return switch (r.path) {
          '/auth/me' => jsonBody(me),
          '/entitlements/access' => jsonBody(snapshot(android: true)),
          _ => jsonBody({'success': true}),
        };
      });
    AppConfigStore.dioOverride = Dio()
      ..httpClientAdapter = FixtureAdapter((_) => jsonBody({'data': {}}));
    await SessionManager.saveSession(token: 't', name: '', email: '');
  });

  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    AppConfigStore.dioOverride = null;
  });

  testWidgets('an inactive KTA does not read as active on the card', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: KtaDigitalCard())),
    );
    expect(find.text('KTA belum aktif'), findsOneWidget);
    expect(find.text('Seumur hidup'), findsNothing);
    expect(find.text('Anggota aktif VBAT Academy'), findsNothing);

    active = true;
    await tester.runAsync(SessionManager.fetchProfileFromBackend);
    await tester.pump();
    expect(find.text('Seumur hidup'), findsOneWidget);
    expect(find.text('KTA-7'), findsOneWidget);
  });

  testWidgets('an inactive KTA is not valid forever on the subscription page', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: SubscriptionPage(apiClient: subscriptionApi())),
    );
    await tester.pumpAndSettle();
    expect(find.text('KTA-7 · KTA belum aktif'), findsOneWidget);
    expect(find.textContaining('Berlaku selamanya'), findsNothing);
  });

  for (final isActive in [false, true]) {
    testWidgets('a paid order mentions the KTA only when active: $isActive', (
      tester,
    ) async {
      active = isActive;
      await tester.pumpWidget(
        MaterialApp(
          home: PaymentStatusPage(
            transactionId: 41,
            repository: paymentRepository(
              FixtureAdapter(
                (_) => jsonBody({
                  'success': true,
                  'data': transactionJson('settlement'),
                }),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pembayaran berhasil'), findsOneWidget);
      expect(
        find.textContaining('KTA digital kamu juga sudah aktif selamanya'),
        isActive ? findsOneWidget : findsNothing,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
