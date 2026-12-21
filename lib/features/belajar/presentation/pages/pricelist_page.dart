import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';

class PricelistPage extends StatefulWidget {
  final String? highlightPackage;
  final bool replacePending;
  final PaymentRepository? repository;

  const PricelistPage({
    super.key,
    this.highlightPackage,
    this.replacePending = false,
    this.repository,
  });

  @override
  State<PricelistPage> createState() => _PricelistPageState();
}

class _PricelistPageState extends State<PricelistPage> {
  int _selectedIndex = 0;
  List<PaymentPackageModel> _packages = const [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _loadPackages();
  }

  Future<void> _loadPackages() async {
    try {
      final repo = widget.repository ?? PaymentRepository();
      final packages = await repo.fetchPackages();
      if (!mounted) return;
      setState(() {
        _packages = packages;
        _selectedIndex = _initialIndex(packages);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = true;
      });
    }
  }

  void _retry() {
    setState(() {
      _loading = true;
      _failed = false;
    });
    _loadPackages();
  }

  int _initialIndex(List<PaymentPackageModel> packages) {
    final req = widget.highlightPackage?.toLowerCase() ?? '';
    final highlighted = req.isEmpty
        ? -1
        : packages.indexWhere(
            (p) => p.code == req || p.name.toLowerCase().contains(req),
          );
    if (highlighted != -1) return highlighted;
    final bundling = packages.indexWhere((p) => p.code == 'bundling');
    return bundling == -1 ? 0 : bundling;
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _goToCheckout(PaymentPackageModel package) async {
    final paid = await context.push<bool>(
      '/checkout',
      extra: {
        ...package.checkoutExtra,
        if (widget.replacePending) 'replacePending': true,
      },
    );
    if (paid == true && mounted) {
      context.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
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
            'Pilih Paket Belajar',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _failed
            ? SirkuitStatePresets.serverError(onRetry: _retry)
            : _packages.isEmpty
            ? const SirkuitStateView(
                icon: SirkuitIconName.crown,
                title: 'Belum ada paket',
                description: 'Paket belajar belum tersedia saat ini.',
              )
            : LayoutBuilder(
                builder: (context, constraints) {
                  final selected = _packages[_selectedIndex];
                  final payable = PaymentRepository.formatRupiah(
                    selected.payablePrice,
                  );
                  final strike = selected.strikePrice;
                  final bool isSplit =
                      constraints.maxWidth >= SirkuitBreakpoints.mediumMax;
                  final Widget packagesList = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(SirkuitSpacing.s12),
                        decoration: BoxDecoration(
                          color: tokens.bgBrandSubtle,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r12,
                          ),
                        ),
                        child: Row(
                          children: [
                            const SirkuitIcon(SirkuitIconName.crown, size: 20),
                            const SizedBox(width: SirkuitSpacing.s8),
                            Expanded(
                              child: Text(
                                'Alumni: akses gratis sampai Januari 2027. Paket di bawah untuk pembelian baru.',
                                style: SirkuitTypography.bodySm(
                                  tokens.textBrand,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      for (var i = 0; i < _packages.length; i++) ...[
                        _buildPackageCard(tokens, i),
                        if (i < _packages.length - 1)
                          const SizedBox(height: SirkuitSpacing.s12),
                      ],
                    ],
                  );

                  final Widget summaryPanel = Container(
                    padding: const EdgeInsets.all(SirkuitSpacing.s20),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: Border.all(color: tokens.borderDefault),
                      boxShadow: SirkuitShadows.card(isDark),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Ringkasan paket',
                          style: SirkuitTypography.titleSm(tokens.textPrimary),
                        ),
                        const SizedBox(height: SirkuitSpacing.s12),
                        Text(
                          selected.name,
                          style: SirkuitTypography.titleMd(tokens.textPrimary),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          selected.summary,
                          style: SirkuitTypography.bodySm(tokens.textSecondary),
                        ),
                        const SizedBox(height: SirkuitSpacing.s16),
                        Divider(height: 1, color: tokens.borderDefault),
                        const SizedBox(height: SirkuitSpacing.s16),
                        if (strike != null) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Harga normal',
                                style: SirkuitTypography.bodySm(
                                  tokens.textTertiary,
                                ),
                              ),
                              Text(
                                PaymentRepository.formatRupiah(strike),
                                style:
                                    SirkuitTypography.bodySm(
                                      tokens.textTertiary,
                                    ).copyWith(
                                      decoration: TextDecoration.lineThrough,
                                    ),
                              ),
                            ],
                          ),
                          const SizedBox(height: SirkuitSpacing.s8),
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              strike != null ? 'Harga promo' : 'Harga',
                              style: SirkuitTypography.labelLg(
                                tokens.textPrimary,
                              ),
                            ),
                            Text(
                              payable,
                              style: SirkuitTypography.priceLg(
                                tokens.textPrice,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SirkuitSpacing.s16),
                        SirkuitButton(
                          label: 'Lanjut ke pembayaran · $payable',
                          onPressed: () => _goToCheckout(selected),
                        ),
                      ],
                    ),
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
                                      primary: packagesList,
                                      secondary: summaryPanel,
                                    )
                                  : packagesList,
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
                              child: SirkuitButton(
                                label: 'Lanjut ke pembayaran · $payable',
                                onPressed: () => _goToCheckout(selected),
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

  Widget _buildPackageCard(SirkuitColors tokens, int index) {
    final pkg = _packages[index];
    final strike = pkg.strikePrice;
    final bool selected = _selectedIndex == index;

    return Material(
      color: selected ? tokens.bgBrandSubtle : tokens.bgSurface,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => setState(() => _selectedIndex = index),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.all(SirkuitSpacing.s16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
            border: Border.all(
              color: selected ? tokens.actionPrimary : tokens.borderDefault,
              width: selected ? 2 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    size: 22,
                    color: selected ? tokens.textBrand : tokens.textTertiary,
                  ),
                  const SizedBox(width: SirkuitSpacing.s8),
                  Expanded(
                    child: Text(
                      pkg.name,
                      style: SirkuitTypography.titleSm(tokens.textPrimary),
                    ),
                  ),
                  if (pkg.code == 'bundling')
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.badgePromo,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                      ),
                      child: Text(
                        'PALING HEMAT',
                        style: SirkuitTypography.labelSm(tokens.badgeOnPromo),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Text(
                pkg.summary,
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Wrap(
                spacing: SirkuitSpacing.s8,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    PaymentRepository.formatRupiah(pkg.payablePrice),
                    style: SirkuitTypography.priceLg(tokens.textPrice),
                  ),
                  if (strike != null)
                    Text(
                      PaymentRepository.formatRupiah(strike),
                      style: SirkuitTypography.bodySm(tokens.textTertiary)
                          .copyWith(
                            decoration: TextDecoration.lineThrough,
                            decorationColor: tokens.textTertiary,
                          ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
