import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/camera_picker_helper.dart';

class HomeHeaderSliver extends StatelessWidget {
  const HomeHeaderSliver({super.key});

  @override
  Widget build(BuildContext context) {
    final SirkuitColors tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);

    return SliverAppBar(
      backgroundColor: tokens.bgBrand,
      pinned: true,
      floating: true,
      elevation: 0,
      expandedHeight: 68,
      toolbarHeight: 68,
      flexibleSpace: FlexibleSpaceBar(
        background: Container(color: tokens.bgBrand),
      ),
      title: Row(
        children: [
          // Search Bar
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: isDark ? tokens.bgSurfaceRaised : tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                border: Border.all(
                  color: isDark ? tokens.borderDefault : Colors.transparent,
                ),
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
                            child: TextField(
                              enabled: false,
                              readOnly: true,
                              decoration: InputDecoration(
                                hintText: 'Cari kursus atau sparepart...',
                                hintStyle: SirkuitTypography.bodyMd(
                                  tokens.textTertiary,
                                ).copyWith(fontSize: 13),
                                border: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                              style: SirkuitTypography.bodyMd(
                                tokens.textPrimary,
                              ).copyWith(fontSize: 13),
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
          const SizedBox(width: SirkuitSpacing.s8),
          // Notification Icon
          IconButton(
            onPressed: () => context.push('/notification'),
            constraints: const BoxConstraints(
              minWidth: SirkuitSpacing.minTouchTarget,
              minHeight: SirkuitSpacing.minTouchTarget,
            ),
            icon: Icon(
              Icons.notifications_outlined,
              color: tokens.textOnBrand,
              size: 24,
            ),
          ),
          // Wishlist Icon
          IconButton(
            onPressed: () => context.push('/wishlist'),
            constraints: const BoxConstraints(
              minWidth: SirkuitSpacing.minTouchTarget,
              minHeight: SirkuitSpacing.minTouchTarget,
            ),
            icon: Icon(
              Icons.favorite_border_rounded,
              color: tokens.textOnBrand,
              size: 24,
            ),
          ),
        ],
      ),
    );
  }
}
