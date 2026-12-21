import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/ad_link_handler.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/product_fields.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

/// Pop-up iklan promo produk (Flash Sale) sesuai Figma P2 (`39:2272` / `89:5275`).
class FlashSalePopupDialog extends StatefulWidget {
  final Map<String, dynamic> item;
  final VoidCallback onSuppressToday;

  const FlashSalePopupDialog({
    super.key,
    required this.item,
    required this.onSuppressToday,
  });

  static const String _suppressDateKey = 'suppressed_flash_sale_ad_date';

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
    required Map<String, dynamic> item,
  }) async {
    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Flash Sale Promo',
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
        return FlashSalePopupDialog(
          item: item,
          onSuppressToday: () async {
            await suppressToday();
            if (ctx.mounted) Navigator.of(ctx).pop();
          },
        );
      },
    );
  }

  @override
  State<FlashSalePopupDialog> createState() => _FlashSalePopupDialogState();
}

class _FlashSalePopupDialogState extends State<FlashSalePopupDialog> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (eventTimeLeft(widget.item) == null) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (eventTimeLeft(widget.item) == null) timer.cancel();
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _openPromo(BuildContext ctx) async {
    final String target = (widget.item['target_url'] ??
            widget.item['shopee_url'] ??
            widget.item['tokopedia_url'] ??
            '')
        .toString()
        .trim();
    if (target.isEmpty) {
      Navigator.of(ctx).pop();
      return;
    }
    try {
      Dio(
        BaseOptions(baseUrl: SessionManager.apiBaseUrl),
      ).post('/track', data: {
        'campaign_id': widget.item['id'],
        'event_type': 'click',
      });
    } catch (_) {}
    await AdLinkHandler.open(ctx, target);
  }

  String _formatRupiah(num val) {
    final formatted = val.toInt().toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return 'Rp$formatted';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final Size screen = MediaQuery.sizeOf(context);
    final double cardWidth = (screen.width - 72).clamp(280.0, 360.0);
    final double imageHeight = (screen.height * 0.28).clamp(170.0, 240.0);

    final item = widget.item;
    final String title = (item['title'] ?? item['name'] ?? '')
        .toString()
        .trim();
    final num promoPrice = parsePrice(
      item['promo_price'] ?? item['discount_price'],
    );
    final num originalPrice = parsePrice(
      item['original_price'] ?? item['price'],
    );
    final int discountPct = promoPrice > 0 && originalPrice > promoPrice
        ? (((originalPrice - promoPrice) / originalPrice) * 100).round()
        : parsePrice(item['discount_percentage']).round();

    final int? stockTotal = int.tryParse('${item['stock_total']}');
    final int? stockLeft = int.tryParse('${item['stock_remaining']}');
    final bool hasStock =
        stockTotal != null && stockLeft != null && stockTotal > 0;

    final String storeName = (item['sponsor_name'] ?? item['partner'] ?? '')
        .toString()
        .trim();
    final String footnote = [
      if (hasStock) 'Tersisa $stockLeft dari $stockTotal',
      if (storeName.isNotEmpty) 'dijual $storeName',
    ].join(' · ');
    final String ctaLabel = (item['cta_label'] ?? 'Lihat promo')
        .toString()
        .trim();
    final String imageSrc = resolveMediaUrl(
      item['media_path'] ?? item['image'],
    );

    final Duration? left = eventTimeLeft(item);
    String two(int n) => n.toString().padLeft(2, '0');

    return SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: cardWidth,
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: isDark
                        ? Border.all(color: tokens.borderDefault)
                        : null,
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
                      // Orange Gradient Flash Sale Header (Figma 89:5278)
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFFD761A), Color(0xFFC2510A)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SirkuitIcon(
                                    SirkuitIconName.flame,
                                    size: 20,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'FLASH SALE',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SirkuitTypography.labelLg(
                                        Colors.white,
                                      ).copyWith(
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.6,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (left != null) ...[
                              const SizedBox(width: 8),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildTimeBox(two(left.inHours)),
                                  _buildTimeColon(),
                                  _buildTimeBox(two(left.inMinutes % 60)),
                                  _buildTimeColon(),
                                  _buildTimeBox(two(left.inSeconds % 60)),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      // Product Image + Discount & IKLAN chips (Figma 89:5291)
                      GestureDetector(
                        onTap: () => _openPromo(context),
                        child: Container(
                          height: imageHeight,
                          color: tokens.bgCanvas,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _buildProductImage(tokens, imageSrc),
                              if (discountPct > 0)
                                Positioned(
                                  top: 12,
                                  left: 12,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFEF4444),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      '-$discountPct%',
                                      style: SirkuitTypography.labelSm(
                                        Colors.white,
                                      ).copyWith(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ),
                              Positioned(
                                top: 12,
                                right: 12,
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
                                    style: SirkuitTypography.labelSm(
                                      Colors.white,
                                    ).copyWith(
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

                      // Content & CTA (Figma 89:5296)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              title,
                              style: SirkuitTypography.titleSm(
                                tokens.textPrimary,
                              ).copyWith(fontSize: 15),
                            ),
                            if (promoPrice > 0) ...[
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    _formatRupiah(promoPrice),
                                    style: SirkuitTypography.priceMd(
                                      tokens.textPrice,
                                    ).copyWith(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (originalPrice > promoPrice)
                                    Text(
                                      _formatRupiah(originalPrice),
                                      style: SirkuitTypography.bodySm(
                                        tokens.textSecondary,
                                      ).copyWith(
                                        decoration: TextDecoration.lineThrough,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                            if (hasStock) ...[
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(3),
                                child: LinearProgressIndicator(
                                  value: ((stockTotal - stockLeft) / stockTotal)
                                      .clamp(0.0, 1.0),
                                  minHeight: 6,
                                  backgroundColor: tokens.bgPromoSubtle,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    tokens.badgePromo,
                                  ),
                                ),
                              ),
                            ],
                            if (footnote.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                footnote,
                                style: SirkuitTypography.labelSm(
                                  tokens.textSecondary,
                                ).copyWith(fontWeight: FontWeight.w500),
                              ),
                            ],
                            const SizedBox(height: 8),
                            SirkuitButton(
                              label: ctaLabel,
                              onPressed: () => _openPromo(context),
                            ),
                            const SizedBox(height: 8),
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTimeBox(String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        val,
        style: SirkuitTypography.labelMd(const Color(0xFFC2510A)).copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildTimeColon() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Text(
        ':',
        style: SirkuitTypography.labelMd(Colors.white).copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildProductImage(SirkuitColors tokens, String path) {
    final placeholder = Container(
      color: tokens.bgMuted,
      alignment: Alignment.center,
      child: const SirkuitIcon(SirkuitIconName.bestdeal, size: 36),
    );
    if (path.isEmpty) return placeholder;
    return path.startsWith('http')
        ? Image.network(
            path,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          )
        : Image.asset(
            path,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => placeholder,
          );
  }
}
