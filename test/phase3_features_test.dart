import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/alumni_directory_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/settings_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

Widget _wrapRouter(Widget home) {
  ThemeManager.themeModeNotifier.value = ThemeMode.dark;
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(path: '/language', builder: (_, _) => const SizedBox()),
      GoRoute(path: '/login', builder: (_, _) => const SizedBox()),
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
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    SessionManager.isLoggedIn.value = false;
    SessionManager.currentToken = null;
  });

  test('SessionManager.deleteAccountWithApi sends current_password and clears session', () async {
    SessionManager.isLoggedIn.value = true;
    SessionManager.currentToken = 'test-token-123';

    String? receivedPassword;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter((options) async {
      if (options.method == 'DELETE' && options.path.endsWith('/auth/account')) {
        receivedPassword = (options.data as Map)['current_password']?.toString();
        return jsonBody({'success': true, 'message': 'Akun dihapus.'}, 200);
      }
      return jsonBody({'message': 'Not found'}, 404);
    });

    final res = await SessionManager.deleteAccountWithApi(
      currentPassword: 'MyPassword123',
      dioOverride: dio,
    );

    expect(res['success'], isTrue);
    expect(receivedPassword, 'MyPassword123');
    expect(SessionManager.isLoggedIn.value, isFalse);
  });

  testWidgets('SettingsPage loads and updates notification preferences via backend API', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);

    Map<String, dynamic>? lastPut;
    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter((options) async {
      if (options.method == 'GET' &&
          options.path.endsWith('/user/notification-preferences')) {
        return jsonBody({
          'success': true,
          'data': {
            'reminder': true,
            'transaction': true,
            'forum': true,
            'promo': false,
          },
        }, 200);
      }
      if (options.method == 'PUT' &&
          options.path.endsWith('/user/notification-preferences')) {
        lastPut = Map<String, dynamic>.from(options.data as Map);
        return jsonBody({'success': true, 'data': lastPut}, 200);
      }
      return jsonBody({'message': 'Not found'}, 404);
    });

    await tester.pumpWidget(
      _wrapRouter(SettingsPage(apiClient: ApiClient(dio: dio))),
    );
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byType(Switch).last);
    await tester.tap(find.byType(Switch).last);
    await tester.pumpAndSettle();

    expect(lastPut?['promo'], isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AlumniDirectoryPage renders live approved alumni shops from server', (
    WidgetTester tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(393, 852);
    addTearDown(tester.view.resetPhysicalSize);

    final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
    dio.httpClientAdapter = FixtureAdapter((options) async {
      if (options.path.endsWith('/alumni/shops')) {
        return jsonBody({
          'success': true,
          'data': [
            {
              'id': 7,
              'name': 'Quantum Alumni Service',
              'owner_name': 'Hendra',
              'address': 'Jl. Pandanaran 99, Semarang',
              'city': 'Jawa Tengah',
              'specialties': ['iPhone', 'Android'],
            },
          ],
        }, 200);
      }
      return jsonBody({'message': 'Not found'}, 404);
    });

    await tester.pumpWidget(
      _wrapRouter(AlumniDirectoryPage(apiClient: ApiClient(dio: dio))),
    );
    await tester.pumpAndSettle();

    expect(find.text('Quantum Alumni Service'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
