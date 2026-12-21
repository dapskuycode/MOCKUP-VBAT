import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/help_center_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/brand_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

Widget _wrapRouter(Widget home) {
  ThemeManager.themeModeNotifier.value = ThemeMode.dark;
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(path: '/brand-detail/:brandName', builder: (_, _) => const SizedBox()),
      GoRoute(path: '/subscription', builder: (_, _) => const SizedBox()),
    ],
  );
  return MaterialApp.router(
    theme: ThemeData.light(useMaterial3: true),
    darkTheme: ThemeData.dark(useMaterial3: true),
    themeMode: ThemeMode.dark,
    routerConfig: router,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('BrandPage renders live /device-brands catalog from server', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);

    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter((options) async {
      if (options.path.endsWith('/device-brands')) {
        return jsonBody({
          'success': true,
          'data': {
            'popular': [
              {'id': 1, 'name': 'NothingPhone', 'slug': 'nothingphone'},
            ],
            'all': [
              {'id': 1, 'name': 'NothingPhone', 'slug': 'nothingphone'},
            ],
          },
        }, 200);
      }
      return jsonBody({'message': 'Not found'}, 404);
    });

    await tester.pumpWidget(
      _wrapRouter(BrandPage(apiClient: ApiClient(dio: dio))),
    );
    await tester.pumpAndSettle();

    expect(find.text('NothingPhone'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('HelpCenterPage loads live /help/faqs from server', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);

    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter((options) async {
      if (options.path.endsWith('/help/faqs')) {
        return jsonBody({
          'success': true,
          'data': [
            {
              'id': 1,
              'category': 'Pembayaran',
              'question': 'Apakah pembayaran mendukung QRIS dan VA?',
              'answer': 'Ya, mendukung semua bank VA dan QRIS melalui Midtrans.',
            },
          ],
        }, 200);
      }
      return jsonBody({'message': 'Not found'}, 404);
    });

    await tester.pumpWidget(
      _wrapRouter(HelpCenterPage(apiClient: ApiClient(dio: dio))),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Apakah pembayaran mendukung QRIS dan VA?'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('HelpCenterPage shows no built-in answers when /help/faqs fails', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(393, 1400);
    addTearDown(tester.view.resetPhysicalSize);

    var fail = true;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter(
      (options) async => fail
          ? jsonBody({'message': 'Server error'}, 500)
          : jsonBody({
              'data': [
                {'question': 'Pertanyaan server', 'answer': 'Jawaban server'},
              ],
            }),
    );

    await tester.pumpWidget(
      _wrapRouter(HelpCenterPage(apiClient: ApiClient(dio: dio))),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('70%'), findsNothing);
    expect(find.textContaining('garansi'), findsNothing);
    expect(find.text('Coba lagi'), findsOneWidget);

    fail = false;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Pertanyaan server'), findsOneWidget);
    expect(find.text('Coba lagi'), findsNothing);
  });
}
