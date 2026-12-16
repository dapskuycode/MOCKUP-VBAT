import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/native_security_service.dart';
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

  /// Snackbar standar Sirkuit (`E7 Snackbar & banner offline`, Figma `41:3817`, `41:3821`).
  static void showSnackBar(
    BuildContext context, {
    required String message,
    String? leadingSymbol,
    Color? backgroundColor,
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final Color resolvedBg = backgroundColor ??
        (isDark ? tokens.bgSurfaceRaised : const Color(0xFF0F141C));
    final bool hasCustomLightDarkBorder =
        isDark && backgroundColor == null;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: duration,
          backgroundColor: resolvedBg,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          elevation: 6,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: hasCustomLightDarkBorder
                ? BorderSide(color: tokens.borderDefault)
                : BorderSide.none,
          ),
          content: Row(
            children: [
              if (leadingSymbol != null) ...[
                Text(
                  leadingSymbol,
                  style: const TextStyle(
                    fontFamily: SirkuitTypography.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontFamily: SirkuitTypography.fontFamily,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                const SizedBox(width: 10),
                GestureDetector(
                  onTap: () {
                    ScaffoldMessenger.of(context).hideCurrentSnackBar();
                    onAction();
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 2,
                    ),
                    child: Text(
                      actionLabel,
                      style: const TextStyle(
                        fontFamily: SirkuitTypography.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7DD3FC),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
  }

  /// Snackbar sukses / info standar (`41:3817`: `'✓'`, `#0F141C`).
  static void showSuccessSnackBar(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 2),
  }) {
    showSnackBar(
      context,
      message: message,
      leadingSymbol: '✓',
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  /// Snackbar error standar (`41:3821`: `'!'`, `#B91C1C`).
  static void showErrorSnackBar(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 3),
  }) {
    showSnackBar(
      context,
      message: message,
      leadingSymbol: '!',
      backgroundColor: const Color(0xFFB91C1C),
      actionLabel: actionLabel,
      onAction: onAction,
      duration: duration,
    );
  }

  static void showOfflineBannerSnackBar(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    showSnackBar(
      context,
      message: message,
      leadingSymbol: '●',
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Banner status offline full-width (`E7 Banner offline`, Figma `41:3825`).
  static Widget offlineBanner({
    String message = 'Offline · menampilkan data terakhir',
    VoidCallback? onTap,
  }) {
    return Material(
      color: const Color(0xFF334155),
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: SirkuitSpacing.s16,
            vertical: SirkuitSpacing.s8,
          ),
          child: Row(
            children: [
              const Text(
                '●',
                style: TextStyle(
                  fontFamily: SirkuitTypography.fontFamily,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: SirkuitSpacing.s8),
              Expanded(
                child: Text(
                  message,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: SirkuitTypography.fontFamily,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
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

  /// Pelindung materi full-screen saat perekaman layar terdeteksi (`E8` · `91:5508`).
  static Widget screenRecordingShield({VoidCallback? onBack}) {
    return Builder(
      builder: (context) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: ColoredBox(
            color: const Color(0xFF05080D),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 36,
                    vertical: SirkuitSpacing.s24,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.videocam_off_rounded,
                          size: 40,
                          color: Colors.white,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Perekaman layar terdeteksi',
                          textAlign: TextAlign.center,
                          style: SirkuitTypography.titleMd(Colors.white),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Materi eksklusif disembunyikan selama layar direkam atau dibagikan. Hentikan perekaman untuk melanjutkan.',
                          textAlign: TextAlign.center,
                          style: SirkuitTypography.bodyMd(
                            const Color(0xCCFFFFFF),
                          ).copyWith(height: 20 / 14),
                        ),
                        const SizedBox(height: 10),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 300),
                          child: Text(
                            'Di Android, tangkapan layar materi otomatis berupa gambar hitam.',
                            textAlign: TextAlign.center,
                            style: SirkuitTypography.bodySm(
                              const Color(0x8CFFFFFF),
                            ).copyWith(height: 16 / 12),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed:
                                onBack ??
                                () => Navigator.of(context).maybePop(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1B4F9B),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.r12,
                                ),
                              ),
                              textStyle: SirkuitTypography.labelLg(Colors.white),
                            ),
                            child: const Text('Kembali ke silabus'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Overlay pelindung materi Super Secret Mode (`E8`) ketika perekaman layar aktif.
class ScreenRecordingGuard extends StatefulWidget {
  final Widget child;
  final bool enabled;
  final VoidCallback? onRecordingDetected;
  final VoidCallback? onBack;

  const ScreenRecordingGuard({
    super.key,
    required this.child,
    this.enabled = true,
    this.onRecordingDetected,
    this.onBack,
  });

  @override
  State<ScreenRecordingGuard> createState() => _ScreenRecordingGuardState();
}

class _ScreenRecordingGuardState extends State<ScreenRecordingGuard> {
  bool _notifiedWhileRecording = false;

  @override
  void initState() {
    super.initState();
    NativeSecurityService.ensureRecordingListener();
    NativeSecurityService.isScreenRecording.addListener(_onRecordingChanged);
    _syncRecordingCallback();
  }

  @override
  void didUpdateWidget(covariant ScreenRecordingGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled != widget.enabled) {
      _syncRecordingCallback();
    }
  }

  @override
  void dispose() {
    NativeSecurityService.isScreenRecording.removeListener(_onRecordingChanged);
    super.dispose();
  }

  void _onRecordingChanged() {
    if (!mounted) return;
    _syncRecordingCallback();
    setState(() {});
  }

  void _syncRecordingCallback() {
    final active =
        widget.enabled && NativeSecurityService.isScreenRecording.value;
    if (!active) {
      _notifiedWhileRecording = false;
      return;
    }
    if (!_notifiedWhileRecording && widget.onRecordingDetected != null) {
      _notifiedWhileRecording = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted &&
            widget.enabled &&
            NativeSecurityService.isScreenRecording.value) {
          widget.onRecordingDetected?.call();
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: NativeSecurityService.isScreenRecording,
      builder: (context, recording, _) {
        final blocked = widget.enabled && recording;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            widget.child,
            if (blocked)
              Positioned.fill(
                child: Semantics(
                  label: 'Pelindung materi',
                  child: SirkuitStatePresets.screenRecordingShield(
                    onBack: widget.onBack,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
