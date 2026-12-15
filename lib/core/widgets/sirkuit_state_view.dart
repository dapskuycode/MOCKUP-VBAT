import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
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
    largeIllustration: true,
    title: 'Wishlist masih kosong',
    description:
        'Simpan produk dari toko mitra dengan ikon hati, nanti muncul di sini dikelompokkan per toko.',
    actionLabel: onExplore != null ? 'Jelajahi Belanja' : null,
    onAction: onExplore,
  );

  static Widget emptySearch(
    String query, {
    VoidCallback? onReset,
    VoidCallback? onPopularCategories,
  }) => SirkuitStateView(
    icon: SirkuitIconName.search,
    hue: SirkuitIconHue.blue,
    largeIllustration: true,
    title: '“$query” tidak ditemukan',
    description:
        'Coba kata lain atau lebih umum, misalnya “LCD Poco”. Periksa juga ejaan.',
    actionLabel: onReset != null ? 'Hapus pencarian' : null,
    onAction: onReset,
    secondaryActionLabel:
        onPopularCategories != null ? 'Lihat kategori populer' : null,
    onSecondaryAction: onPopularCategories,
  );

  static Widget emptyNotification() => const SirkuitStateView(
    icon: SirkuitIconName.bell,
    hue: SirkuitIconHue.blue,
    largeIllustration: true,
    title: 'Belum ada notifikasi',
    description:
        'Info kelas, pembayaran, dan promo mitra akan muncul di sini.',
  );

  /// State offline (`E4 Tidak ada koneksi`, Figma `41:3548`).
  static Widget offline({
    VoidCallback? onRetry,
    VoidCallback? onOpenOffline,
  }) => Builder(
    builder: (context) => SirkuitStateView(
      icon: SirkuitIconName.globe,
      hue: SirkuitIconHue.sky,
      largeIllustration: true,
      title: 'Kamu sedang offline',
      description:
          'Periksa Wi-Fi atau data seluler. Video yang sudah diunduh tetap bisa ditonton di Perpustakaan offline.',
      actionLabel: onRetry != null ? 'Coba lagi' : null,
      onAction: onRetry,
      secondaryActionLabel: 'Buka Perpustakaan offline',
      onSecondaryAction: onOpenOffline ??
          () => GoRouter.maybeOf(context)?.push('/offline-downloads'),
    ),
  );

  /// State gagal memuat dari server (`E5 Gagal memuat (server)`, Figma `41:3619`).
  static Widget serverError({
    String? message,
    int? statusCode,
    VoidCallback? onRetry,
    VoidCallback? onContactHelp,
  }) {
    final String baseMessage = message ??
        'Server sedang sibuk. Data kamu aman. Coba lagi beberapa saat lagi.';
    final String fullDescription =
        statusCode != null ? '$baseMessage (Kode: $statusCode)' : baseMessage;
    return Builder(
      builder: (context) => SirkuitStateView(
        icon: SirkuitIconName.info,
        hue: SirkuitIconHue.amber,
        largeIllustration: true,
        title: 'Ups, gagal memuat data',
        description: fullDescription,
        actionLabel: onRetry != null ? 'Coba lagi' : null,
        onAction: onRetry,
        secondaryActionLabel: 'Hubungi bantuan',
        onSecondaryAction: onContactHelp ??
            () => GoRouter.maybeOf(context)?.push('/help-center'),
      ),
    );
  }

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
