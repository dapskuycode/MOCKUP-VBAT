import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_page.dart';

void main() {
  test('saving offline names the end of the license the server gave', () {
    // An alumni license ends with the access on 1 Jan 2027 23.59 WIB, not after 7 days.
    final message = savedOfflineMessage(DateTime.utc(2027, 1, 1, 16, 59));
    expect(message, contains('1 Jan 2027, 23.59 WIB'));
    expect(message, isNot(contains('7 hari')));
  });
}
