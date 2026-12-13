import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

export 'package:vbat_ponsel/core/widgets/sirkuit_components.dart'
    show SirkuitStateView;

/// Kumpulan state standar Design System Sirkuit (`E1–E8`):
/// Wishlist kosong, Pencarian kosong, Notifikasi kosong, Offline, Server error, Security notice.
class SirkuitStatePresets {
  static Widget emptyWishlist({VoidCallback? onExplore}) => SirkuitStateView(
    icon: SirkuitIconName.heart,
    hue: SirkuitIconHue.orange,
    title: 'Wishlist masih kosong',
    description:
        'Simpan alat dan sparepart favorit dari toko mitra sponsor di halaman Belanja.',
    actionLabel: onExplore != null ? 'Jelajahi Belanja' : null,
    onAction: onExplore,
  );

  static Widget emptySearch(String query, {VoidCallback? onReset}) =>
      SirkuitStateView(
        icon: SirkuitIconName.search,
        hue: SirkuitIconHue.blue,
        title: 'Tidak ada hasil untuk "$query"',
        description:
            'Coba kata kunci lain atau periksa kembali ejaan pencarianmu.',
        actionLabel: onReset != null ? 'Reset pencarian' : null,
        onAction: onReset,
      );

  static Widget emptyNotification() => const SirkuitStateView(
    icon: SirkuitIconName.bell,
    hue: SirkuitIconHue.blue,
    title: 'Belum ada notifikasi',
    description:
        'Pembaruan transaksi, pengingat belajar, dan informasi baru akan muncul di sini.',
  );

  static Widget offline({VoidCallback? onRetry}) => SirkuitStateView(
    icon: SirkuitIconName.globe,
    hue: SirkuitIconHue.amber,
    title: 'Tidak ada koneksi internet',
    description:
        'Periksa Wi-Fi atau data selulermu. Materi yang sudah diunduh tetap tersedia.',
    actionLabel: onRetry != null ? 'Coba lagi' : null,
    onAction: onRetry,
  );

  static Widget serverError({String? message, VoidCallback? onRetry}) =>
      SirkuitStateView(
        icon: SirkuitIconName.info,
        hue: SirkuitIconHue.amber,
        title: 'Gagal memuat data',
        description:
            message ?? 'Terjadi gangguan pada server. Silakan muat ulang.',
        actionLabel: onRetry != null ? 'Muat ulang' : null,
        onAction: onRetry,
      );

  static void showOfflineBannerSnackBar(BuildContext context, String message) {
    final tokens = ThemeManager.tokens(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: tokens.textPrimary,
        behavior: SnackBarBehavior.floating,
        content: Row(
          children: [
            Icon(Icons.wifi_off_rounded, color: tokens.badgePromo, size: 18),
            const SizedBox(width: SirkuitSpacing.s8),
            Expanded(
              child: Text(
                message,
                style: SirkuitTypography.bodySm(tokens.bgSurface),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Banner peringatan Super Secret Mode (`E8`).
  static Widget screenRecordingBanner(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return Container(
      padding: const EdgeInsets.all(SirkuitSpacing.s12),
      decoration: BoxDecoration(
        color: tokens.statusDanger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: tokens.statusDanger.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(
            Icons.security_rounded,
            color: tokens.statusDanger,
            size: 20,
          ),
          const SizedBox(width: SirkuitSpacing.s12),
          Expanded(
            child: Text(
              'Konten dilindungi Super Secret Mode. Screenshot dan perekaman layar dinonaktifkan.',
              style: SirkuitTypography.bodySm(tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
