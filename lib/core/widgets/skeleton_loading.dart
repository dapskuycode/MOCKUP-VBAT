import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';

/// Komponen dasar Shimmer Effect yang menghasilkan animasi sapuan cahaya
/// berulang (shimmer sweep) secara halus tanpa membutuhkan library eksternal.
class ShimmerEffect extends StatefulWidget {
  final Widget child;
  final Color? baseColor;
  final Color? highlightColor;
  final Duration duration;

  const ShimmerEffect({
    super.key,
    required this.child,
    this.baseColor,
    this.highlightColor,
    this.duration = const Duration(milliseconds: 1400),
  });

  @override
  State<ShimmerEffect> createState() => _ShimmerEffectState();
}

class _ShimmerEffectState extends State<ShimmerEffect>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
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
    final Color base = widget.baseColor ??
        (isDark ? tokens.bgSurfaceRaised : tokens.borderDefault);
    final Color highlight = widget.highlightColor ??
        (isDark ? const Color(0xFF2B3445) : tokens.bgMuted);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) {
            final double slidePercent = _controller.value;
            final double left = -bounds.width + (slidePercent * bounds.width * 2);

            return LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [base, highlight, base],
              stops: const [0.0, 0.5, 1.0],
              transform: _SlidingGradientTransform(
                slidePercent: left / (bounds.width == 0 ? 1 : bounds.width),
              ),
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;

  const _SlidingGradientTransform({required this.slidePercent});

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}

/// Kotak Skeleton berbentuk persegi/rounded mengikuti token Light/Dark Sirkuit.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double? height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;
  final BoxShape shape;
  final bool onCardSurface;

  const SkeletonBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius = 8.0,
    this.margin,
    this.shape = BoxShape.rectangle,
    this.onCardSurface = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final Color fillColor = onCardSurface
        ? tokens.bgMuted
        : (isDark ? tokens.bgSurfaceRaised : tokens.borderDefault);
    return Container(
      width: width,
      height: height,
      margin: margin,
      decoration: BoxDecoration(
        color: fillColor,
        shape: shape,
        borderRadius: shape == BoxShape.rectangle
            ? BorderRadius.circular(borderRadius)
            : null,
      ),
    );
  }
}

/// Skeleton Lingkaran (untuk Avatar atau Logo Sponsor).
class SkeletonCircle extends StatelessWidget {
  final double size;
  final EdgeInsetsGeometry? margin;

  const SkeletonCircle({
    super.key,
    required this.size,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(
      width: size,
      height: size,
      shape: BoxShape.circle,
      margin: margin,
    );
  }
}

/// Skeleton Baris Teks.
class SkeletonText extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const SkeletonText({
    super.key,
    this.width = double.infinity,
    this.height = 12.0,
    this.borderRadius = 4.0,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    return SkeletonBox(
      width: width,
      height: height,
      borderRadius: borderRadius,
      margin: margin,
    );
  }
}

// ============================================================================
// TEMPLATE SKELETON KHUSUS FITUR VBAT PONSEL (FIGMA FeedSkeleton 50:295)
// ============================================================================

/// 1. Skeleton untuk Banner Hero Slider Beranda
class HeroBannerSkeleton extends StatelessWidget {
  final double marginHorizontal;

