import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';

enum PaymentResultStatus { success, pending, failed }

class PaymentStatusPage extends StatefulWidget {
  final PaymentResultStatus initialStatus;
  final int? transactionId;
  final String? redirectUrl;
  final String packageTitle;
  final String referenceNumber;
  final String paymentMethod;
  final String totalPrice;
  final PaymentRepository? repository;

  const PaymentStatusPage({
    super.key,
    this.initialStatus = PaymentResultStatus.success,
    this.transactionId,
    this.redirectUrl,
    this.packageTitle = 'Paket Bundling',
    this.referenceNumber = 'TRX-001234',
    this.paymentMethod = 'BCA Virtual Account',
    this.totalPrice = 'Rp2.500.000',
    this.repository,
  });

  @override
  State<PaymentStatusPage> createState() => _PaymentStatusPageState();
}

class _PaymentStatusPageState extends State<PaymentStatusPage> {
  late PaymentResultStatus _status;
  bool _checking = false;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus;
  }

  Future<void> _recheckStatus() async {
    if (_checking) return;
    setState(() => _checking = true);
    final tokens = ThemeManager.tokens(context);

    if (widget.transactionId != null) {
      try {
        final repo = widget.repository ?? PaymentRepository();
        final detail = await repo.fetchTransactionDetail(widget.transactionId!);
        final nextStatus = switch (detail.status) {
          'settlement' => PaymentResultStatus.success,
          'failed' || 'cancelled' || 'expired' || 'refund' =>
            PaymentResultStatus.failed,
          _ => PaymentResultStatus.pending,
        };
        if (nextStatus == PaymentResultStatus.success) {
          await SessionManager.fetchProfileFromBackend();
        }
        if (!mounted) return;
        setState(() {
          _checking = false;
          _status = nextStatus;
        });
        if (nextStatus == PaymentResultStatus.pending) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text(
                'Pembayaran masih menunggu konfirmasi dari Midtrans.',
              ),
              backgroundColor: tokens.textBrand,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() => _checking = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memeriksa status transaksi di server.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }

    final activated = await SessionManager.activateMembershipOnBackend(
      widget.packageTitle.toLowerCase(),
    );
    if (!mounted) return;
    setState(() {
      _checking = false;
      if (activated) {
        _status = PaymentResultStatus.success;
      }
    });
    if (!activated) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Pembelian belum tersedia. Aktivasi menunggu verifikasi transaksi server.',
          ),
          backgroundColor: tokens.textBrand,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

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

    final (
      IconData icon,
      Color iconColor,
      Color iconBg,
      String title,
      String subtitle,
      String primaryLabel,
      VoidCallback? onPrimary,
      String secondaryLabel,
      VoidCallback onSecondary,
    ) = switch (_status) {
      PaymentResultStatus.success => (
        Icons.check_circle_rounded,
        tokens.textSuccess,
        tokens.bgBrandSubtle,
        'Pembayaran berhasil',
        '${widget.packageTitle} sudah aktif. KTA digital kamu juga sudah aktif selamanya.',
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
        'Transaksi ${widget.packageTitle} menunggu verifikasi server atau penyelesaian instruksi ${widget.paymentMethod}.',
        'Periksa status pembayaran',
        _checking ? null : _recheckStatus,
        'Ganti metode pembayaran',
        () => context.pop(false),
      ),
      PaymentResultStatus.failed => (
        Icons.cancel_rounded,
        tokens.textDanger,
        isDark ? const Color(0x2EF87171) : const Color(0xFFFEE2E2),
        'Pembayaran gagal',
        'Transaksi ${widget.packageTitle} tidak dapat diselesaikan. Silakan coba lagi atau ganti metode pembayaran.',
        'Coba lagi',
        () => context.pop(false),
        'Ganti metode pembayaran',
        () => context.pop(false),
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
                          value: widget.referenceNumber,
                          tokens: tokens,
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        _DetailRow(
                          label: 'Metode',
                          value: widget.paymentMethod,
                          tokens: tokens,
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        _DetailRow(
                          label: 'Total',
                          value: widget.totalPrice,
                          tokens: tokens,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  SirkuitButton(
                    label: primaryLabel,
                    isLoading: _checking,
                    onPressed: onPrimary,
                  ),
                  const SizedBox(height: 14),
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
