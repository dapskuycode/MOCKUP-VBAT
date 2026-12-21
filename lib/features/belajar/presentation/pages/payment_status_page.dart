import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';

enum PaymentResultStatus { success, pending, failed, closed, refunded }

class PaymentStatusPage extends StatefulWidget {
  final int transactionId;
  final String? redirectUrl;
  final String? packageTitle;
  final String? referenceNumber;
  final String? paymentMethod;
  final String? totalPrice;
  final bool fromCheckout;
  final PaymentRepository? repository;

  const PaymentStatusPage({
    super.key,
    required this.transactionId,
    this.redirectUrl,
    this.packageTitle,
    this.referenceNumber,
    this.paymentMethod,
    this.totalPrice,
    this.fromCheckout = false,
    this.repository,
  });

  /// Membuka halaman bayar Midtrans Snap; `false` bila tidak dapat dibuka.
  static Future<bool> openSnap(String? url) async {
    final uri = Uri.tryParse(url?.trim() ?? '');
    if (uri == null || uri.scheme != 'https') return false;
    try {
      return await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
    } catch (_) {
      return false;
    }
  }

  @override
  State<PaymentStatusPage> createState() => _PaymentStatusPageState();
}

class _PaymentStatusPageState extends State<PaymentStatusPage>
    with WidgetsBindingObserver {
  static const _pollEvery = Duration(seconds: 5);
  static const _maxPolls = 36; // 3 minutes

  PaymentResultStatus _status = PaymentResultStatus.pending;
  PaymentTransactionModel? _detail;
  late final Timer _poll;
  Future<bool>? _inFlight;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _poll = Timer.periodic(_pollEvery, (timer) {
      if (timer.tick >= _maxPolls) timer.cancel();
      _check();
    });
    _check();
  }

  @override
  void dispose() {
    _poll.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  /// `false` when the server gave no answer; the last known status then stays.
  Future<bool> _check() {
    if (_status != PaymentResultStatus.pending) return Future.value(true);
    return _inFlight ??= _fetch().whenComplete(() => _inFlight = null);
  }

  Future<bool> _fetch() async {
    try {
      final repo = widget.repository ?? PaymentRepository();
      final detail = await repo.fetchTransactionDetail(widget.transactionId);
      if (!mounted) return true;
      setState(() {
        _detail = detail;
        _status = switch (detail.status) {
          'settlement' => PaymentResultStatus.success,
          'failed' => PaymentResultStatus.failed,
          'refund' => PaymentResultStatus.refunded,
          _ when detail.canStartAgain => PaymentResultStatus.closed,
          _ => PaymentResultStatus.pending,
        };
      });
    } catch (_) {
      return false;
    }
    if (_status != PaymentResultStatus.pending) _poll.cancel();
    if (_status == PaymentResultStatus.success) {
      await SessionManager.fetchProfileFromBackend();
      if (mounted) setState(() {});
    }
    return true;
  }

  Future<void> _recheckStatus() async {
    setState(() => _checking = true);
    final answered = await _check();
    if (!mounted) return;
    setState(() => _checking = false);
    if (answered && _status != PaymentResultStatus.pending) return;
    _showMessage(
      answered
          ? 'Pembayaran masih menunggu konfirmasi dari Midtrans.'
          : 'Gagal memeriksa status transaksi di server.',
    );
  }

  Future<void> _continuePayment() async {
    final opened = await PaymentStatusPage.openSnap(_redirectUrl);
    if (!opened && mounted) _showMessage('Halaman pembayaran gagal dibuka.');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String? get _redirectUrl => _detail?.redirectUrl ?? widget.redirectUrl;

  void _payAgain({bool changeMethod = false}) {
    if (widget.fromCheckout) {
      context.pop(changeMethod);
    } else {
      context.pushReplacement(
        '/pricelist',
        extra: <String, dynamic>{'replacePending': changeMethod},
      );
    }
  }

  void _changeMethod() => _payAgain(changeMethod: true);

  void _goToLearningTab() {
    SessionManager.currentTabIndex.value = 2;
    context.go('/main');
  }

  void _goToKtaTab() {
    if (SessionManager.isLoggedIn.value) {
      SessionManager.currentTabIndex.value = 4;
      context.go('/main');
    } else {
      context.push('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final packageTitle =
        widget.packageTitle ?? _detail?.packageName ?? 'Paket belajar';
    final paymentMethod =
        widget.paymentMethod ?? _detail?.paymentMethodLabel ?? '-';
    final totalPrice =
        widget.totalPrice ??
        (_detail == null
            ? '-'
            : PaymentRepository.formatRupiah(_detail!.amount));

    final (
      IconData icon,
      Color iconColor,
      Color iconBg,
      String title,
      String subtitle,
      String primaryLabel,
      VoidCallback? onPrimary,
      String? secondaryLabel,
      VoidCallback? onSecondary,
    ) = switch (_status) {
      PaymentResultStatus.success => (
        Icons.check_circle_rounded,
        tokens.textSuccess,
        tokens.bgBrandSubtle,
        'Pembayaran berhasil',
        '$packageTitle sudah aktif.${SessionManager.hasPermanentMembership ? ' KTA digital kamu juga sudah aktif selamanya.' : ''}',
        'Mulai belajar',
        _goToLearningTab,
        'Lihat KTA saya',
        _goToKtaTab,
      ),
      PaymentResultStatus.pending => (
        Icons.schedule_rounded,
        tokens.textWarning,
        tokens.bgPromoSubtle,
        'Menunggu pembayaran',
        'Transaksi $packageTitle menunggu verifikasi server atau penyelesaian instruksi $paymentMethod.',
        'Lanjutkan pembayaran',
        _redirectUrl == null ? null : _continuePayment,
        'Ganti metode pembayaran',
        _changeMethod,
      ),
      PaymentResultStatus.failed => (
        Icons.cancel_rounded,
        tokens.textDanger,
        isDark ? const Color(0x2EF87171) : const Color(0xFFFEE2E2),
        _detail!.statusLabel,
        'Transaksi $packageTitle tidak dapat diselesaikan. Silakan coba lagi atau ganti metode pembayaran.',
        'Coba lagi',
        _payAgain,
        'Ganti metode pembayaran',
        _changeMethod,
      ),
      PaymentResultStatus.closed => (
        Icons.cancel_rounded,
        tokens.textDanger,
        isDark ? const Color(0x2EF87171) : const Color(0xFFFEE2E2),
        _detail!.statusLabel,
        'Pesanan $packageTitle sudah ditutup tanpa pembayaran. Mulai lagi dari daftar paket.',
        'Mulai lagi',
        () => context.pushReplacement('/pricelist'),
        null,
        null,
      ),
      PaymentResultStatus.refunded => (
        Icons.undo_rounded,
        tokens.textWarning,
        tokens.bgPromoSubtle,
        _detail!.statusLabel,
        'Dana untuk $packageTitle sudah dikembalikan.',
        'Kembali ke beranda',
        () => context.go('/main'),
        null,
        null,
      ),
    };

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(
              SirkuitSpacing.s24,
              64,
              SirkuitSpacing.s24,
              SirkuitSpacing.s24,
            ),
            child: SirkuitAdaptiveBody(
              maxWidth: 480,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                      border: isDark
                          ? Border.all(color: iconColor.withValues(alpha: 0.25))
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: Icon(icon, size: 64, color: iconColor),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.titleLg(tokens.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.bodyMd(tokens.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: isDark
                          ? Border.all(color: tokens.borderDefault)
                          : null,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _DetailRow(
                          label: 'No. referensi',
                          value:
                              widget.referenceNumber ??
                              _detail?.externalReference ??
                              '-',
                          tokens: tokens,
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        _DetailRow(
                          label: 'Metode',
                          value: paymentMethod,
                          tokens: tokens,
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        _DetailRow(
                          label: 'Total',
                          value: totalPrice,
                          tokens: tokens,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SirkuitButton(
                    label: primaryLabel,
                    onPressed: onPrimary,
                  ),
                  const SizedBox(height: 14),
                  if (_status == PaymentResultStatus.pending) ...[
                    SirkuitButton(
                      label: 'Periksa status pembayaran',
                      variant: SirkuitButtonVariant.secondary,
                      isLoading: _checking,
                      onPressed: _recheckStatus,
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (secondaryLabel != null)
                    SirkuitButton(
                      label: secondaryLabel,
                      variant: SirkuitButtonVariant.tertiary,
                      onPressed: onSecondary,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final SirkuitColors tokens;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: SirkuitTypography.bodySm(tokens.textSecondary),
          ),
        ),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: SirkuitTypography.labelMd(tokens.textPrimary),
          ),
        ),
      ],
    );
  }
}
