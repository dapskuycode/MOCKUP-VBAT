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

  /// True while the server refuses apps as old as this one.
  static final ValueNotifier<bool> updateRequired = ValueNotifier<bool>(false);

  /// Compares version numbers part by part; an unreadable minimum blocks nobody.
  static bool isOlder(String version, String minimum) {
    List<int>? parts(String v) {
      final numbers = v.split('+').first.split('.').map(int.tryParse).toList();
      return numbers.contains(null) ? null : numbers.nonNulls.toList();
    }

    final mine = parts(version);
    final least = parts(minimum);
    if (mine == null || least == null) return false;
    for (var i = 0; i < least.length; i++) {
      final own = i < mine.length ? mine[i] : 0;
      if (own != least[i]) return own < least[i];
    }
    return false;
  }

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

  /// Pak Tomi's number; the server sends it only to users with class access.
  static String? vipWhatsapp;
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

  /// Sign-in methods the server accepts besides e-mail and password.
  static List<String> authProviders = const [];

  /// The server accepts Google and this build knows its client id.
  static bool get googleSignInEnabled =>
      authProviders.contains('google') &&
      AppConfig.googleServerClientId.isNotEmpty;

  /// Forgets what belongs to the signed-in user, including replies still on
  /// their way.
  static void clearMemory() {
    _request++;
    _loaded = false;
    vipWhatsapp = null;
    revision.value++;
  }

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
        final vWa =
            data['vip_whatsapp']?.toString().replaceAll(RegExp(r'[^0-9]'), '') ??
            '';
        final cWa = data['community_whatsapp']?.toString().trim() ?? '';
        if (sWa.isNotEmpty) supportWhatsapp = sWa;
        vipWhatsapp = vWa.isEmpty ? null : vWa;
        if (cWa.isNotEmpty) communityWhatsapp = cWa;
        _publicWebUrl = _webUrl(data['public_web_url']);
        final providers = data['auth_providers'];
        authProviders = providers is List
            ? [for (final p in providers) '$p']
            : const [];
        updateRequired.value = isOlder(
          AppConfig.appVersion,
          '${data['min_app_version'] ?? ''}',
        );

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
