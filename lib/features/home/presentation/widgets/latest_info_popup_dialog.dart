import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';

/// Dialog pop-up info unggulan sesuai Figma `17:1502`, sekali per informasi.
class LatestInfoPopupDialog extends StatelessWidget {
  static const String _seenKey = 'last_featured_info_id';

  final InfoItem item;
  final VoidCallback onPrimaryTap;

  const LatestInfoPopupDialog({
    super.key,
    required this.item,
    required this.onPrimaryTap,
  });

  /// Shows the newest featured info unless this device already showed it.
  static Future<void> showFeatured(
    BuildContext context, {
    InfoRepository? repository,
  }) async {
    final InfoItem item;
    final SharedPreferences prefs;
    try {
      final featured = await (repository ?? InfoRepository()).listPublished(
        featuredOnly: true,
      );
      prefs = await SharedPreferences.getInstance();
      if (featured.isEmpty || featured.first.id == prefs.getInt(_seenKey)) {
        return;
      }
      item = featured.first;
    } catch (_) {
      return;
    }
    // The user may have opened something else in the meantime; ask next time.
    if (!context.mounted || ModalRoute.of(context)?.isCurrent == false) return;
    await prefs.setInt(_seenKey, item.id);
    if (context.mounted) await _show(context, item);
  }

  static Future<void> _show(BuildContext context, InfoItem item) {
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
          item: item,
          onPrimaryTap: () {
            Navigator.of(ctx).pop();
            context.push('/info/${item.slug}');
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
                                'BARU',
                                style: SirkuitTypography.labelSm(
                                  tokens.badgeOnPromo,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.title,
                              style: SirkuitTypography.titleMd(
                                tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              item.body,
                              maxLines: 4,
                              overflow: TextOverflow.ellipsis,
                              style: SirkuitTypography.bodyMd(
                                tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SirkuitButton(
                              label: 'Lihat sekarang',
                              onPressed: onPrimaryTap,
                            ),
                            const SizedBox(height: 8),
                            SirkuitButton(
                              label: 'Nanti saja',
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
    final fallback = Container(
      color: tokens.bgBrandSubtle,
      alignment: Alignment.center,
      child: const SirkuitIcon(SirkuitIconName.megaphone, size: 48),
    );

    final imageUrl = resolveMediaUrl(item.imageUrl);
    if (imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      );
    }
    return fallback;
  }
}
