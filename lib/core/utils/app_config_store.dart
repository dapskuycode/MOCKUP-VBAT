import 'package:dio/dio.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

/// Cached runtime configuration & feature flags fetched from `GET /api/v1/app-config`.
class AppConfigStore {
  AppConfigStore._();

  static bool _loaded = false;
  static String supportWhatsapp = '62811268717';
  static String vipWhatsapp = '62811268717';
  static String communityWhatsapp = '62811268717';

  static Map<String, bool> features = {
    'payments_enabled': true,
    'show_transaction_history': true,
    'wishlist_enabled': true,
    'follow_enabled': false,
    'image_search_enabled': false,
    'discussion_enabled': false,
    'language_menu_enabled': false,
    'superadmin_mobile_menu': false,
  };

  static bool isEnabled(String key, {bool fallback = false}) =>
      features[key] ?? fallback;

  static Future<void> ensureLoaded({bool force = false}) async {
    if (_loaded && !force) return;
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/app-config');
      final data = res.data is Map ? res.data['data'] : null;
      if (data is Map) {
        final sWa = data['support_whatsapp']?.toString().trim() ?? '';
        final vWa = data['vip_whatsapp']?.toString().trim() ?? '';
        final cWa = data['community_whatsapp']?.toString().trim() ?? '';
        if (sWa.isNotEmpty) supportWhatsapp = sWa;
        if (vWa.isNotEmpty) vipWhatsapp = vWa;
        if (cWa.isNotEmpty) communityWhatsapp = cWa;

        if (data['features'] is Map) {
          final rawFeatures = data['features'] as Map;
          for (final entry in rawFeatures.entries) {
            if (entry.value is bool) {
              features[entry.key.toString()] = entry.value as bool;
            }
          }
        }
        _loaded = true;
      }
    } catch (_) {
      // Keep safe defaults when offline.
    }
  }
}
