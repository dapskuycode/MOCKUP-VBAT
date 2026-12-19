import 'package:vbat_ponsel/core/utils/session_manager.dart';

/// Resolves an image/logo path from the VBAT backend API into a full URL or
/// valid local asset path.
///
/// Handles:
/// - Full URLs (`http://...`, `https://...`) → returned as-is
/// - Local Flutter assets (`assets/...`) → returned as-is
/// - Root-relative paths (`/storage/...`) → prepended with API origin
/// - Relative storage paths (`sponsors/logos/...`) → prepended with `<origin>/storage/`
String resolveMediaUrl(dynamic raw) {
  if (raw == null) return '';
  final String trimmed = raw.toString().trim();
  if (trimmed.isEmpty) return '';

  if (trimmed.startsWith('http://') ||
      trimmed.startsWith('https://') ||
      trimmed.startsWith('assets/')) {
    return trimmed;
  }

  final String origin = _apiOrigin();
  if (origin.isEmpty) return trimmed;

  if (trimmed.startsWith('/')) {
    return '$origin$trimmed';
  }
  if (trimmed.startsWith('storage/')) {
    return '$origin/$trimmed';
  }
  return '$origin/storage/$trimmed';
}

/// Extracts the sponsor/store logo URL from any product, campaign, or sponsor
/// map returned by the VBAT API (top-level or nested under `sponsor`).
String extractSponsorLogo(Map<String, dynamic>? data) {
  if (data == null) return '';

  final dynamic nestedSponsor = data['sponsor'];
  final Map<String, dynamic>? sponsorMap = nestedSponsor is Map
      ? Map<String, dynamic>.from(nestedSponsor)
      : null;

  final List<dynamic> candidates = [
    data['partner_logo'],
    data['sponsor_logo'],
    sponsorMap?['logo_url'],
    sponsorMap?['logo'],
    sponsorMap?['logo_path'],
    data['logo_url'],
    data['logo'],
    data['logo_path'],
  ];

  for (final candidate in candidates) {
    final resolved = resolveMediaUrl(candidate);
    if (resolved.isNotEmpty) return resolved;
  }
  return '';
}

String _apiOrigin() {
  final Uri? uri = Uri.tryParse(SessionManager.apiBaseUrl);
  if (uri == null || !uri.hasScheme || uri.host.isEmpty) return '';
  final String portPart = uri.hasPort &&
          !((uri.scheme == 'http' && uri.port == 80) ||
              (uri.scheme == 'https' && uri.port == 443))
      ? ':${uri.port}'
      : '';
  return '${uri.scheme}://${uri.host}$portPart';
}
