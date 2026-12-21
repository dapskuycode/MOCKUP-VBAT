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
    if (link.isEmpty) return 'Tautan belum tersedia';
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
        'tier': entries.first.item['tier'] ?? '',
        'products': entries
            .map(
              (entry) => {
                'id': entry.item['id'],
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
          shape: isDark
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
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
                  SirkuitAdaptiveBody(
                    maxWidth: 1120,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        for (final entry in grouped.entries) ...[
                          _buildStoreCard(
                            context,
                            tokens,
                            isDark,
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
                ],
              ),
      ),
    );
  }

  Widget _buildStoreCard(
    BuildContext context,
    SirkuitColors tokens,
    bool isDark,
    String storeName,
    List<_IndexedWishlistItem> entries,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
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
          LayoutBuilder(
            builder: (context, constraints) {
              final double screenWidth = MediaQuery.sizeOf(context).width;
              if (screenWidth < SirkuitBreakpoints.compactMax) {
                return Column(
                  children: [
                    for (final entry in entries)
                      _buildProductRow(context, tokens, entry.index, entry.item),
                  ],
                );
              }
              final int cols = screenWidth >= SirkuitBreakpoints.mediumMax
                  ? (screenWidth >= SirkuitBreakpoints.expandedMax ? 4 : 3)
                  : 2;
              final rows = <List<_IndexedWishlistItem>>[];
              for (int i = 0; i < entries.length; i += cols) {
                rows.add(
                  entries.sublist(i, (i + cols).clamp(0, entries.length)),
                );
              }
              return Container(
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(color: tokens.borderDefault, width: 1),
                  ),
                ),
                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                child: Column(
                  children: [
                    for (int r = 0; r < rows.length; r++) ...[
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (int c = 0; c < cols; c++) ...[
                              if (c > 0)
                                const SizedBox(width: SirkuitSpacing.s12),
                              Expanded(
                                child: c < rows[r].length
                                    ? _buildProductTile(
                                        context,
                                        tokens,
                                        rows[r][c].index,
                                        rows[r][c].item,
                                      )
                                    : const SizedBox.shrink(),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (r < rows.length - 1)
                        const SizedBox(height: SirkuitSpacing.s12),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProductTile(
    BuildContext context,
    SirkuitColors tokens,
    int index,
    Map<String, String> item,
  ) {
    final String name = item['name'] ?? 'Produk';
    final String price = item['price'] ?? 'Rp0';
    final String link = item['link'] ?? '';

    final bool isDark = ThemeManager.isDark(context);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? tokens.bgSurfaceRaised : tokens.bgCanvas,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: tokens.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push('/product-detail', extra: item),
          child: Padding(
            padding: const EdgeInsets.all(SirkuitSpacing.s12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Stack(
                      children: [
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(SirkuitSpacing.r8),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              color: tokens.bgMuted,
                              alignment: Alignment.center,
                              child: WishlistHelper.buildThumbnail(
                                item['image'],
                                name,
                                size: 160,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 6,
                          right: 6,
                          child: Material(
                            color: tokens.bgSurface.withValues(alpha: 0.9),
                            shape: CircleBorder(
                              side: isDark
                                  ? BorderSide(color: tokens.borderDefault)
                                  : BorderSide.none,
                            ),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () {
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
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: tokens.textTertiary,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: SirkuitSpacing.s8),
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
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                InkWell(
                  onTap: link.isEmpty
                      ? null
                      : () => WishlistHelper.showMarketplaceSheet(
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
                            style: SirkuitTypography.labelMd(tokens.textBrand),
                          ),
                        ),
                      ],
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
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    color: tokens.bgMuted,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                    border: _isDark
                        ? Border.all(color: tokens.borderDefault)
                        : null,
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: WishlistHelper.buildThumbnail(
                    item['image'],
                    name,
                    size: 64,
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
                        onTap: link.isEmpty
                            ? null
                            : () => WishlistHelper.showMarketplaceSheet(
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
                const SirkuitEmptyIllustration(
                  icon: SirkuitIconName.heart,
                  hue: SirkuitIconHue.orange,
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
