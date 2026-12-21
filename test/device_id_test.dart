import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    OfflineMediaManager.currentDeviceId = 'vbat-device-default';
  });

  test('each install gets its own device id and keeps it', () async {
    await OfflineMediaManager.init();
    final first = OfflineMediaManager.currentDeviceId;
    expect(first, matches(RegExp(r'^vbat-[0-9a-f]{32}$')));

    OfflineMediaManager.currentDeviceId = 'vbat-device-default';
    await OfflineMediaManager.init();
    expect(OfflineMediaManager.currentDeviceId, first);
  });

  group('Android backup', () {
    late Directory temp;
    setUp(() {
      temp = Directory.systemTemp.createTempSync('vbat-device-');
      OfflineMediaManager.storageRootOverride = Directory('${temp.path}/lms-offline-v3');
    });
    tearDown(() {
      OfflineMediaManager.storageRootOverride = null;
      OfflineMediaManager.currentDeviceId = 'vbat-device-default';
      temp.deleteSync(recursive: true);
    });

    test('the device id moves out of the preferences into a file that backup skips', () async {
      SharedPreferences.setMockInitialValues({
        'vbat_device_id': 'vbat-0123456789abcdef0123456789abcdef',
        'has_seen_onboarding': true,
      });
      await OfflineMediaManager.init();
      // The same id stays, so the server still knows this phone.
      expect(OfflineMediaManager.currentDeviceId, 'vbat-0123456789abcdef0123456789abcdef');
      final file = File('${temp.path}/vbat_device_id');
      expect(file.readAsStringSync(), 'vbat-0123456789abcdef0123456789abcdef');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('vbat_device_id'), isNull);
      expect(prefs.getBool('has_seen_onboarding'), isTrue);

      // A phone restored from a backup has the preferences but not the file.
      file.deleteSync();
      OfflineMediaManager.currentDeviceId = 'vbat-device-default';
      await OfflineMediaManager.init();
      expect(OfflineMediaManager.currentDeviceId, isNot('vbat-0123456789abcdef0123456789abcdef'));
    });

    test('backup rules skip only the device id, the offline vault and secure storage', () {
      final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      expect(manifest, contains('android:dataExtractionRules="@xml/data_extraction_rules"'));
      expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
      final legacy = File('android/app/src/main/res/xml/backup_rules.xml').readAsStringSync();
      final modern = File('android/app/src/main/res/xml/data_extraction_rules.xml').readAsStringSync();
      for (final rules in [legacy, modern]) {
        expect(rules, contains('<exclude domain="file" path="vbat_device_id"'));
        expect(rules, contains('<exclude domain="file" path="lms-offline-v3/"'));
        // Every file flutter_secure_storage 11.2.0 writes with the default
        // options: data, wrapped key, and both configuration files.
        for (final name in [
          'FlutterSecureStorage.xml',
          'FlutterSecureKeyStorage.xml',
          'FlutterSecureStorageConfiguration.xml',
          'FlutterSecureStorageConfiguration:FlutterSecureStorage.xml',
        ]) {
          expect(rules, contains('<exclude domain="sharedpref" path="$name"'));
        }
        // Theme, onboarding and other preferences are still backed up.
        expect(rules, isNot(contains('FlutterSharedPreferences')));
      }
      expect(RegExp('<cloud-backup').hasMatch(modern), isTrue);
      expect(RegExp('<device-transfer').hasMatch(modern), isTrue);
    });
  });
}
