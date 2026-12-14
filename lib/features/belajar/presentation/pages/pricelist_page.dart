import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class PricelistPage extends StatefulWidget {
  final String? highlightPackage;

  const PricelistPage({super.key, this.highlightPackage});

  @override
  State<PricelistPage> createState() => _PricelistPageState();
}

class _PricelistPageState extends State<PricelistPage> {
  late int _selectedIndex;

  static const _packages = [
    (
      title: 'Kelas Android',
      subtitle:
          'Materi Android + Hardware Solution Android · E-sertifikat Android',
      promoPrice: 'Rp800.000',
      normalPrice: 'Rp1.500.000',
      badge: null,
    ),
    (
      title: 'Kelas iPhone',
      subtitle:
          'Materi iPhone + Hardware Solution iPhone · E-sertifikat iPhone',
      promoPrice: 'Rp2.000.000',
      normalPrice: 'Rp3.500.000',
      badge: null,
    ),
    (
      title: 'Paket Bundling',
      subtitle:
          'Akses penuh semua kelas & HS · Sertifikat Android & iPhone',
      promoPrice: 'Rp2.500.000',
      normalPrice: 'Rp5.000.000',
      badge: 'PALING HEMAT',
    ),
  ];

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _selectedIndex = 2; // Default Paket Bundling (paling hemat)
    final req = widget.highlightPackage?.toLowerCase();
    if (req != null && req.isNotEmpty) {
      final idx = _packages.indexWhere(
        (p) => p.title.toLowerCase().contains(req),
      );
      if (idx != -1) _selectedIndex = idx;
    }
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  void _simulatePayment(String packageTitle, String price) {
    final tokens = ThemeManager.tokens(context);
    final orderId =
        'VBAT-ORD-${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(SirkuitSpacing.s24),
            child: SirkuitAdaptiveBody(
              maxWidth: 480,
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: tokens.borderStrong,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                      ),
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Row(
                    children: [
                      const SirkuitIconTile(
                        icon: SirkuitIconName.receipt,
                        hue: SirkuitIconHue.blue,
                        size: SirkuitIconTileSize.s40,
                      ),
                      const SizedBox(width: SirkuitSpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Checkout Paket Belajar',
                              style: SirkuitTypography.titleSm(
                                tokens.textPrimary,
                              ),
                            ),
                            Text(
                              'Order ID: $orderId',
                              style: SirkuitTypography.bodySm(
                                tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Container(
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    decoration: BoxDecoration(
                      color: tokens.bgCanvas,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: Border.all(color: tokens.borderDefault),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            packageTitle,
                            style: SirkuitTypography.labelLg(
                              tokens.textPrimary,
                            ),
                          ),
                        ),
                        Text(
                          price,
                          style: SirkuitTypography.priceMd(tokens.textPrice),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Container(
                    padding: const EdgeInsets.all(SirkuitSpacing.s12),
                    decoration: BoxDecoration(
                      color: tokens.bgBrandSubtle,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          size: 18,
                          color: tokens.textBrand,
                        ),
                        const SizedBox(width: SirkuitSpacing.s8),
                        Expanded(
                          child: Text(
                            'Status akses kelas diverifikasi langsung melalui server VBAT.',
                            style: SirkuitTypography.bodySm(tokens.textBrand),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s20),
                  SirkuitButton(
                    label: 'Periksa ketersediaan pembelian',
                    leading: const Icon(Icons.check_circle_rounded, size: 18),
                    onPressed: () {
                      Navigator.pop(ctx);
                      _executeSuccessfulPayment(packageTitle);
                    },
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  SirkuitButton(
                    label: 'Batalkan',
                    variant: SirkuitButtonVariant.secondary,
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Transaksi berstatus Pending / Batal. Akses kelas tetap terkunci.',
                          ),
                          backgroundColor: tokens.statusDanger,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _executeSuccessfulPayment(String package) async {
    final tokens = ThemeManager.tokens(context);
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    final pkg = package.toLowerCase();
    final activated = await SessionManager.activateMembershipOnBackend(pkg);

    if (!mounted) return;
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          activated
              ? 'Akses paket telah diperbarui dari server.'
              : 'Pembelian belum tersedia. Aktivasi menunggu verifikasi transaksi server.',
        ),
        backgroundColor: activated ? tokens.statusSuccess : tokens.textBrand,
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (activated) context.pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final selected = _packages[_selectedIndex];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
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
        body: Column(
          children: [
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(
                  SirkuitSpacing.s16,
                  SirkuitSpacing.s16,
                  SirkuitSpacing.s16,
                  SirkuitSpacing.s24,
                ),
                children: [
                  SirkuitAdaptiveBody(
                    maxWidth: 640,
                    padding: EdgeInsets.zero,
                    child: Column(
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
                              const SirkuitIcon(
                                SirkuitIconName.crown,
                                size: 20,
                              ),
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
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                border: Border(top: BorderSide(color: tokens.borderDefault)),
              ),
              child: SafeArea(
                top: false,
                minimum: const EdgeInsets.all(SirkuitSpacing.s16),
                child: SirkuitAdaptiveBody(
                  maxWidth: 640,
                  padding: EdgeInsets.zero,
                  child: SirkuitButton(
                    label: 'Lanjut ke pembayaran · ${selected.promoPrice}',
                    onPressed: () =>
                        _simulatePayment(selected.title, selected.promoPrice),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPackageCard(SirkuitColors tokens, int index) {
    final pkg = _packages[index];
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
                      pkg.title,
                      style: SirkuitTypography.titleSm(tokens.textPrimary),
                    ),
                  ),
                  if (pkg.badge != null)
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
                        pkg.badge!,
                        style: SirkuitTypography.labelSm(tokens.badgeOnPromo),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Text(
                pkg.subtitle,
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    pkg.promoPrice,
                    style: SirkuitTypography.priceLg(tokens.textPrimary),
                  ),
                  const SizedBox(width: SirkuitSpacing.s8),
                  Text(
                    pkg.normalPrice,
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
