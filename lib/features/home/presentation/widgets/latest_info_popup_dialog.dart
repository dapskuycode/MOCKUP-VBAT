import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

/// Dialog pop-up info terbaru (1×/sesi) sesuai Figma `17:1502`.
class LatestInfoPopupDialog extends StatelessWidget {
  final String badgeLabel;
  final String title;
  final String description;
  final String imageAsset;
  final String? imageUrl;
  final String primaryLabel;
  final String dismissLabel;
  final VoidCallback onPrimaryTap;

  const LatestInfoPopupDialog({
    super.key,
    this.badgeLabel = 'BARU',
    this.title = 'Kelas iPhone modul Face ID sudah rilis',
    this.description =
        '8 materi baru + Hardware Solution Face ID untuk pemilik kelas iPhone & Bundling.',
    this.imageAsset = 'assets/images/popup_info_banner.png',
    this.imageUrl,
    this.primaryLabel = 'Lihat sekarang',
    this.dismissLabel = 'Nanti saja',
    required this.onPrimaryTap,
  });

  static Future<void> show(
    BuildContext context, {
    String? badgeLabel,
    String? title,
    String? description,
    String? imageUrl,
    String? category,
  }) {
    final resolvedTitle = title ?? 'Kelas iPhone modul Face ID sudah rilis';
    final resolvedDescription =
        description ??
        '8 materi baru + Hardware Solution Face ID untuk pemilik kelas iPhone & Bundling.';

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Info Terbaru',
      barrierColor: ThemeManager.isDark(context)
          ? const Color(0x9E0F141C)
          : const Color(0x8C0F141C),
      transitionDuration: const Duration(milliseconds: 260),
      transitionBuilder: (ctx, anim, secondAnim, child) {
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1.0).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOut),
            ),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, anim, secondAnim) {
        return LatestInfoPopupDialog(
          badgeLabel: badgeLabel ?? 'BARU',
          title: resolvedTitle,
          description: resolvedDescription,
          imageUrl: imageUrl,
          onPrimaryTap: () {
            Navigator.of(ctx).pop();
            if (GoRouter.maybeOf(context) != null) {
              context.push(
                '/forum-detail',
                extra: {
                  'category': category ?? 'Pembaruan Kelas',
                  'title': resolvedTitle,
                  'content': resolvedDescription,
                  'date': 'Baru saja',
                  'imageAsset': 'assets/images/popup_info_banner.png',
                  'actionLabel': 'Buka kelas sekarang',
                },
              );
            }
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final double cardWidth =
        (MediaQuery.sizeOf(context).width - 64).clamp(280.0, 360.0);

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: cardWidth,
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: BorderRadius.circular(24),
                    border: isDark
                        ? Border.all(color: tokens.borderDefault)
                        : null,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0x290F172A),
                        blurRadius: 32,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        height: 180,
                        width: double.infinity,
                        child: _buildHeroImage(tokens),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.statusSuccess,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                badgeLabel,
                                style: SirkuitTypography.labelSm(
                                  tokens.badgeOnPromo,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              title,
                              style: SirkuitTypography.titleMd(
                                tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              description,
                              style: SirkuitTypography.bodyMd(
                                tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SirkuitButton(
                              label: primaryLabel,
                              onPressed: onPrimaryTap,
                            ),
                            const SizedBox(height: 8),
                            SirkuitButton(
                              label: dismissLabel,
                              variant: SirkuitButtonVariant.tertiary,
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Material(
                  color: tokens.bgSurface,
                  shape: const CircleBorder(),
                  elevation: 4,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    customBorder: const CircleBorder(),
                    child: SizedBox(
                      width: 40,
                      height: 40,
                      child: Icon(
                        Icons.close_rounded,
                        size: 22,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroImage(SirkuitColors tokens) {
    final fallback = Image.asset(
      imageAsset,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => Container(
        color: tokens.bgBrandSubtle,
        alignment: Alignment.center,
        child: const SirkuitIcon(SirkuitIconName.megaphone, size: 48),
      ),
    );

    if (imageUrl != null && imageUrl!.startsWith('http')) {
      return Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
    return fallback;
  }
}
