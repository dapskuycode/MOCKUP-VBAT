import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/ad_link_handler.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_widget.dart';

/// Pop-up iklan banner sponsor sesuai Figma P1 (`39:2189` / `94:5909`).
class SponsorAdPopupDialog extends StatefulWidget {
  final List<Map<String, dynamic>> items;
  final VoidCallback onSuppressToday;

  const SponsorAdPopupDialog({
    super.key,
    required this.items,
    required this.onSuppressToday,
  });

  static const String _suppressDateKey = 'suppressed_sponsor_ad_date';

  static String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  static Future<bool> isSuppressedToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_suppressDateKey) == _todayKey();
    } catch (_) {
      return false;
    }
  }

  static Future<void> suppressToday() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_suppressDateKey, _todayKey());
    } catch (_) {}
  }

  static Future<void> show(
    BuildContext context, {
    required List<Map<String, dynamic>> items,
  }) async {
    if (items.isEmpty) return;
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Iklan Sponsor',
      barrierColor: const Color(0x9E0F141C),
      transitionDuration: const Duration(milliseconds: 280),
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
        return SponsorAdPopupDialog(
          items: items,
          onSuppressToday: () async {
            await suppressToday();
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
        );
      },
    );
  }

  @override
  State<SponsorAdPopupDialog> createState() => _SponsorAdPopupDialogState();
}

class _SponsorAdPopupDialogState extends State<SponsorAdPopupDialog> {
  final PageController _pageController = PageController();
  int _activeIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _openItem(BuildContext ctx, Map<String, dynamic> item) async {
    final String itemTarget = (item['target_url'] ?? '').toString().trim();
    if (itemTarget.isEmpty) {
      Navigator.of(ctx).pop();
      // The id of the ad itself is not a sponsor id.
      final sponsor = item['sponsor'];
      final sponsorId = sponsor is Map ? sponsor['id'] : null;
      if (sponsorId != null) {
        GoRouter.maybeOf(ctx)?.push('/sponsor-detail?id=$sponsorId');
      }
      return;
    }
    try {
      Dio(
        BaseOptions(baseUrl: SessionManager.apiBaseUrl),
      ).post('/track', data: {
        'campaign_id': item['id'],
        'event_type': 'click',
      });
    } catch (_) {}
    await AdLinkHandler.open(ctx, itemTarget);
  }

