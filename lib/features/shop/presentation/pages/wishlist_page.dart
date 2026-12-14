import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _IndexedWishlistItem {
  final int index;
  final Map<String, String> item;

  const _IndexedWishlistItem(this.index, this.item);
}

class _WishlistPageState extends State<WishlistPage> {
  bool get _isDark => ThemeManager.isDark(context);

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  String _resolveStoreName(Map<String, String> item) {
    final explicit =
        (item['store'] ?? item['partner'] ?? item['store_name'] ?? '').trim();
    if (explicit.isNotEmpty) return explicit;

    final combined = '${item['link'] ?? ''} ${item['name'] ?? ''}'
        .toLowerCase();
    if (combined.contains('brader')) return 'BraderParts Indonesia';
    if (combined.contains('titan')) return 'TITAN Tools Official';
    if (combined.contains('pragmafix')) return 'Pragmafix Official';
    if (combined.contains('borneo')) return 'Borneo Schematics';
    if (combined.contains('sunshine')) return 'Sunshine Official';
    if (combined.contains('btacc')) return 'BTACC Official';
    return 'Mitra Sponsor VBAT';
  }

  String _marketplaceLabel(String link) {
    if (link.toLowerCase().contains('tokopedia')) {
      return 'Beli di Tokopedia';
    }
    return 'Beli di Shopee';
  }

  void _clearAllItems() {
    setState(() {
      while (WishlistHelper.items.isNotEmpty) {
        WishlistHelper.removeItem(WishlistHelper.items.length - 1);
      }
    });
  }

  void _exploreShop() {
    SessionManager.currentTabIndex.value = 1;
    context.go('/main');
  }

  void _openStore(String storeName, List<_IndexedWishlistItem> entries) {
    context.push(
      '/sponsor-detail',
      extra: {
        'name': storeName,
        'tier': 'GOLD',
        'products': entries
            .map(
              (entry) => {
                'name': entry.item['name'] ?? 'Produk',
                'price': entry.item['price'] ?? 'Rp0',
                'image': entry.item['image'] ?? '',
                'link': entry.item['link'] ?? '',
              },
            )
            .toList(),
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = _isDark;
    final items = WishlistHelper.items;

    final grouped = <String, List<_IndexedWishlistItem>>{};
    for (int i = 0; i < items.length; i++) {
      final item = items[i];
      final store = _resolveStoreName(item);
      grouped.putIfAbsent(store, () => []).add(_IndexedWishlistItem(i, item));
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle:
              isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          titleSpacing: 4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Wishlist Saya',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            if (items.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: TextButton(
                  onPressed: _clearAllItems,
                  child: Text(
                    'Hapus semua',
                    style: SirkuitTypography.labelLg(
                      tokens.textBrand,
                    ).copyWith(fontSize: 13),
                  ),
                ),
              ),
          ],
        ),
        body: items.isEmpty
            ? _buildEmptyState(tokens, isDark)
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                physics: const BouncingScrollPhysics(),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        children: [
                          for (final entry in grouped.entries) ...[
                            _buildStoreCard(
                              context,
                              tokens,
                              entry.key,
                              entry.value,
                            ),
                            const SizedBox(height: SirkuitSpacing.s16),
                          ],
                          Text(
                            'Wishlist hanya pengingat. Pembelian tetap di toko marketplace mitra.',
                            textAlign: TextAlign.center,
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildStoreCard(
    BuildContext context,
    SirkuitColors tokens,
    String storeName,
    List<_IndexedWishlistItem> entries,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => _openStore(storeName, entries),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s16,
                  vertical: SirkuitSpacing.s12,
                ),
                child: Row(
                  children: [
                    const SirkuitIcon(SirkuitIconName.shop, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        storeName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.titleSm(tokens.textPrimary),
                      ),
                    ),
                    const SizedBox(width: SirkuitSpacing.s8),
                    Text(
                      'Kunjungi',
                      style: SirkuitTypography.labelMd(tokens.textBrand),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final entry in entries)
            _buildProductRow(context, tokens, entry.index, entry.item),
        ],
      ),
    );
  }

  Widget _buildProductRow(
    BuildContext context,
    SirkuitColors tokens,
    int index,
    Map<String, String> item,
  ) {
    final String name = item['name'] ?? 'Produk';
    final String price = item['price'] ?? 'Rp0';
    final String link = item['link'] ?? '';

    return Container(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: tokens.borderDefault, width: 1)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/product-detail', extra: item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                  child: Container(
                    width: 64,
                    height: 64,
                    color: tokens.bgMuted,
                    alignment: Alignment.center,
                    child: WishlistHelper.buildThumbnail(
                      item['image'],
                      name,
                      size: 64,
                    ),
                  ),
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.bodyMd(tokens.textPrimary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s4),
                      Text(
                        price,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.priceMd(tokens.textPrice),
                      ),
                      const SizedBox(height: SirkuitSpacing.s4),
                      InkWell(
                        onTap: () => WishlistHelper.showMarketplaceSheet(
                          context,
                          name,
                          link,
                        ),
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.open_in_new_rounded,
                                size: 14,
                                color: tokens.textBrand,
                              ),
                              const SizedBox(width: SirkuitSpacing.s4),
                              Flexible(
                                child: Text(
                                  _marketplaceLabel(link),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SirkuitTypography.labelMd(
                                    tokens.textBrand,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: SirkuitSpacing.s8),
                IconButton(
                  tooltip: 'Hapus item',
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 22,
                    color: tokens.textTertiary,
                  ),
                  onPressed: () {
                    setState(() {
                      WishlistHelper.removeItem(index);
                    });
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Dihapus dari Wishlist'),
                        duration: Duration(seconds: 1),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// State kosong `E1 Wishlist kosong` (`41:3353`).
  Widget _buildEmptyState(SirkuitColors tokens, bool isDark) {
    final Color circleBg = isDark
        ? const Color(0x29FD761A)
        : const Color(0xFFFFF3EA);

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(48, 88, 48, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 132,
                  height: 132,
                  decoration: BoxDecoration(
                    color: circleBg,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: 104,
                    height: 104,
                    child: CustomPaint(
                      painter: _DashedCirclePainter(
                        color: tokens.textPrimary.withValues(alpha: 0.35),
                      ),
                      child: const Center(
                        child: SirkuitIcon(SirkuitIconName.heart, size: 64),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 28),
                Text(
                  'Wishlist masih kosong',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.titleMd(
                    tokens.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  'Simpan produk dari toko mitra dengan ikon hati, nanti muncul di sini dikelompokkan per toko.',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.bodyMd(
                    tokens.textSecondary,
                  ).copyWith(fontSize: 13, height: 18 / 13),
                ),
                const SizedBox(height: 28),
                SirkuitButton(
                  label: 'Jelajahi Belanja',
                  onPressed: _exploreShop,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  final Color color;

  const _DashedCirclePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final double radius = math.min(size.width, size.height) / 2;
    final Offset center = Offset(size.width / 2, size.height / 2);
    const int dashCount = 36;
    const double sweep = (2 * math.pi) / dashCount;
    const double dashAngle = sweep * 0.48;

    for (int i = 0; i < dashCount; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep,
        dashAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedCirclePainter oldDelegate) {
    return color != oldDelegate.color;
  }
}
