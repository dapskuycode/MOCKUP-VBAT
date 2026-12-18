import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/payment_status_page.dart';

class CheckoutPage extends StatefulWidget {
  final int? packageId;
  final String packageTitle;
  final String packagePrice;
  final String? packageSummary;
  final PaymentRepository? repository;

  const CheckoutPage({
    super.key,
    this.packageId,
    this.packageTitle = 'Paket Bundling',
    this.packagePrice = 'Rp2.500.000',
    this.packageSummary,
    this.repository,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const _paymentMethods = [
    'Virtual Account (BCA, BNI, BRI, Mandiri)',
    'QRIS / e-wallet',
    'Kartu kredit/debit',
  ];

  late final TextEditingController _nameController;
  bool _confirmedPermanentName = true;
  int _selectedMethodIndex = 0;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: SessionManager.userName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  String get _effectiveSummary {
    if (widget.packageSummary != null && widget.packageSummary!.isNotEmpty) {
      return widget.packageSummary!;
    }
    final title = widget.packageTitle.toLowerCase();
    if (title.contains('android')) {
      return 'Materi Android + Hardware Solution Android. E-sertifikat & KTA aktif otomatis.';
    }
    if (title.contains('iphone')) {
      return 'Materi iPhone + Hardware Solution iPhone. E-sertifikat & KTA aktif otomatis.';
    }
    return 'Akses penuh semua kelas & Hardware Solution. KTA aktif otomatis.';
  }

  String get _selectedMethodLabel {
    return switch (_selectedMethodIndex) {
      0 => 'Virtual Account',
      1 => 'QRIS / e-wallet',
      _ => 'Kartu kredit/debit',
    };
  }

  String get _selectedMethodCode {
    return switch (_selectedMethodIndex) {
      0 => 'va_bca',
      1 => 'qris',
      _ => 'all',
    };
  }

  Future<void> _submitPayment() async {
    final repo = widget.repository ?? PaymentRepository();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      int? resolvedPackageId = widget.packageId;
      if (resolvedPackageId == null) {
        final packages = await repo.fetchPackages();
        final needle = widget.packageTitle.toLowerCase();
        for (final pkg in packages) {
          if (pkg.name.toLowerCase().contains(needle) ||
              needle.contains(pkg.code.toLowerCase())) {
            resolvedPackageId = pkg.id;
            break;
          }
        }
        resolvedPackageId ??= packages.isNotEmpty ? packages.first.id : null;
      }

      if (resolvedPackageId == null) {
        if (!mounted) return;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Paket belajar belum tersedia di server.'),
          ),
        );
        return;
      }

      final created = await repo.createTransaction(
        packageId: resolvedPackageId,
        paymentMethod: _selectedMethodCode,
      );

      if (!mounted) return;
      Navigator.pop(context);

      final redirect = created.redirectUrl?.trim() ?? '';
      if (redirect.isNotEmpty) {
        final uri = Uri.tryParse(redirect);
        if (uri != null && uri.scheme == 'https') {
          await launchUrl(uri, mode: LaunchMode.inAppBrowserView);
        }
      }

      if (!mounted) return;
      final paid = await context.push<bool>(
        '/payment-status',
        extra: {
          'status': PaymentResultStatus.pending,
          'transactionId': created.transactionId,
          'redirectUrl': created.redirectUrl,
          'packageTitle': widget.packageTitle,
          'referenceNumber': created.orderId,
          'paymentMethod': _selectedMethodLabel,
          'totalPrice': PaymentRepository.formatRupiah(created.amount),
        },
      );

      if (paid == true && mounted) context.pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      final raw = e.response?.data;
      final msg = (raw is Map && raw['message'] is String)
          ? raw['message'] as String
          : 'Gagal membuat transaksi pembayaran. Silakan coba lagi.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    } catch (_) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Terjadi kesalahan jaringan saat memulai pembayaran.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final canSubmit =
        _confirmedPermanentName && _nameController.text.trim().isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle:
              isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          shape: isDark
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
          titleSpacing: 4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => context.pop(false),
          ),
          title: Text(
            'Checkout',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final bool isSplit =
                constraints.maxWidth >= SirkuitBreakpoints.mediumMax;
            final bool isDark = ThemeManager.isDark(context);

            final Widget packageSummaryCard = Container(
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                border: isDark ? Border.all(color: tokens.borderDefault) : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.packageTitle,
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _effectiveSummary,
                    style: SirkuitTypography.bodySm(tokens.textSecondary),
                  ),
                  if (isSplit) ...[
                    const SizedBox(height: SirkuitSpacing.s16),
                    Divider(height: 1, color: tokens.borderDefault),
                    const SizedBox(height: SirkuitSpacing.s16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total',
                          style: SirkuitTypography.bodyMd(tokens.textSecondary),
                        ),
                        Text(
                          widget.packagePrice,
                          style: SirkuitTypography.priceLg(tokens.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    SirkuitButton(
                      label: 'Bayar sekarang',
                      onPressed: canSubmit ? _submitPayment : null,
                    ),
                  ],
                ],
              ),
            );

