import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/features/shop/presentation/widgets/filter_bottom_sheet.dart';

/// Halaman B9 Toko Resmi VBAT (`b9_toko_res` · Figma `94:5772`).
class OfficialStorePage extends StatefulWidget {
  const OfficialStorePage({super.key});

  @override
  State<OfficialStorePage> createState() => _OfficialStorePageState();
}

class _OfficialStorePageState extends State<OfficialStorePage> {
  static const List<String> _categories = [
    'Semua',
    'E-book',
    'Kaos',
    'Merchandise',
  ];

  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Semua';
  String _sortBy = 'newest';
  int _minPrice = 0;
  int _maxPrice = 5000000;
  bool _isLoading = true;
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
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/shop/official-store');
      final raw = res.data is Map ? res.data['data'] : null;
      if (raw is List && raw.isNotEmpty) {
        if (!mounted) return;
        setState(() {
          _items = raw
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList(growable: false);
          _isLoading = false;
        });
        return;
      }
    } catch (_) {
      // Fallback ke katalog resmi default jika endpoint belum tersedia.
    }
    if (!mounted) return;
    setState(() {
      _items = _defaultCatalog;
      _isLoading = false;
    });
  }

  static const List<Map<String, dynamic>> _defaultCatalog = [
    {
      'id': 901,
      'name': 'E-book Skema Power Android',
      'category': 'E-book',
      'price': 79000,
      'badge': 'Resmi',
      'ratingInfo': 'Baca di aplikasi',
      'store': 'VBAT Official',
      'tier': 'Diamond',
      'is_in_app': true,
      'description':
          'Panduan lengkap membaca skema jalur power Android dari titik ukur dasar hingga analisa short.',
    },
    {
      'id': 902,
      'name': 'Kaos VBAT Teknisi · Hitam',
      'category': 'Kaos',
      'price': 125000,
      'badge': 'Resmi',
      'ratingInfo': 'Beli di marketplace',
      'store': 'VBAT Official',
      'tier': 'Diamond',
      'is_in_app': false,
      'shopee_url': 'https://shopee.co.id/vbatponsel',
      'tokopedia_url': 'https://tokopedia.com/vbatponsel',
      'description':
          'Kaos resmi teknisi VBAT berbahan cotton combed 24s nyaman dipakai servis harian.',
    },
    {
      'id': 903,
      'name': 'E-book Reball IC untuk Pemula',
      'category': 'E-book',
      'price': 99000,
      'badge': 'Resmi',
      'ratingInfo': 'Baca di aplikasi',
      'store': 'VBAT Official',
      'tier': 'Diamond',
      'is_in_app': true,
      'description':
          'Langkah praktis angkat, bersihkan, cetak kaki, dan pasang ulang IC BGA secara presisi.',
    },
    {
      'id': 904,
      'name': 'Kaos VBAT Alumni · Navy',
      'category': 'Kaos',
      'price': 125000,
      'badge': 'Resmi',
      'ratingInfo': 'Beli di marketplace',
      'store': 'VBAT Official',
      'tier': 'Diamond',
      'is_in_app': false,
      'shopee_url': 'https://shopee.co.id/vbatponsel',
      'tokopedia_url': 'https://tokopedia.com/vbatponsel',
      'description':
          'Kaos edisi alumni VBAT Ponsel warna navy dengan sablon tahan cuci.',
    },
    {
      'id': 905,
      'name': 'Sticker Pack & Lanyard VBAT',
      'category': 'Merchandise',
      'price': 45000,
      'badge': 'Resmi',
      'ratingInfo': 'Beli di marketplace',
      'store': 'VBAT Official',
      'tier': 'Diamond',
      'is_in_app': false,
      'shopee_url': 'https://shopee.co.id/vbatponsel',
      'tokopedia_url': 'https://tokopedia.com/vbatponsel',
      'description':
          'Set lanyard pengenal alumni dan stiker vinyl anti gores untuk meja kerja.',
    },
    {
      'id': 906,
      'name': 'Multitester Pouch VBAT',
      'category': 'Merchandise',
      'price': 85000,
      'badge': 'Resmi',
      'ratingInfo': 'Beli di marketplace',
      'store': 'VBAT Official',
      'tier': 'Diamond',
      'is_in_app': false,
      'shopee_url': 'https://shopee.co.id/vbatponsel',
      'tokopedia_url': 'https://tokopedia.com/vbatponsel',
      'description':
          'Pouch pelindung multitester dan obeng presisi untuk servis panggilan.',
    },
  ];

  String _formatRupiah(num value) {
    final str = value.toInt().toString();
    final buf = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buf.write('.');
      buf.write(str[i]);
    }
    return 'Rp${buf.toString()}';
  }

  List<Map<String, dynamic>> get _filteredItems {
    final query = _searchController.text.trim().toLowerCase();
    final list = _items.where((item) {
      final category = (item['category'] ?? '').toString();
      if (_selectedCategory != 'Semua' && category != _selectedCategory) {
        return false;
      }
      final price = (item['price'] as num? ?? 0).toInt();
      if (price < _minPrice || price > _maxPrice) return false;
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
      initialFilter: ProductFilterResult(
        category: _selectedCategory,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if (_categories.contains(result.category)) {
        _selectedCategory = result.category;
      } else {
        _selectedCategory = 'Semua';
      }
      _minPrice = result.minPrice;
      _maxPrice = result.maxPrice;
    });
  }

  void _handleProductTap(Map<String, dynamic> item) {
    final bool isInApp = item['is_in_app'] == true;
    if (isInApp) {
      context.push('/product-detail', extra: {
        ...item,
        'price_formatted': _formatRupiah(item['price'] as num? ?? 0),
      });
      return;
    }
    WishlistHelper.openProductMarketplace(
      context,
      productName: (item['name'] ?? '').toString(),
      productId: item['id'] as int?,
      storeName: (item['store'] ?? 'VBAT Official').toString(),
      shopeeUrl: item['shopee_url']?.toString(),
      tokopediaUrl: item['tokopedia_url']?.toString(),
      wishlistItem: {
        'id': (item['id'] ?? 0).toString(),
        'name': (item['name'] ?? '').toString(),
        'price': _formatRupiah(item['price'] as num? ?? 0),
        'store': (item['store'] ?? 'VBAT Official').toString(),
        'tier': (item['tier'] ?? 'Diamond').toString(),
        'shopee_url': (item['shopee_url'] ?? '').toString(),
        'tokopedia_url': (item['tokopedia_url'] ?? '').toString(),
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
        final items = _filteredItems;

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
                              _buildCategoryChips(),
                              const SizedBox(height: SirkuitSpacing.s12),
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
                                final imageUrl =
                                    (item['image_url'] ?? '').toString();

                                return SirkuitProductCard(
                                  title: (item['name'] ?? '').toString(),
                                  price: _formatRupiah(
                                    item['price'] as num? ?? 0,
                                  ),
                                  discountLabel:
                                      (item['badge'] ?? 'Resmi').toString(),
                                  ratingInfo:
                                      (item['ratingInfo'] ??
                                              (isEbook
                                                  ? 'Baca di aplikasi'
                                                  : 'Beli di marketplace'))
                                          .toString(),
                                  storeName:
                                      (item['store'] ?? 'VBAT Official')
                                          .toString(),
                                  storeTier:
                                      (item['tier'] ?? 'Diamond').toString(),
                                  onTap: () => _handleProductTap(item),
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
            'E-book dibayar di aplikasi · kaos dibeli di Shopee/Tokopedia VBAT',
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
