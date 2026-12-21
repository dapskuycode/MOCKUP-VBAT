import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';

/// Cached runtime configuration & feature flags fetched from `GET /api/v1/app-config`.
class AppConfigStore {
  AppConfigStore._();

  @visibleForTesting
  static Dio? dioOverride;

  /// Bumped whenever the values below change, so open screens can rebuild.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static bool _loaded = false;
  static int _request = 0;

  static String? _publicWebUrl;

  /// Address of the public website, without a trailing slash.
  static String get publicWebUrl =>
      _publicWebUrl ?? Uri.parse(AppConfig.apiBaseUrl).origin;

  static String? _webUrl(Object? raw) {
    final url = raw?.toString().trim().replaceFirst(RegExp(r'/+$'), '');
    final uri = Uri.tryParse(url ?? '');
    if (uri == null || uri.host.isEmpty) return null;
    return uri.isScheme('https') || uri.isScheme('http') ? url : null;
  }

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
    final request = ++_request;
    try {
      final client = ApiClient(dio: dioOverride ?? Dio());
      final res = await client.get('/app-config');
      if (request != _request) return;
      final data = res.data is Map ? res.data['data'] : null;
      if (data is Map) {
        final sWa = data['support_whatsapp']?.toString().trim() ?? '';
        final vWa = data['vip_whatsapp']?.toString().trim() ?? '';
        final cWa = data['community_whatsapp']?.toString().trim() ?? '';
        if (sWa.isNotEmpty) supportWhatsapp = sWa;
        if (vWa.isNotEmpty) vipWhatsapp = vWa;
        if (cWa.isNotEmpty) communityWhatsapp = cWa;
        _publicWebUrl = _webUrl(data['public_web_url']);

        if (data['features'] is Map) {
          final rawFeatures = data['features'] as Map;
          for (final entry in rawFeatures.entries) {
            if (entry.value is bool) {
              features[entry.key.toString()] = entry.value as bool;
            }
          }
        }
        _loaded = true;
        revision.value++;
      }
    } catch (_) {
      // Keep safe defaults when offline.
    }
  }
}
