import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    // A reply that is not what the app expects.
    SessionManager.dioFactoryOverride = (o) => Dio(o)
      ..httpClientAdapter = FixtureAdapter(
        (_) => jsonBody({'success': true, 'data': 'not-a-map', 'status': 'success'}),
      );
  });

  tearDown(() => SessionManager.dioFactoryOverride = null);

  test('a malformed server reply shows a plain Indonesian message', () async {
    final results = [
      await SessionManager.loginWithApi('a@b.test', 'rahasia123'),
      await SessionManager.registerWithApi(
        name: 'A',
        email: 'a@b.test',
        password: 'rahasia123',
        passwordConfirmation: 'rahasia123',
      ),
      await SessionManager.forgotPasswordWithApi('a@b.test'),
    ];
    for (final result in results) {
      final message = result['message']?.toString() ?? '';
      expect(message, isNot(contains('type ')));
      expect(message, isNot(contains('subtype')));
      expect(message, isNot(contains('Exception')));
    }
    expect(results.first['message'], 'Terjadi kesalahan. Coba lagi beberapa saat lagi.');
  });

  test('no screen puts an exception into its text', () {
    final raw = RegExp(r"""['"][^'"\n]*\$(e|error|err)\b[^'"\n]*['"]""");
    final offenders = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (raw.hasMatch(line) &&
            !line.contains('debugPrint') &&
            !(i > 0 && lines[i - 1].contains('debugPrint('))) {
          offenders.add('${file.path}:${i + 1}');
        }
      }
    }
    expect(offenders, isEmpty);
  });
}
