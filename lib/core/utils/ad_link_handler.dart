import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

/// Membuka tujuan yang diatur pada sebuah iklan.
///
/// Satu iklan bisa diarahkan ke mana saja. Tujuannya ditulis di kolom
/// `target_url` pada data iklan, dengan bentuk:
///
/// **Tautan luar** — dibuka di browser atau aplikasi lain:
/// - `https://shopee.co.id/produk-abc`
/// - `https://tokopedia.com/toko-mitra`
///
/// **Halaman di dalam aplikasi** — dibuka tanpa keluar dari aplikasi:
/// - `vbat://home` — tab Beranda
/// - `vbat://shop` — tab Shop
/// - `vbat://belajar` — tab Belajar
/// - `vbat://forum` — tab Forum
/// - `vbat://akun` — tab Akun
/// - `vbat://event` — halaman Event Diskon
/// - `vbat://best-deals` — halaman Best Deal
/// - `vbat://product/12` — halaman produk nomor 12
/// - `vbat://info/magang-1`  — halaman mitra nomor 5
///
/// Nama menu tanpa awalan juga diterima, misalnya `event` atau `best-deals`,
/// begitu pula `product:12` (bentuk siaran push dari admin).
/// Tautan luar hanya `https://` (lewat [SafeLink]). Tujuan yang tidak dikenali
/// diabaikan dan dicatat ke log, tidak dibuka (BUG-040).
class AdLinkHandler {
  AdLinkHandler._();

  /// Buka [raw] sebagai tujuan iklan.
  static Future<void> open(BuildContext context, String raw) async {
    final String target = raw.trim();
    if (target.isEmpty) return;

    final String lower = target.toLowerCase();

    // 1. Tautan luar: SafeLink membuka https dan menolak http.
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      await SafeLink.open(context, target);
      return;
    }

    // 2. Halaman di dalam aplikasi.
    String path = target;
    if (lower.startsWith('vbat://')) {
      path = target.substring('vbat://'.length);
    } else if (path.startsWith('/')) {
      path = path.substring(1);
    }

    path = path.replaceFirstMapped(
      RegExp(r'^([a-z-]+):(\d*)$'),
      (m) => '${m[1]}/${m[2]}',
    );

    final List<String> segments = path
        .split('/')
        .where((s) => s.trim().isNotEmpty)
        .toList(growable: false);

    final String name = (segments.isEmpty ? path : segments.first)
        .split('?')
        .first
        .toLowerCase()
        .trim();

    final String id = segments.length > 1
        ? segments[1].split('?').first.trim()
        : (_queryValue(target, 'id') ?? '');

    switch (name) {
      case 'home':
      case 'beranda':
      case 'main':
        _goTab(context, 0);
        return;
      case 'shop':
      case 'toko':
        _goTab(context, 1);
        return;
      case 'belajar':
      case 'learning':
      case 'kursus':
        _goTab(context, 2);
        return;
      case 'info':
        if (id.isEmpty) {
          _goTab(context, 3);
        } else {
          context.push('/info/$id');
        }
        return;
      case 'course':
      case 'courses':
        if (int.tryParse(id) != null) context.push('/courses/$id');
        return;
      case 'subscription':
        context.push('/subscription');
        return;
      case 'hardware-solution':
        context.push('/hardware-solution');
        return;
      case 'forum':
        _goTab(context, 3);
        return;
      case 'akun':
      case 'profil':
      case 'profile':
        _goTab(context, 4);
        return;
      case 'event':
      case 'event-diskon':
      case 'discount-event':
      case 'diskon':
      case 'promo':
        if (context.mounted) {
          final query = int.tryParse(id) == null ? '' : '?id=$id';
          context.push('/discount-event$query');
        }
        return;
      case 'best-deals':
      case 'best-deal':
      case 'bestdeal':
        if (context.mounted) context.push('/best-deals');
        return;
      case 'product':
      case 'produk':
      case 'product-detail':
        if (int.tryParse(id) != null) context.push('/product-detail?id=$id');
        return;
      case 'sponsor':
      case 'mitra':
      case 'sponsor-detail':
        if (int.tryParse(id) != null) context.push('/sponsor-detail?id=$id');
        return;
    }

    // 3. Tidak dikenali: abaikan, jangan dibuka.
    debugPrint('[AdLinkHandler] Ignored unknown ad target: $target');
  }

  /// Pindah ke tab bawah aplikasi.
  static void _goTab(BuildContext context, int index) {
    SessionManager.currentTabIndex.value = index;
    try {
      // Not GoRouterState: a tapped push passes the Navigator's own context,
      // which has no route of its own.
      final router = GoRouter.of(context);
      if (router.routerDelegate.currentConfiguration.uri.path != '/main') {
        router.go('/main');
      }
    } catch (_) {
      // Bila dipanggil di luar jangkauan router, perubahan tab tetap terpakai.
    }
  }

  static String? _queryValue(String url, String key) {
    try {
      final uri = Uri.parse(url.replaceFirst('vbat://', 'https://x/'));
      return uri.queryParameters[key];
    } catch (_) {
      return null;
    }
  }
}
