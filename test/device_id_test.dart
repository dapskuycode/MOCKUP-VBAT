import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('each install gets its own device id and keeps it', () async {
    await OfflineMediaManager.init();
    final first = OfflineMediaManager.currentDeviceId;
    expect(first, matches(RegExp(r'^vbat-[0-9a-f]{32}$')));

    OfflineMediaManager.currentDeviceId = 'vbat-device-default';
    await OfflineMediaManager.init();
    expect(OfflineMediaManager.currentDeviceId, first);
  });
}
