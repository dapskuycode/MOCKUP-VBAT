import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/subscription_page.dart';

void main() {
  tearDown(() {
    SessionManager.isLoggedIn.value = false;
    SessionManager.isPremium.value = false;
    SessionManager.membershipNumberNotifier.value = '';
  });

  for (final (name, premium, kta, line) in [
    ('expired access keeps the KTA active', false, 'KTA-7', 'KTA-7 · Aktif'),
    (
      'access without a KTA does not claim one',
      true,
      '',
      'VBAT-XXXX-XXXX · KTA belum aktif',
    ),
  ]) {
    testWidgets(name, (tester) async {
      SessionManager.isLoggedIn.value = true;
      SessionManager.isPremium.value = premium;
      SessionManager.membershipNumberNotifier.value = kta;
      await tester.pumpWidget(const MaterialApp(home: SubscriptionPage()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text(line), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 1));
    });
  }
}
