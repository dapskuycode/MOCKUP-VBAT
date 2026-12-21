import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:vbat_ponsel/core/utils/ad_link_handler.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';

enum SafeLinkKind { external, internal, rejected }

/// Satu pintu untuk membuka tautan yang datang dari server (iklan, sponsor,
/// notifikasi, wishlist). Hanya `https://` (dibuka di luar aplikasi) dan rute
/// internal `vbat://` yang diterima; skema lain (`http:`, `intent:`, `market:`,
/// `javascript:`, `file:`, ...) ditolak dan dicatat ke log (BUG-040).
class SafeLink {
  SafeLink._();

  static SafeLinkKind classify(String? raw) {
    final Uri? uri = Uri.tryParse((raw ?? '').trim());
    if (uri == null) return SafeLinkKind.rejected;
    if (uri.scheme == 'https' && uri.host.isNotEmpty) return SafeLinkKind.external;
    if (uri.scheme == 'vbat') return SafeLinkKind.internal;
    return SafeLinkKind.rejected;
  }

  /// Opens the WhatsApp chat with the admin.
  static Future<void> openSupport(BuildContext context) async {
    final number = AppConfigStore.supportWhatsapp.replaceAll(RegExp(r'\D'), '');
    if (!await open(null, 'https://wa.me/$number') && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka WhatsApp')),
      );
    }
  }

  /// Buka [raw]. Mengembalikan `true` bila tautan diteruskan.
  /// Rute `vbat://` butuh [context] yang masih terpasang.
  static Future<bool> open(BuildContext? context, String? raw) async {
    final String target = (raw ?? '').trim();
    switch (classify(target)) {
      case SafeLinkKind.external:
        try {
          return await launchUrl(Uri.parse(target), mode: LaunchMode.externalApplication);
        } catch (e) {
          debugPrint('[SafeLink] Failed to open $target: $e');
          return false;
        }
      case SafeLinkKind.internal:
        if (context == null || !context.mounted) {
          debugPrint('[SafeLink] No context for internal route: $target');
          return false;
        }
        await AdLinkHandler.open(context, target);
        return true;
      case SafeLinkKind.rejected:
        debugPrint('[SafeLink] Rejected link (only https:// and vbat:// allowed): $target');
        return false;
    }
  }
}
