import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/camera_picker_helper.dart';

class HomeHeaderSliver extends StatelessWidget {
  final String searchHint;
  final bool wishlistFirst;

  const HomeHeaderSliver({
    super.key,
    this.searchHint = 'Cari kursus atau sparepart...',
    this.wishlistFirst = false,
  });

  @override
  Widget build(BuildContext context) {
    final SirkuitColors tokens = ThemeManager.tokens(context);

    return SliverAppBar(
      backgroundColor: tokens.bgBrand,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      pinned: true,
      floating: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      expandedHeight: 68,
      toolbarHeight: 68,
      titleSpacing: SirkuitSpacing.s16,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(color: tokens.bgBrand),
      ),
      title: Row(
        children: [
          // Search Bar (Figma 45:4002 Light / 45:4112 Dark)
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s12),
              child: Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => context.push('/global-search'),
                      behavior: HitTestBehavior.opaque,
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            color: tokens.textTertiary,
                            size: 20,
                          ),
                          const SizedBox(width: SirkuitSpacing.s8),
                          Expanded(
                            child: Text(
                              searchHint,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SirkuitTypography.bodyMd(
                                tokens.textTertiary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (AppConfigStore.isEnabled('image_search_enabled'))
                    GestureDetector(
                      onTap: () => CameraPickerHelper.show(context),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SirkuitSpacing.s4,
                          vertical: SirkuitSpacing.s8,
                        ),
                        child: Icon(
                          Icons.camera_alt_outlined,
                          color: tokens.textTertiary,
                          size: 20,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: SirkuitSpacing.s12),
          // Notification & Wishlist Icons (Figma 45:4005 Beranda / 10:465 Belanja)
          if (wishlistFirst) ...[
            _headerActionButton(
              icon: Icons.favorite_border_rounded,
              color: tokens.textOnBrand,
              onTap: () => context.push('/wishlist'),
            ),
            const SizedBox(width: 2),
            _headerActionButton(
              icon: Icons.notifications_rounded,
              color: tokens.textOnBrand,
              onTap: () => context.push('/notification'),
            ),
          ] else ...[
            _headerActionButton(
              icon: Icons.notifications_rounded,
              color: tokens.textOnBrand,
              onTap: () => context.push('/notification'),
            ),
            const SizedBox(width: 2),
            _headerActionButton(
              icon: Icons.favorite_border_rounded,
              color: tokens.textOnBrand,
              onTap: () => context.push('/wishlist'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _headerActionButton({
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkResponse(
      onTap: onTap,
      radius: 22,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, color: color, size: 26),
      ),
    );
  }
}
