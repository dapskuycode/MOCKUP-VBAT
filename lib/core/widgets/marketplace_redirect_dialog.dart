import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

/// Dialog transisi saat mengalihkan ke marketplace eksternal (Figma P6 `89:5443`).
class MarketplaceRedirectDialog extends StatefulWidget {
  final String platform;
  final String? storeName;

  const MarketplaceRedirectDialog({
    super.key,
    required this.platform,
    this.storeName,
  });

  static Future<bool> show(
    BuildContext context, {
    required String platform,
    String? storeName,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      barrierColor: const Color(0x9E0F141C),
      builder: (ctx) => MarketplaceRedirectDialog(
        platform: platform,
        storeName: storeName,
      ),
    );
    return result == true;
  }

  @override
  State<MarketplaceRedirectDialog> createState() =>
      _MarketplaceRedirectDialogState();
}

class _MarketplaceRedirectDialogState extends State<MarketplaceRedirectDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        Navigator.of(context).pop(true);
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final bool isTokopedia = widget.platform.toLowerCase().contains('tokopedia');
    final Color brandColor = isTokopedia
        ? const Color(0xFF03AC0E)
        : const Color(0xFFEE4D2D);
    final Color trackColor = isTokopedia
        ? (isDark ? const Color(0xFF133A1D) : const Color(0xFFDDF5DF))
        : (isDark ? const Color(0xFF3E1C14) : const Color(0xFFFDE3DC));
    final String marketLogo = isTokopedia
        ? 'assets/images/tokopedia_logo.png'
        : 'assets/images/shopee_logo.png';
    final String ownerText =
        (widget.storeName != null && widget.storeName!.trim().isNotEmpty)
        ? 'toko ${widget.storeName!.trim()} di ${widget.platform}'
        : 'toko di ${widget.platform}';

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 329),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r24),
            border: isDark ? Border.all(color: tokens.borderDefault) : null,
            boxShadow: const [
              BoxShadow(
                color: Color(0x47000000),
                blurRadius: 40,
                offset: Offset(0, 16),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SirkuitSpacing.s24),
            child: AnimatedBuilder(
              animation: _controller,
              builder: (context, _) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.asset(
                            'assets/images/vbat_logo_simple.png',
                            width: 36,
                            height: 36,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Container(
                              width: 36,
                              height: 36,
                              color: tokens.bgBrandSubtle,
                              alignment: Alignment.center,
                              child: const SirkuitIcon(
                                SirkuitIconName.tools,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(3, (idx) {
                            final double phase = (_controller.value * 3 - idx)
                                .clamp(0.25, 1.0);
                            return Container(
                              width: 6,
                              height: 6,
                              margin: EdgeInsets.only(right: idx < 2 ? 4 : 0),
                              decoration: BoxDecoration(
                                color: brandColor.withValues(alpha: phase),
                                shape: BoxShape.circle,
                              ),
                            );
                          }),
                        ),
                        const SizedBox(width: 10),
                        Container(
                          width: 36,
                          height: 36,
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Image.asset(
                            marketLogo,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => Container(
                              color: trackColor,
                              alignment: Alignment.center,
                              child: const SirkuitIcon(
                                SirkuitIconName.shop,
                                size: 20,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    Text(
                      'Menghubungkan ke ${widget.platform}…',
                      textAlign: TextAlign.center,
                      style: SirkuitTypography.titleSm(tokens.textPrimary)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    Text(
                      'Kamu akan meninggalkan VBAT. Pembayaran & pengiriman diurus $ownerText.',
                      textAlign: TextAlign.center,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(
                        value: _controller.value,
                        minHeight: 4,
                        backgroundColor: trackColor,
                        valueColor: AlwaysStoppedAnimation<Color>(brandColor),
                      ),
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    SirkuitButton(
                      label: 'Batal',
                      variant: SirkuitButtonVariant.tertiary,
                      onPressed: () => Navigator.of(context).pop(false),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
