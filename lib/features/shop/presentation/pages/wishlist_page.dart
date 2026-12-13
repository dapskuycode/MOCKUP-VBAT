import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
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

  void _showMarketplaceSheet(
    BuildContext context,
    String productName,
    String link,
  ) {
    WishlistHelper.showMarketplaceSheet(context, productName, link);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final items = WishlistHelper.items;

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Wishlist Saya',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
        actions: [
          if (items.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() {
                  WishlistHelper.items.clear();
                });
              },
              child: Text(
                'Hapus semua',
                style: SirkuitTypography.labelMd(tokens.textBrand),
              ),
            ),
        ],
      ),
      body: items.isEmpty
          ? const SirkuitStateView(
              icon: SirkuitIconName.heart,
              hue: SirkuitIconHue.orange,
              title: 'Wishlist masih kosong',
              description:
                  'Simpan alat dan sparepart favorit dari toko mitra sponsor di halaman Belanja.',
            )
          : ListView(
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              physics: const BouncingScrollPhysics(),
              children: [
                SirkuitAdaptiveBody(
                  maxWidth: 760,
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (var index = 0; index < items.length; index++) ...[
                        _buildWishlistCard(tokens, items[index], index),
                        const SizedBox(height: SirkuitSpacing.s12),
                      ],
                      const SizedBox(height: SirkuitSpacing.s8),
                      Text(
                        'Wishlist hanya pengingat. Pembelian tetap di toko marketplace mitra.',
                        textAlign: TextAlign.center,
                        style: SirkuitTypography.bodySm(tokens.textTertiary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildWishlistCard(
    SirkuitColors tokens,
    Map<String, dynamic> item,
    int index,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        onTap: () => context.push('/product-detail', extra: item),
        child: Padding(
          padding: const EdgeInsets.all(SirkuitSpacing.s12),
          child: Row(
            children: [
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: tokens.bgCanvas,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                ),
                padding: const EdgeInsets.all(SirkuitSpacing.s4),
                child: Center(
                  child: WishlistHelper.buildThumbnail(
                    item['image'],
                    item['name'] ?? '',
                    size: 60,
                  ),
                ),
              ),
              const SizedBox(width: SirkuitSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['name'] ?? 'Produk',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleSm(tokens.textPrimary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s4),
                    Text(
                      item['price'] ?? 'Rp0',
                      style: SirkuitTypography.priceMd(tokens.textPrice),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SirkuitSpacing.s8),
              Column(
                children: [
                  IconButton(
                    icon: Icon(
                      Icons.delete_outline_rounded,
                      color: tokens.statusDanger,
                      size: 20,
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
                  FilledButton(
                    onPressed: () {
                      _showMarketplaceSheet(
                        context,
                        item['name'] ?? 'Produk',
                        item['link'] ?? '',
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.actionPrimary,
                      foregroundColor: tokens.actionOnPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: SirkuitSpacing.s12,
                        vertical: SirkuitSpacing.s8,
                      ),
                      minimumSize: const Size(0, 34),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                      ),
                    ),
                    child: Text(
                      'Beli',
                      style: SirkuitTypography.labelMd(tokens.actionOnPrimary),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
