import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Konfigurasi Global Aplikasi & Environment
/// Mendukung konfigurasi aman saat build (via --dart-define) atau dinamis di runtime
class AppConfig {
  static const String appName = 'VBat Ponsel';
  static const String appVersion = '1.0.0';
  static const int buildNumber = 4;
  static const String androidStoreUrl =
      'https://play.google.com/store/apps/details?id=id.nawa.vbat.vbat_ponsel';
  static const String buildEnvironment = kReleaseMode ? 'production' : 'staging/local';

  /// SATU-SATUNYA tempat URL API default. Ganti ke domain HTTPS begitu tersedia
  /// (BUG-038). Selama masih HTTP, URL ini hanya jalan di build debug: build
  /// release/profile menolak cleartext (Android network security config, iOS ATS),
  /// jadi build rilis wajib memakai --dart-define=API_BASE_URL=https://...
  static const String _defaultApiUrl = 'http://157.173.97.6:8088/api/v1';
  static const String _prefKeyApiBaseUrl = 'custom_api_base_url';

  // Base URL yang dapat di-override melalui compile-time flag:
  // flutter build apk --dart-define=API_BASE_URL=https://<domain>/api/v1
  static String _apiBaseUrl = const String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: _defaultApiUrl,
  );

  static String get apiBaseUrl => _apiBaseUrl;

  /// Web OAuth client id; Google puts it in the ID token's `aud`. Empty means
  /// this build cannot sign in with Google. Tests may replace it.
  static String googleServerClientId = const String.fromEnvironment(
    'GOOGLE_SERVER_CLIENT_ID',
  );

  /// Release builds talk only to an HTTPS server; debug builds may use HTTP.
  /// `tool/build_release.ps1` and the release Gradle check enforce the same.
  static bool isAllowedBaseUrl(String url, {bool release = kReleaseMode}) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || uri.host.isEmpty) return false;
    return uri.isScheme('https') || (!release && uri.isScheme('http'));
  }

  /// Inisialisasi konfigurasi saat startup
  static Future<void> init({bool release = kReleaseMode}) async {
    // A release build uses only the address it was built with (T41).
    if (release) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final customUrl = prefs.getString(_prefKeyApiBaseUrl);
      if (customUrl != null && isAllowedBaseUrl(customUrl, release: false)) {
        _apiBaseUrl = customUrl;
      }
      debugPrint('[AppConfig] Initialized. Env: $buildEnvironment | API Base URL: $_apiBaseUrl');
    } catch (e) {
      debugPrint('[AppConfig] Error initializing config: $e');
    }
  }

  /// Override URL secara dinamis untuk pengujian staging/production
  static Future<void> setBaseUrl(String newUrl) async {
    if (!isAllowedBaseUrl(newUrl)) return;
    _apiBaseUrl = newUrl;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKeyApiBaseUrl, newUrl);
    } catch (e) {
      debugPrint('[AppConfig] Error saving custom URL: $e');
    }
  }
}
