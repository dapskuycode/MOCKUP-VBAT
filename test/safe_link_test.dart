import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';

void main() {
  group('SafeLink.classify (BUG-040)', () {
    test('allows https and vbat routes', () {
      expect(SafeLink.classify('https://shopee.co.id/x'), SafeLinkKind.external);
      expect(SafeLink.classify('  HTTPS://tokopedia.com/a '), SafeLinkKind.external);
      expect(SafeLink.classify('vbat://product/12'), SafeLinkKind.internal);
    });

    test('rejects every other scheme and garbage', () {
      for (final raw in [
        'http://shopee.co.id/x',
        'intent://scan/#Intent;scheme=zxing;end',
        'market://details?id=evil',
        'javascript:alert(1)',
        'file:///sdcard/a.html',
        'tel:123',
        'https:///no-host',
        'shopee.co.id',
        '',
        null,
      ]) {
        expect(SafeLink.classify(raw), SafeLinkKind.rejected, reason: '$raw');
      }
    });

    test('open returns false for rejected links without touching the platform', () async {
      expect(await SafeLink.open(null, 'javascript:alert(1)'), isFalse);
      expect(await SafeLink.open(null, 'vbat://shop'), isFalse); // no context
    });
  });
}