  const HeroBannerSkeleton({
    super.key,
    this.marginHorizontal = 16.0,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return ShimmerEffect(
      child: Container(
        margin: EdgeInsets.symmetric(horizontal: marginHorizontal, vertical: 8),
        child: AspectRatio(
          aspectRatio: 16 / 9,
          child: Container(
            decoration: BoxDecoration(
              color: tokens.bgMuted,
              borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
            ),
            padding: const EdgeInsets.all(SirkuitSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Row(
                  children: [
                    SkeletonCircle(size: 28),
                    SizedBox(width: 8),
                    SkeletonBox(width: 90, height: 16, borderRadius: 4),
                  ],
                ),
                const SizedBox(height: 10),
                SkeletonBox(
                  width: MediaQuery.of(context).size.width * 0.6,
                  height: 18,
                  borderRadius: 4,
                ),
                const SizedBox(height: 6),
                SkeletonBox(
                  width: MediaQuery.of(context).size.width * 0.4,
                  height: 12,
                  borderRadius: 4,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 2. Skeleton untuk Banner Horizontal Sponsor
class HorizontalBannerSkeleton extends StatelessWidget {
  final double aspectRatio;
  final EdgeInsetsGeometry margin;

  const HorizontalBannerSkeleton({
    super.key,
    this.aspectRatio = 2.7,
    this.margin = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerEffect(
      child: Container(
        margin: margin,
        child: AspectRatio(
          aspectRatio: aspectRatio,
          child: const SkeletonBox(
            borderRadius: 12,
            width: double.infinity,
          ),
        ),
      ),
    );
  }
}

/// 3. Skeleton Kartu Produk (Product Card) Grid Katalog (Figma FeedSkeleton 50:295)
class ProductCardSkeleton extends StatelessWidget {
  final double? width;

  const ProductCardSkeleton({
    super.key,
    this.width,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    return ShimmerEffect(
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          border: isDark ? Border.all(color: tokens.borderDefault) : null,
          boxShadow: SirkuitShadows.card(isDark),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const AspectRatio(
              aspectRatio: 1,
              child: SkeletonBox(
                borderRadius: 0,
                width: double.infinity,
                onCardSurface: true,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SkeletonBox(
                    width: double.infinity,
                    height: 10,
                    borderRadius: 5,
                    onCardSurface: true,
                  ),
                  const SizedBox(height: 6),
                  const FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.70,
                    child: SkeletonBox(
                      width: double.infinity,
                      height: 10,
                      borderRadius: 5,
                      onCardSurface: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.50,
                    child: SkeletonBox(
                      width: double.infinity,
                      height: 14,
                      borderRadius: 5,
                      onCardSurface: true,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.60,
                    child: SkeletonBox(
                      width: double.infinity,
                      height: 10,
                      borderRadius: 5,
                      onCardSurface: true,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 4. Skeleton untuk Daftar Best Deals / Flash Sale Horizontal
class BestDealsSkeletonList extends StatelessWidget {
  final int itemCount;

  const BestDealsSkeletonList({
    super.key,
    this.itemCount = 4,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 250,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, _) => const ProductCardSkeleton(width: 155),
      ),
    );
  }
}

/// 5. Skeleton Lingkaran Mitra Brand / Partner Resmi
class BrandPartnerSkeletonList extends StatelessWidget {
  final int itemCount;

  const BrandPartnerSkeletonList({
    super.key,
    this.itemCount = 5,
  });

  @override
  Widget build(BuildContext context) {
    return ShimmerEffect(
      child: SizedBox(
        height: 85,
        child: ListView.separated(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          separatorBuilder: (_, _) => const SizedBox(width: 16),
          itemBuilder: (_, _) {
            return const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SkeletonCircle(size: 56),
                SizedBox(height: 8),
                SkeletonBox(width: 48, height: 10, borderRadius: 3),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 6. Skeleton Kartu Kelas (Figma FeedSkeleton jenis=Kelas · judul di atas 97:7620)
class CourseCardSkeleton extends StatelessWidget {
  final double? width;

  const CourseCardSkeleton({super.key, this.width});

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    return ShimmerEffect(
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          border: isDark ? Border.all(color: tokens.borderDefault) : null,
          boxShadow: SirkuitShadows.card(isDark),
        ),
        clipBehavior: Clip.antiAlias,
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SkeletonBox(
                    width: double.infinity,
                    height: 10,
                    borderRadius: 5,
                    onCardSurface: true,
                  ),
                  SizedBox(height: 6),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.75,
                    child: SkeletonBox(
                      width: double.infinity,
                      height: 10,
                      borderRadius: 5,
                      onCardSurface: true,
                    ),
                  ),
                  SizedBox(height: 12),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: 0.55,
                    child: SkeletonBox(
                      width: double.infinity,
                      height: 10,
                      borderRadius: 5,
                      onCardSurface: true,
                    ),
                  ),
                ],
              ),
            ),
            AspectRatio(
              aspectRatio: 185 / 116,
              child: SkeletonBox(
                borderRadius: 0,
                width: double.infinity,
                onCardSurface: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 7. Skeleton Kotak Masuk Notifikasi
class NotificationItemSkeleton extends StatelessWidget {
  const NotificationItemSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return ShimmerEffect(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: tokens.borderDefault)),
        ),
        child: const Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonCircle(size: 40),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SkeletonBox(width: 130, height: 12, borderRadius: 3),
                      SkeletonBox(width: 45, height: 10, borderRadius: 3),
                    ],
                  ),
                  SizedBox(height: 8),
                  SkeletonBox(width: double.infinity, height: 11, borderRadius: 3),
                  SizedBox(height: 4),
                  SkeletonBox(width: 180, height: 11, borderRadius: 3),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 8. Skeleton Full Halaman Beranda (`E6 Loading skeleton Beranda`, Figma `41:3685`)
class HomeFeedSkeleton extends StatelessWidget {
  final EdgeInsetsGeometry? padding;

  const HomeFeedSkeleton({super.key, this.padding});

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isTabletWide = screenWidth >= SirkuitBreakpoints.mediumMax;
    final int cardColumns = isTabletWide ? 4 : 2;
    final EdgeInsetsGeometry resolvedPadding = padding ??
        EdgeInsets.fromLTRB(
          isTabletWide ? SirkuitSpacing.s24 : SirkuitSpacing.s16,
          SirkuitSpacing.s16,
          isTabletWide ? SirkuitSpacing.s24 : SirkuitSpacing.s16,
          SirkuitSpacing.s24,
        );

    return ShimmerEffect(
      child: Padding(
        padding: resolvedPadding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const SkeletonBox(
              width: double.infinity,
              height: 180,
              borderRadius: 20,
            ),
            const SizedBox(height: SirkuitSpacing.s16),
            const SkeletonBox(
              width: double.infinity,
              height: 96,
              borderRadius: SirkuitSpacing.r16,
            ),
            const SizedBox(height: SirkuitSpacing.s16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (int i = 0; i < 5; i++)
                  const Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SkeletonBox(width: 48, height: 48, borderRadius: 14),
                      SizedBox(height: 6),
                      SkeletonBox(width: 44, height: 8, borderRadius: 4),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: SirkuitSpacing.s16),
            const SkeletonBox(width: 120, height: 14, borderRadius: 6),
            const SizedBox(height: SirkuitSpacing.s16),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < cardColumns; i++) ...[
                  if (i > 0) const SizedBox(width: SirkuitSpacing.s12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SkeletonBox(
                          width: double.infinity,
                          height: 150,
                          borderRadius: 14,
                        ),
                        SizedBox(height: SirkuitSpacing.s8),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: 0.86,
                          child: SkeletonBox(
                            width: double.infinity,
                            height: 10,
                            borderRadius: 5,
                          ),
                        ),
                        SizedBox(height: SirkuitSpacing.s8),
                        FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor: 0.52,
                          child: SkeletonBox(
                            width: double.infinity,
                            height: 12,
                            borderRadius: 5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// 9. Baris Skeleton Infinite Scroll (`F1 Feed tanpa ujung`, Figma `52:5534` & `52:5557`)
class FeedLoadingSkeletonRow extends StatelessWidget {
  final bool mixedHomeFeed;

  const FeedLoadingSkeletonRow({
    super.key,
    this.mixedHomeFeed = false,
  });

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final int cols = screenWidth >= SirkuitBreakpoints.mediumMax ? 4 : 2;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < cols; i++) ...[
          if (i > 0) const SizedBox(width: 7),
          Expanded(
            child: mixedHomeFeed && i.isOdd
                ? const CourseCardSkeleton()
                : const ProductCardSkeleton(),
          ),
        ],
      ],
    );
  }
}
