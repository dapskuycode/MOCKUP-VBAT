import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/features/shop/presentation/widgets/filter_bottom_sheet.dart';

/// Halaman B9 Toko Resmi VBAT (`b9_toko_res` · Figma `94:5772`).
class OfficialStorePage extends StatefulWidget {
  final ApiClient? apiClient;
  const OfficialStorePage({super.key, this.apiClient});

  @override
  State<OfficialStorePage> createState() => _OfficialStorePageState();
}

class _OfficialStorePageState extends State<OfficialStorePage> {
  List<String> get _categories => {
    'Semua',
    for (final item in _items) '${item['category']}',
  }.toList();

  static String _brandOf(Map<String, dynamic> item) =>
      (item['brand'] ?? '').toString().trim();

  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Semua';
  String _sortBy = 'newest';
  int _minPrice = 0;
  int _maxPrice = 5000000;
  Set<String> _brands = const {};
  bool _isLoading = true;
  bool _failed = false;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _fetchOfficialProducts();
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _fetchOfficialProducts() async {
    setState(() {
      _isLoading = true;
      _failed = false;
    });
    List<Map<String, dynamic>>? items;
    try {
      final api = widget.apiClient ?? ApiClient(dio: Dio());
      final res = await api.get('/shop/official-store');
      items = [
        for (final row in (res.data['data'] as List).whereType<Map>())
          Map<String, dynamic>.from(row),
      ];
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _items = items ?? const [];
      _failed = items == null;
      _isLoading = false;
    });
  }

  String _formatRupiah(num value) {
    final str = value.toInt().toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
      buf.write(str[i]);
    }
    return 'Rp${buf.toString()}';
  }

  ProductFilterResult get _filter => ProductFilterResult(
    category: _selectedCategory,
    minPrice: _minPrice,
    maxPrice: _maxPrice,
    brands: _brands,
  );

  List<Map<String, dynamic>> _itemsMatching(ProductFilterResult filter) {
    final query = _searchController.text.trim().toLowerCase();
    final list = _items.where((item) {
      final category = (item['category'] ?? '').toString();
      if (filter.category != 'Semua' && category != filter.category) {
        return false;
      }
      final price = (item['price'] as num? ?? 0).toInt();
      if (price < filter.minPrice || price > filter.maxPrice) return false;
      if (filter.brands.isNotEmpty && !filter.brands.contains(_brandOf(item))) {
        return false;
      }
      if (query.isNotEmpty) {
        final name = (item['name'] ?? '').toString().toLowerCase();
        if (!name.contains(query) && !category.toLowerCase().contains(query)) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (_sortBy) {
      case 'price_asc':
        list.sort(
          (a, b) => (a['price'] as num? ?? 0).compareTo(b['price'] as num? ?? 0),
        );
      case 'price_desc':
        list.sort(
          (a, b) => (b['price'] as num? ?? 0).compareTo(a['price'] as num? ?? 0),
        );
      default:
        break;
    }
    return list;
  }

  String get _sortLabel => switch (_sortBy) {
    'price_asc' => 'Termurah',
    'price_desc' => 'Termahal',
    _ => 'Terbaru',
  };

  Future<void> _openFilterSheet() async {
    final result = await FilterBottomSheet.show(
      context,
      initialFilter: _filter,
      categories: _categories,
      brands: {
        for (final item in _items)
          if (_brandOf(item).isNotEmpty) _brandOf(item),
      }.toList(),
      matchingCountBuilder: (filter) => _itemsMatching(filter).length,
    );
    if (result == null || !mounted) return;
    setState(() {
      _selectedCategory = result.category;
      _brands = result.brands;
      _minPrice = result.minPrice;
      _maxPrice = result.maxPrice;
    });
  }

  void _handleProductTap(Map<String, dynamic> item) {
    // Official products have their own table: their id is not a product id.
    final String link = (item['marketplace_url'] ?? '').toString();
    WishlistHelper.showMarketplaceSheet(
      context,
      (item['name'] ?? '').toString(),
      link,
      storeName: (item['store'] ?? 'VBAT Official').toString(),
      wishlistItem: {
        'name': (item['name'] ?? '').toString(),
        'price': _formatRupiah(item['price'] as num? ?? 0),
        'store': (item['store'] ?? 'VBAT Official').toString(),
        'tier': (item['tier'] ?? 'Diamond').toString(),
        'image': (item['image_url'] ?? '').toString(),
        'link': link,
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, _, _) {
        final tokens = ThemeManager.tokens(context);
        final isDark = ThemeManager.isDark(context);
        final items = _itemsMatching(_filter);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: tokens.bgCanvas,
            appBar: AppBar(
              backgroundColor: tokens.bgSurface,
              foregroundColor: tokens.textPrimary,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 56,
              titleSpacing: 4,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
                tooltip: 'Kembali',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: Text(
                'Toko Resmi VBAT',
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.tune_rounded, color: tokens.textPrimary),
                  tooltip: 'Filter produk',
                  onPressed: _openFilterSheet,
                ),
              ],
              bottom: isDark
                  ? PreferredSize(
                      preferredSize: const Size.fromHeight(1),
                      child: Container(height: 1, color: tokens.borderDefault),
                    )
                  : null,
            ),
            body: SafeArea(
              top: false,
              child: SirkuitAdaptiveBody(
                maxWidth: 1080,
                padding: EdgeInsets.zero,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final columns = SirkuitBreakpoints.productColumns(
                      constraints.maxWidth,
                    );
                    final double itemWidth =
                        (constraints.maxWidth - 32 - ((columns - 1) * 12)) /
                        columns;
                    final bool largeText =
                        MediaQuery.textScalerOf(context).scale(1) > 1.35;
                    final double mainAxisExtent =
                        itemWidth + (largeText ? 168.0 : 132.0);

                    return CustomScrollView(
                      slivers: [
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              _buildSearchBar(tokens),
                              const SizedBox(height: SirkuitSpacing.s12),
                              if (_categories.length > 2) ...[
                                _buildCategoryChips(),
                                const SizedBox(height: SirkuitSpacing.s12),
                              ],
                              _buildSortHeader(tokens),
                              const SizedBox(height: SirkuitSpacing.s12),
                            ]),
                          ),
                        ),
                        if (_isLoading)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: CircularProgressIndicator(),
                            ),
                          )
                        else if (_failed)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: SirkuitStatePresets.serverError(
                              onRetry: _fetchOfficialProducts,
                            ),
                          )
                        else if (_items.isEmpty)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: SirkuitStateView(
                              icon: SirkuitIconName.shop,
                              title: 'Belum ada produk resmi',
                              description:
                                  'Produk Toko Resmi VBAT akan muncul di sini.',
                            ),
                          )
                        else if (items.isEmpty)
                          SliverFillRemaining(
                            hasScrollBody: false,
                            child: Padding(
                              padding: const EdgeInsets.all(SirkuitSpacing.s24),
                              child: SirkuitStatePresets.emptySearch(
                                _searchController.text.trim(),
                                onReset: () {
                                  _searchController.clear();
                                  setState(() {
                                    _selectedCategory = 'Semua';
                                    _minPrice = 0;
                                    _maxPrice = 5000000;
                                    _brands = const {};
                                  });
                                },
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: columns,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    mainAxisExtent: mainAxisExtent,
                                  ),
                              delegate: SliverChildBuilderDelegate((
                                context,
                                index,
                              ) {
                                final item = items[index];
                                final category =
                                    (item['category'] ?? '').toString();
                                final bool isEbook = category == 'E-book';
                                final imageUrl = resolveMediaUrl(
                                  item['image_url'],
                                );
                                final bool canBuy =
                                    SafeLink.classify(
                                      '${item['marketplace_url'] ?? ''}',
                                    ) ==
                                    SafeLinkKind.external;

                                return SirkuitProductCard(
                                  title: (item['name'] ?? '').toString(),
                                  price: _formatRupiah(
                                    item['price'] as num? ?? 0,
                                  ),
                                  discountLabel:
                                      (item['badge'] ?? 'Resmi').toString(),
                                  ratingInfo: canBuy
                                      ? 'Beli di marketplace'
                                      : 'Tautan belum tersedia',
                                  storeName:
                                      (item['store'] ?? 'VBAT Official')
                                          .toString(),
                                  storeTier:
                                      (item['tier'] ?? 'Diamond').toString(),
                                  onTap: canBuy
                                      ? () => _handleProductTap(item)
                                      : null,
                                  image: imageUrl.startsWith('http')
                                      ? Image.network(
                                          imageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) =>
                                              _buildOfficialPlaceholder(
                                                tokens,
                                                isEbook: isEbook,
                                              ),
                                        )
                                      : _buildOfficialPlaceholder(
                                          tokens,
                                          isEbook: isEbook,
                                        ),
                                );
                              }, childCount: items.length),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSearchBar(SirkuitColors tokens) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: tokens.borderInput),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Row(
        children: [
          Icon(Icons.search_rounded, size: 20, color: tokens.textTertiary),
          const SizedBox(width: SirkuitSpacing.s8),
          Expanded(
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: SirkuitTypography.bodyMd(tokens.textPrimary),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                hintText: 'Cari e-book atau kaos VBAT',
                hintStyle: SirkuitTypography.bodyMd(tokens.textTertiary),
              ),
            ),
          ),
          if (_searchController.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                _searchController.clear();
                setState(() {});
              },
              child: Icon(
                Icons.close_rounded,
                size: 18,
                color: tokens.textTertiary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < _categories.length; i++) ...[
            if (i > 0) const SizedBox(width: SirkuitSpacing.s8),
            SirkuitChip(
              label: _categories[i],
              selected: _selectedCategory == _categories[i],
              onTap: () => setState(() => _selectedCategory = _categories[i]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSortHeader(SirkuitColors tokens) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Semua produk dibeli di Shopee/Tokopedia VBAT',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: SirkuitTypography.bodySm(tokens.textSecondary),
          ),
        ),
        const SizedBox(width: SirkuitSpacing.s8),
        PopupMenuButton<String>(
          onSelected: (value) => setState(() => _sortBy = value),
          color: tokens.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: tokens.borderDefault),
          ),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'newest', child: Text('Terbaru')),
            PopupMenuItem(value: 'price_asc', child: Text('Termurah')),
            PopupMenuItem(value: 'price_desc', child: Text('Termahal')),
          ],
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _sortLabel,
                  style: SirkuitTypography.labelMd(tokens.textBrand),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.expand_more_rounded,
                  size: 18,
                  color: tokens.textBrand,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOfficialPlaceholder(
    SirkuitColors tokens, {
    required bool isEbook,
  }) {
    return ColoredBox(
      color: tokens.bgBrandSubtle,
      child: Center(
        child: SirkuitIcon(
          isEbook ? SirkuitIconName.ebook : SirkuitIconName.shop,
          size: 48,
        ),
      ),
    );
  }
}