  @override
  Widget build(BuildContext context) {
    final Size screen = MediaQuery.sizeOf(context);
    final double cardWidth = (screen.width - 72).clamp(280.0, 360.0);
    final bool hasMultiple = widget.items.length > 1;

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!hasMultiple)
                  SizedBox(
                    width: cardWidth,
                    child: _buildPopupCard(context, widget.items.first, cardWidth),
                  )
                else
                  SizedBox(
                    width: cardWidth,
                    height: (screen.height * 0.72).clamp(440.0, 590.0),
                    child: PageView.builder(
                      controller: _pageController,
                      itemCount: widget.items.length,
                      onPageChanged: (idx) => setState(() => _activeIndex = idx),
                      itemBuilder: (pageCtx, index) => SingleChildScrollView(
                        child: _buildPopupCard(
                          pageCtx,
                          widget.items[index],
                          cardWidth,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0x29FFFFFF),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: const Color(0x66FFFFFF),
                        width: 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                if (hasMultiple) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(
                      widget.items.length,
                      (dotIdx) => AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: dotIdx == _activeIndex ? 16 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: dotIdx == _activeIndex
                              ? Colors.white
                              : Colors.white38,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPopupCard(
    BuildContext context,
    Map<String, dynamic> item,
    double cardWidth,
  ) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);

    final String mediaType = (item['media_type'] ?? 'image')
        .toString()
        .toLowerCase();
    final String mediaPath = (item['media_path'] ?? '').toString().trim();
    final String thumb =
        (item['thumbnail_url'] ?? item['thumbnail_path'] ?? '')
            .toString()
            .trim();
    final String imageSrc = mediaPath.isNotEmpty ? mediaPath : thumb;

    final String sponsorName =
        (item['sponsor_name'] ?? item['partner_name'] ?? 'Mitra Resmi VBAT')
            .toString()
            .trim();
    final String sponsorLogo =
        (item['sponsor_logo'] ?? item['logo'] ?? '').toString().trim();
    final String rawTier =
        (item['tier_label'] ?? item['tier'] ?? '').toString().trim();
    final String cleanTier = rawTier.isEmpty
        ? ''
        : SponsorTierBadge.cleanTierName(rawTier);

    final String title =
        (item['title'] ?? 'Penawaran Spesial Mitra VBAT').toString().trim();
    final String subtitle =
        (item['description'] ??
                item['subtitle'] ??
                'Khusus anggota VBAT Ponsel.')
            .toString()
            .trim();
    final String ctaLabel =
        (item['cta_label'] ?? 'Kunjungi Toko').toString().trim();

    final double mediaHeight =
        (MediaQuery.sizeOf(context).height * 0.34).clamp(180.0, 300.0);

    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(20),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
        boxShadow: const [
          BoxShadow(
            color: Color(0x4D000000),
            blurRadius: 40,
            offset: Offset(0, 16),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GestureDetector(
            onTap: () => _openItem(context, item),
            child: SizedBox(
              height: mediaHeight,
              width: cardWidth,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (mediaType == 'video' && mediaPath.isNotEmpty)
                    VideoPreviewWidget(
                      videoUrl: mediaPath,
                      fallbackImage: thumb,
                      initialMuted: false,
                      priority: 20,
                      showMuteButton: true,
                      showProgressBar: true,
                    )
                  else
                    _buildMediaImage(context, tokens, imageSrc),
                  Positioned(
                    top: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xB30F141C),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'IKLAN',
                        style: SirkuitTypography.labelSm(Colors.white).copyWith(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: tokens.bgBrandSubtle,
                        border: Border.all(color: tokens.borderDefault),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: _buildLogo(tokens, sponsorLogo),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        sponsorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.labelLg(tokens.textPrimary)
                            .copyWith(fontSize: 13, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (cleanTier.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      SponsorTierBadge(
                        rawTier: cleanTier,
                        iconSource: SponsorTierStore.iconFor(cleanTier),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  title,
                  style: SirkuitTypography.titleSm(
                    tokens.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                Text(
                  subtitle,
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
                const SizedBox(height: 10),
                SirkuitButton(
                  label: ctaLabel,
                  onPressed: () => _openItem(context, item),
                ),
                const SizedBox(height: 10),
                SirkuitButton(
                  label: 'Jangan tampilkan lagi hari ini',
                  variant: SirkuitButtonVariant.tertiary,
                  onPressed: widget.onSuppressToday,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMediaImage(
    BuildContext context,
    SirkuitColors tokens,
    String path,
  ) {
    if (path.isEmpty) return _mediaPlaceholder(tokens);
    final int cacheWidth =
        (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context))
            .round();
    if (path.startsWith('http')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        width: double.infinity,
        cacheWidth: cacheWidth,
        errorBuilder: (_, _, _) => _mediaPlaceholder(tokens),
      );
    }
    return Image.asset(
      path,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (_, _, _) => _mediaPlaceholder(tokens),
    );
  }

  Widget _mediaPlaceholder(SirkuitColors tokens) {
    return Container(
      color: tokens.bgMuted,
      alignment: Alignment.center,
      child: Icon(
        Icons.image_not_supported_outlined,
        color: tokens.textTertiary,
        size: 36,
      ),
    );
  }

  Widget _buildLogo(SirkuitColors tokens, String logo) {
    if (logo.startsWith('http')) {
      return Image.network(
        logo,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Center(child: SirkuitIcon(SirkuitIconName.shop, size: 16)),
      );
    }
    if (logo.isNotEmpty) {
      return Image.asset(
        logo,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) =>
            const Center(child: SirkuitIcon(SirkuitIconName.shop, size: 16)),
      );
    }
    return const Center(child: SirkuitIcon(SirkuitIconName.shop, size: 16));
  }
}
