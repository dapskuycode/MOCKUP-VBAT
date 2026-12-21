import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/payment_status_page.dart';

class CheckoutPage extends StatefulWidget {
  final int packageId;
  final String packageTitle;
  final String packagePrice;
  final String? packageSummary;

  /// The user asked for another method, so their open order must be cancelled.
  final bool replacePending;
  final PaymentRepository? repository;

  const CheckoutPage({
    super.key,
    required this.packageId,
    required this.packageTitle,
    required this.packagePrice,
    this.packageSummary,
    this.replacePending = false,
    this.repository,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  static const _paymentMethods = [
    'Virtual Account (BCA, BNI, BRI, Mandiri)',
    'QRIS / e-wallet',
  ];

  late final TextEditingController _nameController;
  bool _confirmedPermanentName = true;
  int _selectedMethodIndex = 0;
  bool _submitting = false;
  late bool _replacePending = widget.replacePending;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: SessionManager.userName);
    AppConfigStore.revision.addListener(_onConfigChanged);
  }

  void _onConfigChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    AppConfigStore.revision.removeListener(_onConfigChanged);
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

  Future<void> _submitPayment() async {
    if (!SessionManager.isLoggedIn.value) {
      context.push('/login');
      return;
    }
    final repo = widget.repository ?? PaymentRepository();
    final name = _nameController.text.trim();
    CreatedTransactionResult? created;
    var error = 'Terjadi kesalahan jaringan saat memulai pembayaran.';
    setState(() => _submitting = true);
    try {
      if (name != SessionManager.userName &&
          !await SessionManager.syncNameToBackend(name)) {
        error =
            'Nama belum tersimpan, jadi transaksi belum dibuat. Periksa koneksi lalu coba lagi.';
      } else if (mounted) {
        created = await repo.createTransaction(
          packageId: widget.packageId,
          paymentMethod: _selectedMethodIndex == 0 ? 'all' : 'qris',
          replacePending: _replacePending,
        );
      }
    } on DioException catch (e) {
      final raw = e.response?.data;
      error = (raw is Map && raw['message'] is String)
          ? raw['message'] as String
          : 'Gagal membuat transaksi pembayaran. Silakan coba lagi.';
    } catch (_) {
      // Keeps the general network message.
    }
    if (!mounted) return;
    setState(() => _submitting = false);
    if (created == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
      return;
    }

    await PaymentStatusPage.openSnap(created.redirectUrl);
    if (!mounted) return;
    final changeMethod = await context.push<bool>(
      '/payment-status',
      extra: {
        'transactionId': created.transactionId,
        'redirectUrl': created.redirectUrl,
        'packageTitle': widget.packageTitle,
        'referenceNumber': created.orderId,
        'paymentMethod': PaymentRepository.methodLabel(created.paymentMethod),
        'totalPrice': PaymentRepository.formatRupiah(created.amount),
        'fromCheckout': true,
      },
    );
    _replacePending = changeMethod == true;
  }

  Future<void> _contactAdmin() async {
    final number = AppConfigStore.supportWhatsapp.replaceAll(RegExp(r'\D'), '');
    final opened = await SafeLink.open(null, 'https://wa.me/$number');
    if (!opened && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Gagal membuka WhatsApp')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final canSubmit =
        !SessionManager.isLoggedIn.value ||
        (_confirmedPermanentName && _nameController.text.trim().isNotEmpty);
    final payButton = AppConfigStore.isEnabled('payments_enabled', fallback: true)
        ? SirkuitButton(
            label: 'Bayar sekarang',
            isLoading: _submitting,
            onPressed: canSubmit ? _submitPayment : null,
          )
        : SirkuitButton(label: 'Hubungi admin', onPressed: _contactAdmin);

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
                    payButton,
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
                            payButton,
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
