import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';

import 'results_test.dart' show credential;

/// The real router: opening a certificate link by hand never shows made-up data.
void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    SessionManager.isLoggedIn.value = false;
  });

  Future<void> open(WidgetTester tester, String location) async {
    AppRouter.router.go(location);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: AppRouter.router),
    );
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  testWidgets('a scanned code without a working server shows a retry, no data', (
    tester,
  ) async {
    await open(tester, '/verify/AND-2026-00418');
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.textContaining('asli dan valid'), findsNothing);
    expect(find.text('Nama'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the completion page needs a real certificate', (tester) async {
    await open(tester, '/course-completed');
    expect(find.textContaining('Selamat'), findsNothing);
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the completion page shows the certificate it receives', (
    tester,
  ) async {
    AppRouter.router.go(
      '/course-completed',
      extra: {'certificate': credential(), 'courseId': 4},
    );
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: AppRouter.router),
    );
    await tester.pumpAndSettle();
    expect(find.text('Selamat, Siswa!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('nobody has a name before signing in', () {
    expect(SessionManager.userName, isEmpty);
  });
}