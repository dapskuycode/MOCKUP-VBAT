import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/camera_picker_helper.dart';

class HomeHeaderSliver extends StatelessWidget {
  const HomeHeaderSliver({super.key});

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
                              'Cari kursus atau sparepart...',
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
          // Notification Icon (Figma 45:4005: 26dp notifications)
          InkResponse(
            onTap: () => context.push('/notification'),
            radius: 22,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.notifications_rounded,
                color: tokens.textOnBrand,
                size: 26,
              ),
            ),
          ),
          const SizedBox(width: 2),
          // Wishlist Icon (Figma 45:4006: 26dp favorite_border)
          InkResponse(
            onTap: () => context.push('/wishlist'),
            radius: 22,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(
                Icons.favorite_border_rounded,
                color: tokens.textOnBrand,
                size: 26,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
