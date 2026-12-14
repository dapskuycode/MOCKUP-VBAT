import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/ad_link_handler.dart';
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
  Duration _remaining = const Duration(hours: 2, minutes: 14, seconds: 36);

  @override
  void initState() {
    super.initState();
    _initCountdown();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_remaining.inSeconds > 0) {
          _remaining -= const Duration(seconds: 1);
        } else {
          _timer?.cancel();
        }
      });
    });
  }

  void _initCountdown() {
    final rawEndsAt = widget.item['ends_at']?.toString();
    if (rawEndsAt != null && rawEndsAt.isNotEmpty) {
      final parsed = DateTime.tryParse(rawEndsAt);
      if (parsed != null) {
        final diff = parsed.difference(DateTime.now());
        if (!diff.isNegative) {
          _remaining = diff;
          return;
        }
      }
    }
    final now = DateTime.now();
    final endOfDay = DateTime(now.year, now.month, now.day, 23, 59, 59);
    final diff = endOfDay.difference(now);
    if (!diff.isNegative) {
      _remaining = diff;
    }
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

    final String title =
        (widget.item['title'] ??
                widget.item['name'] ??
                'Paket Toolkit Obeng 25in1 + Baterai 4000mAh')
            .toString()
            .trim();
    final num promoPrice =
        num.tryParse(
          (widget.item['promo_price'] ??
                  widget.item['discount_price'] ??
                  '244000')
              .toString(),
        ) ??
        244000;
    final num originalPrice =
        num.tryParse((widget.item['original_price'] ?? widget.item['price'] ?? '349000').toString()) ??
        349000;
    final int discountPct = originalPrice > promoPrice && originalPrice > 0
        ? (((originalPrice - promoPrice) / originalPrice) * 100).round()
        : (int.tryParse((widget.item['discount_percentage'] ?? '30').toString()) ?? 30);

    final int stockTotal =
        int.tryParse((widget.item['stock_total'] ?? '30').toString()) ?? 30;
    final int stockLeft =
        int.tryParse((widget.item['stock_remaining'] ?? '8').toString()) ?? 8;
    final double soldProgress = stockTotal > 0
        ? ((stockTotal - stockLeft) / stockTotal).clamp(0.08, 1.0)
        : 0.7;

    final String storeName =
        (widget.item['sponsor_name'] ?? widget.item['partner'] ?? 'BraderParts')
            .toString()
            .trim();
    final String ctaLabel =
        (widget.item['cta_label'] ?? 'Beli di Shopee').toString().trim();
    final String imageSrc =
        (widget.item['media_path'] ??
                widget.item['image'] ??
                'assets/images/promo_flash_sale.png')
            .toString()
            .trim();

    final String hh = _remaining.inHours.toString().padLeft(2, '0');
    final String mm = (_remaining.inMinutes % 60).toString().padLeft(2, '0');
    final String ss = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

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
                            const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SirkuitIcon(SirkuitIconName.flame, size: 20),
                                SizedBox(width: 6),
                                Text(
                                  'FLASH SALE',
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: Colors.white,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildTimeBox(hh),
                                _buildTimeColon(),
                                _buildTimeBox(mm),
                                _buildTimeColon(),
                                _buildTimeBox(ss),
                              ],
                            ),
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
                                      style: const TextStyle(
                                        fontFamily: 'PlusJakartaSans',
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: Colors.white,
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
                                  child: const Text(
                                    'IKLAN',
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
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
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                                color: tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  _formatRupiah(promoPrice),
                                  style: TextStyle(
                                    fontFamily: 'PlusJakartaSans',
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: tokens.textPrice,
                                  ),
                                ),
                                if (originalPrice > promoPrice) ...[
                                  const SizedBox(width: 8),
                                  Text(
                                    _formatRupiah(originalPrice),
                                    style: TextStyle(
                                      fontFamily: 'PlusJakartaSans',
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: tokens.textSecondary,
                                      decoration: TextDecoration.lineThrough,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(3),
                              child: LinearProgressIndicator(
                                value: soldProgress,
                                minHeight: 6,
                                backgroundColor: tokens.bgPromoSubtle,
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                  Color(0xFFFD761A),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tersisa $stockLeft dari $stockTotal · dijual $storeName',
                              style: TextStyle(
                                fontFamily: 'PlusJakartaSans',
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 10),
                            SirkuitButton(
                              label: ctaLabel,
                              onPressed: () => _openPromo(context),
                            ),
                            const SizedBox(height: 6),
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
                const SizedBox(height: 16),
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
        style: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Color(0xFFC2510A),
        ),
      ),
    );
  }

  Widget _buildTimeColon() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 3),
      child: Text(
        ':',
        style: TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildProductImage(SirkuitColors tokens, String path) {
    if (path.startsWith('http')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Image.asset(
          'assets/images/promo_flash_sale.png',
          fit: BoxFit.cover,
        ),
      );
    }
    return Image.asset(
      path,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        color: tokens.bgMuted,
        alignment: Alignment.center,
        child: Icon(
          Icons.local_offer_rounded,
          color: tokens.textTertiary,
          size: 36,
        ),
      ),
    );
  }
}
