import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/register_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter config;

  Future<void> serverSends(Map<String, dynamic> data) async {
    config.respond = (_) => jsonBody({'success': true, 'data': data});
    await AppConfigStore.ensureLoaded(force: true);
  }

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    SessionManager.dioFactoryOverride = (o) => Dio(o)
      ..httpClientAdapter = FixtureAdapter((_) => jsonBody({'success': true}));
    config = FixtureAdapter((_) => jsonBody({'success': true, 'data': {}}));
    AppConfigStore.dioOverride = Dio()..httpClientAdapter = config;
    AppConfig.googleServerClientId = 'web-client.apps.googleusercontent.com';
  });

  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    AppConfigStore.dioOverride = null;
    AppConfig.googleServerClientId = '';
  });

  group('sign-in methods follow auth_providers', () {
    Future<void> expectNoSocial(WidgetTester tester) async {
      for (final page in [const LoginPage(), const RegisterPage()]) {
        await tester.pumpWidget(MaterialApp(home: page));
        await tester.pump();
        expect(find.text('atau'), findsNothing);
        expect(find.textContaining('Google'), findsNothing);
        expect(find.byTooltip('Lanjutkan dengan Google'), findsNothing);
      }
    }

    testWidgets('a missing field shows no social button and no divider', (
      tester,
    ) async {
      await tester.runAsync(() => serverSends({}));
      await expectNoSocial(tester);
    });

    testWidgets('an empty list shows no social button and no divider', (
      tester,
    ) async {
      await tester.runAsync(() => serverSends({'auth_providers': []}));
      await expectNoSocial(tester);
    });

    testWidgets('google without a client id in the build shows nothing', (
      tester,
    ) async {
      AppConfig.googleServerClientId = '';
      await tester.runAsync(
        () => serverSends({
          'auth_providers': ['google'],
        }),
      );
      await expectNoSocial(tester);
    });

    testWidgets('google shows only the Google button', (tester) async {
      await tester.runAsync(
        () => serverSends({
          'auth_providers': ['google', 'facebook'],
        }),
      );
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await tester.pump();
      expect(find.text('atau'), findsOneWidget);
      expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
      for (final other in ['Apple', 'Facebook', 'WhatsApp']) {
        expect(find.textContaining(other), findsNothing);
      }

      await tester.pumpWidget(const MaterialApp(home: RegisterPage()));
      await tester.pump();
      expect(find.text('atau'), findsOneWidget);
      expect(find.byTooltip('Lanjutkan dengan Google'), findsOneWidget);
      for (final other in ['Apple', 'Facebook', 'WhatsApp']) {
        expect(find.byTooltip('Lanjutkan dengan $other'), findsNothing);
        expect(find.textContaining(other), findsNothing);
      }
    });

    testWidgets('the button disappears when the server switches it off', (
      tester,
    ) async {
      await tester.runAsync(
        () => serverSends({
          'auth_providers': ['google'],
        }),
      );
      await tester.pumpWidget(const MaterialApp(home: LoginPage()));
      await tester.pump();
      expect(find.text('Lanjutkan dengan Google'), findsOneWidget);
      await tester.runAsync(() => serverSends({'auth_providers': []}));
      await tester.pump();
      expect(find.text('Lanjutkan dengan Google'), findsNothing);
      expect(find.text('atau'), findsNothing);
    });
  });
}