            final Widget certificateFormCard = Container(
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                border: isDark ? Border.all(color: tokens.borderDefault) : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Konfirmasi data sertifikat',
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: 10),
                  SirkuitTextField(
                    controller: _nameController,
                    label: 'Nama lengkap (untuk sertifikat)',
                    hintText: 'Masukkan nama lengkap',
                    helperText: 'Nama dicetak permanen di sertifikat & KTA',
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () => setState(
                      () =>
                          _confirmedPermanentName = !_confirmedPermanentName,
                    ),
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            _confirmedPermanentName
                                ? Icons.check_box_rounded
                                : Icons.check_box_outline_blank_rounded,
                            size: 22,
                            color: _confirmedPermanentName
                                ? tokens.textBrand
                                : tokens.textTertiary,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Saya paham nama ini dicetak permanen di sertifikat & KTA.',
                              style: SirkuitTypography.bodySm(
                                tokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );

            final Widget paymentMethodsCard = Container(
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                border: isDark ? Border.all(color: tokens.borderDefault) : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Metode pembayaran',
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s8),
                  for (var i = 0; i < _paymentMethods.length; i++) ...[
                    InkWell(
                      onTap: () => setState(() => _selectedMethodIndex = i),
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            Icon(
                              _selectedMethodIndex == i
                                  ? Icons.radio_button_checked_rounded
                                  : Icons.radio_button_unchecked_rounded,
                              size: 20,
                              color: _selectedMethodIndex == i
                                  ? tokens.textBrand
                                  : tokens.textTertiary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _paymentMethods[i],
                                style: SirkuitTypography.bodyMd(
                                  tokens.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: SirkuitSpacing.s8),
                  ],
                  Text(
                    'Diproses aman oleh Midtrans',
                    style: SirkuitTypography.bodySm(tokens.textTertiary),
                  ),
                ],
              ),
            );

            final Widget stepBadgesRow = Wrap(
              spacing: 6,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _StepBadge(
                  number: '1',
                  label: 'Paket',
                  active: true,
                  tokens: tokens,
                ),
                _StepBadge(
                  number: '2',
                  label: 'Data sertifikat',
                  active: true,
                  tokens: tokens,
                ),
                _StepBadge(
                  number: '3',
                  label: 'Bayar',
                  active: false,
                  tokens: tokens,
                ),
              ],
            );

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      isSplit ? SirkuitSpacing.s24 : SirkuitSpacing.s16,
                      isSplit ? SirkuitSpacing.s24 : SirkuitSpacing.s16,
                      isSplit ? SirkuitSpacing.s24 : SirkuitSpacing.s16,
                      SirkuitSpacing.s24,
                    ),
                    children: [
                      SirkuitAdaptiveBody(
                        maxWidth: isSplit ? 1120 : 640,
                        padding: EdgeInsets.zero,
                        child: isSplit
                            ? SirkuitSplitLayout(
                                primaryFlex: 6,
                                secondaryFlex: 4,
                                spacing: SirkuitSpacing.s24,
                                primary: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    stepBadgesRow,
                                    const SizedBox(height: 14),
                                    certificateFormCard,
                                    const SizedBox(height: 14),
                                    paymentMethodsCard,
                                  ],
                                ),
                                secondary: packageSummaryCard,
                              )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  stepBadgesRow,
                                  const SizedBox(height: 14),
                                  packageSummaryCard,
                                  const SizedBox(height: 14),
                                  certificateFormCard,
                                  const SizedBox(height: 14),
                                  paymentMethodsCard,
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
                if (!isSplit)
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      border: Border(
                        top: BorderSide(color: tokens.borderDefault),
                      ),
                    ),
                    child: SafeArea(
                      top: false,
                      minimum: const EdgeInsets.all(SirkuitSpacing.s16),
                      child: SirkuitAdaptiveBody(
                        maxWidth: 640,
                        padding: EdgeInsets.zero,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Total',
                                  style: SirkuitTypography.bodyMd(
                                    tokens.textSecondary,
                                  ),
                                ),
                                Text(
                                  widget.packagePrice,
                                  style: SirkuitTypography.priceLg(
                                    tokens.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: SirkuitSpacing.s8),
                            SirkuitButton(
                              label: 'Bayar sekarang',
                              onPressed: canSubmit ? _submitPayment : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _StepBadge extends StatelessWidget {
  final String number;
  final String label;
  final bool active;
  final SirkuitColors tokens;

  const _StepBadge({
    required this.number,
    required this.label,
    required this.active,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: active ? tokens.actionPrimary : tokens.borderStrong,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: SirkuitTypography.labelSm(
              active ? tokens.actionOnPrimary : tokens.textOnBrand,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: SirkuitTypography.labelMd(
            active ? tokens.textPrimary : tokens.textTertiary,
          ),
        ),
      ],
    );
  }
}
