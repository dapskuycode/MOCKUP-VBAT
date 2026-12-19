import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

void main() {
  group('media_url helpers', () {
    test('resolveMediaUrl preserves full URLs and local assets', () {
      expect(
        resolveMediaUrl('https://cdn.example.com/logo.png'),
        'https://cdn.example.com/logo.png',
      );
      expect(
        resolveMediaUrl('assets/images/product_1.png'),
        'assets/images/product_1.png',
      );
      expect(resolveMediaUrl(null), '');
      expect(resolveMediaUrl('   '), '');
    });

    test('resolveMediaUrl resolves relative storage paths against API origin', () {
      final origin = Uri.parse(SessionManager.apiBaseUrl);
      final port = origin.hasPort &&
              !((origin.scheme == 'http' && origin.port == 80) ||
                  (origin.scheme == 'https' && origin.port == 443))
          ? ':${origin.port}'
          : '';
      final expectedOrigin = '${origin.scheme}://${origin.host}$port';

      expect(
        resolveMediaUrl('sponsors/logos/pragmafix.png'),
        '$expectedOrigin/storage/sponsors/logos/pragmafix.png',
      );
      expect(
        resolveMediaUrl('/storage/sponsors/logos/pragmafix.png'),
        '$expectedOrigin/storage/sponsors/logos/pragmafix.png',
      );
    });

    test('extractSponsorLogo reads top-level and nested sponsor logo fields', () {
      expect(
        extractSponsorLogo({
          'partner_logo': 'https://api.vbat.id/storage/sponsors/logos/a.png',
        }),
        'https://api.vbat.id/storage/sponsors/logos/a.png',
      );
      expect(
        extractSponsorLogo({
          'sponsor': {
            'id': 2,
            'name': 'Pragmafix Schematics',
            'logo_url': 'https://api.vbat.id/storage/sponsors/logos/pragmafix.png',
          },
        }),
        'https://api.vbat.id/storage/sponsors/logos/pragmafix.png',
      );
      expect(
        extractSponsorLogo({
          'sponsor': {'logo_path': 'sponsors/logos/pragmafix.png'},
        }),
        endsWith('/storage/sponsors/logos/pragmafix.png'),
      );
    });
  });
}
