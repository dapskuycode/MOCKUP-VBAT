import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final built = AppConfig.apiBaseUrl;

  tearDown(() async {
    await AppConfig.setBaseUrl(built);
    SharedPreferences.setMockInitialValues({});
  });

  group('isAllowedBaseUrl', () {
    test('a release build accepts only HTTPS with a host', () {
      expect(
        AppConfig.isAllowedBaseUrl('https://vbat.example/api/v1', release: true),
        isTrue,
      );
      for (final url in [
        'http://157.173.97.6:8088/api/v1',
        'http://vbat.example/api/v1',
        'https://',
        'vbat.example/api/v1',
        'ftp://vbat.example',
        '',
      ]) {
        expect(AppConfig.isAllowedBaseUrl(url, release: true), isFalse, reason: url);
      }
    });

    test('a debug build may use HTTP, but still needs a host', () {
      expect(
        AppConfig.isAllowedBaseUrl('http://10.0.2.2:8000/api/v1', release: false),
        isTrue,
      );
      expect(AppConfig.isAllowedBaseUrl('http://', release: false), isFalse);
      expect(AppConfig.isAllowedBaseUrl('javascript:x', release: false), isFalse);
    });
  });

  group('saved address', () {
    test('a release build ignores the address saved on the phone', () async {
      SharedPreferences.setMockInitialValues({
        'custom_api_base_url': 'https://attacker.example/api/v1',
      });
      await AppConfig.init(release: true);
      expect(AppConfig.apiBaseUrl, built);
    });

    test('a debug build uses a valid saved address', () async {
      SharedPreferences.setMockInitialValues({
        'custom_api_base_url': 'http://10.0.2.2:8000/api/v1',
      });
      await AppConfig.init(release: false);
      expect(AppConfig.apiBaseUrl, 'http://10.0.2.2:8000/api/v1');
    });

    test('an unusable saved address is ignored', () async {
      SharedPreferences.setMockInitialValues({'custom_api_base_url': 'x:y'});
      await AppConfig.init(release: false);
      expect(AppConfig.apiBaseUrl, built);
    });

    test('setBaseUrl refuses an address the build may not use', () async {
      await AppConfig.setBaseUrl('javascript:alert(1)');
      expect(AppConfig.apiBaseUrl, built);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('custom_api_base_url'), isNull);
    });
  });
}
