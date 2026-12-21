import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/core/widgets/skeleton_loading.dart';

class BestDealsPage extends StatefulWidget {
  final ApiClient? apiClient;
  const BestDealsPage({super.key, this.apiClient});

  @override
  State<BestDealsPage> createState() => _BestDealsPageState();
}

class _BestDealsPageState extends State<BestDealsPage> {
  SirkuitColors get _tokens => ThemeManager.tokens(context);
  bool get _isDark => ThemeManager.isDark(context);

  bool _isLoading = true;
  bool _failed = false;
  List<Map<String, dynamic>> _products = [];
  String _selectedCategory = "Semua";
  String _sortBy = "discount"; // discount, default, price_asc, price_desc
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<String> _categories = [
    "Semua",
    "LCD & Layar",
    "Baterai",
    "Konektor",
    "Tools",
    "Aksesoris",
  ];

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _fetchBestDeals();
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  String _formatRupiah(num value) {
    final str = value.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return "Rp${buffer.toString()}";
  }

  String get _sortLabel => switch (_sortBy) {
    'discount' => 'Diskon tertinggi',
    'price_asc' => 'Harga termurah',
    'price_desc' => 'Harga tertinggi',
    _ => 'Semua pilihan',
  };

  Future<void> _fetchBestDeals() async {
    var products = <Map<String, dynamic>>[];
    var failed = false;
    try {
      final api = widget.apiClient ?? ApiClient(dio: Dio());
      final res = await api.get('/shop/best-deals');
      products = [
        for (final row in res.data['data'] as List)
          Map<String, dynamic>.from(row as Map),
      ];
    } catch (_) {
      failed = true;
    }
    if (!mounted) return;
    setState(() {
      _products = products;
      _failed = failed;
      _isLoading = false;
    });
  }

  void _retry() {
    setState(() => _isLoading = true);
    _fetchBestDeals();
  }

  List<Map<String, dynamic>> get _filteredProducts {
    var list = List<Map<String, dynamic>>.from(_products);

    if (_selectedCategory != "Semua") {
      list = list.where((p) {
        final cat = (p['category'] ?? '').toString().toLowerCase();
        final name = (p['name'] ?? '').toString().toLowerCase();
        final sel = _selectedCategory.toLowerCase();

        if (sel.contains('lcd')) {
          return cat.contains('lcd') || name.contains('lcd') || name.contains('layar');
        }
        if (sel.contains('baterai')) {
          return cat.contains('baterai') || name.contains('baterai') || name.contains('battery');
        }
        if (sel.contains('konektor')) {
          return cat.contains('konektor') ||
              name.contains('konektor') ||
              name.contains('charger') ||
              name.contains('charging');
        }
        if (sel.contains('tools')) {
          return cat.contains('tools') ||
              name.contains('solder') ||
              name.contains('blower') ||
              name.contains('obeng') ||
              name.contains('alat');
        }
        if (sel.contains('aksesoris')) {
          return cat.contains('aksesoris') ||
              name.contains('lem') ||
              name.contains('kawat') ||
              name.contains('tisu');
        }
        return cat.contains(sel) || name.contains(sel);
      }).toList();
    }

    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((p) {
        final name = (p['name'] ?? '').toString().toLowerCase();
        final desc = (p['description'] ?? '').toString().toLowerCase();
        final sponsor =
            (p['sponsor'] is Map ? p['sponsor']['name'] ?? '' : '')
                .toString()
                .toLowerCase();
        return name.contains(query) ||
            desc.contains(query) ||
            sponsor.contains(query);
      }).toList();
    }

    if (_sortBy == 'discount') {
      list.sort(
        (a, b) => ((b['discount_percentage'] as num?) ?? 0).compareTo(
          (a['discount_percentage'] as num?) ?? 0,
        ),
      );
    } else if (_sortBy == 'price_asc') {
      list.sort(
        (a, b) => ((a['discount_price'] ?? a['price'] ?? 0) as num).compareTo(
          (b['discount_price'] ?? b['price'] ?? 0) as num,
        ),
      );
    } else if (_sortBy == 'price_desc') {
      list.sort(
        (a, b) => ((b['discount_price'] ?? b['price'] ?? 0) as num).compareTo(
          (a['discount_price'] ?? a['price'] ?? 0) as num,
        ),
      );
    }

    return list;
  }

  void _showSortSheet(BuildContext context) {
    final tokens = _tokens;
    const options = [
      (label: 'Semua pilihan', value: 'default'),
      (label: 'Diskon tertinggi', value: 'discount'),
      (label: 'Harga termurah', value: 'price_asc'),
      (label: 'Harga tertinggi', value: 'price_desc'),
    ];

    showModalBottomSheet<void>(
      context: context,
      barrierColor: const Color(0x8C0F141C),
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
        side: _isDark
            ? BorderSide(color: tokens.borderDefault)
            : BorderSide.none,
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.borderStrong,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Urutkan produk',
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              const SizedBox(height: 8),
              for (final opt in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    opt.label,
                    style: SirkuitTypography.bodyMd(
                      _sortBy == opt.value
                          ? tokens.textBrand
                          : tokens.textPrimary,
                    ).copyWith(
                      fontWeight: _sortBy == opt.value
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                  trailing: _sortBy == opt.value
                      ? Icon(Icons.check_rounded, color: tokens.textBrand)
                      : null,
                  onTap: () {
                    setState(() => _sortBy = opt.value);
                    Navigator.pop(ctx);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final displayProducts = _filteredProducts;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final int cols = SirkuitBreakpoints.productColumns(screenWidth);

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
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Best Deal',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.tune_rounded, color: tokens.textPrimary),
              tooltip: 'Urutkan',
              onPressed: () => _showSortSheet(context),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _fetchBestDeals,
          color: tokens.actionPrimary,
          child: SirkuitAdaptiveBody(
            maxWidth: 1200,
            padding: EdgeInsets.zero,
            child: CustomScrollView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(
                parent: BouncingScrollPhysics(),
              ),
              slivers: [
                // --- 1. SearchBar (`10:841`) ---
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                        border: isDark
                            ? Border.all(color: tokens.borderDefault)
                            : null,
                        boxShadow: SirkuitShadows.card(isDark),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: SirkuitTypography.bodyMd(tokens.textPrimary),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Cari produk promo, alat, atau sponsor…',
                          hintStyle: SirkuitTypography.bodyMd(
                            tokens.textTertiary,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: tokens.textTertiary,
                            size: 20,
                          ),
                          suffixIcon: _searchController.text.isNotEmpty
                              ? IconButton(
                                  icon: Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                    color: tokens.textTertiary,
                                  ),
                                  onPressed: () {
                                    _searchController.clear();
                                    setState(() {});
                                  },
                                )
                              : null,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                // --- 2. Kategori Chips (`10:844` / `SirkuitChip` `2:19`) ---
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 34,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _categories.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: SirkuitSpacing.s8),
                      itemBuilder: (context, idx) {
                        final cat = _categories[idx];
                        return SirkuitChip(
                          label: cat,
                          selected: _selectedCategory == cat,
                          onTap: () => setState(() => _selectedCategory = cat),
                        );
                      },
                    ),
                  ),
                ),

                // --- 3. Sort & Counter Row (`10:855`) ---
                if (_failed)
                  const SliverToBoxAdapter(child: SizedBox(height: 12))
                else SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${displayProducts.length} produk diskon terverifikasi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SirkuitTypography.bodySm(tokens.textSecondary),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _showSortSheet(context),
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 2,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _sortLabel,
                                  style: SirkuitTypography.labelMd(
                                    tokens.textBrand,
                                  ),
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
                    ),
                  ),
                ),

                // --- 4. Grid Produk / Skeleton / Empty (`10:860`) ---
                if (_isLoading)
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: SirkuitProductCard.gridAspectRatio(context),
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (_, _) => const ProductCardSkeleton(),
                        childCount: 4,
                      ),
                    ),
                  )
                else if (_failed)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: SirkuitStatePresets.serverError(onRetry: _retry),
                  )
                else if (displayProducts.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: EdgeInsets.all(SirkuitSpacing.s24),
                      child: SirkuitStateView(
                        icon: SirkuitIconName.search,
                        hue: SirkuitIconHue.blue,
                        title: 'Belum ada produk',
                        description:
                            'Tidak ada produk yang cocok dengan pencarian atau filter ini.',
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverGrid(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: SirkuitProductCard.gridAspectRatio(context),
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _buildBestDealCard(
                          context,
                          displayProducts[index],
                        ),
                        childCount: displayProducts.length,
                      ),
                    ),
                  ),

                // --- 5. Feed Footer (`50:313`) ---
                if (!_failed) SliverToBoxAdapter(
                  child: _isLoading
                      ? const SirkuitFeedFooter(
                          state: SirkuitFeedFooterState.loading,
                        )
                      : SirkuitFeedFooter(
                          state: SirkuitFeedFooterState.end,
                          onScrollTop: () {
                            if (_scrollController.hasClients) {
                              _scrollController.animateTo(
                                0,
                                duration: const Duration(milliseconds: 400),
                                curve: Curves.easeOutCubic,
                              );
                            }
                          },
                        ),
                ),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBestDealCard(BuildContext context, Map<String, dynamic> prod) {
    final name = (prod['name'] ?? 'Produk').toString();
    final origPrice = (prod['price'] as num?) ?? 0;
    final discPrice = (prod['discount_price'] as num?) ?? origPrice;
    final discPercent = (prod['discount_percentage'] as num?)?.toInt() ?? 0;
    final hasDiscount = discPercent > 0 && discPrice < origPrice;
    final imgPath = (prod['image'] ?? prod['image_path'] ?? '').toString();
    final sponsor = (prod['sponsor'] is Map
            ? prod['sponsor']['name'] ?? 'Mitra Resmi'
            : 'Mitra Resmi')
        .toString();
    final tier = (prod['sponsor'] is Map
            ? prod['sponsor']['tier'] ?? 'PARTNER'
            : 'PARTNER')
        .toString()
        .toUpperCase();
    final String? discountLabel = hasDiscount ? '-$discPercent%' : null;
    final String rating = (prod['rating'] ?? '').toString();
    final String sold = (prod['sold'] ?? '').toString();
    final String? ratingInfo = rating.isNotEmpty && sold.isNotEmpty
        ? '$rating · $sold terjual'
        : rating.isNotEmpty
        ? rating
        : sold.isNotEmpty
        ? '$sold terjual'
        : null;
    final String formattedDisc = _formatRupiah(discPrice);
    final String resolvedImg = resolveMediaUrl(imgPath);
    final bool isFav = WishlistHelper.items.any((x) => x['name'] == name);

    final Widget imageWidget = Container(
      color: _tokens.bgMuted,
      child: resolvedImg.startsWith('http')
          ? Image.network(
              resolvedImg,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  SirkuitProductCard.placeholder(context),
            )
          : resolvedImg.startsWith('assets/')
          ? Image.asset(
              resolvedImg,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  SirkuitProductCard.placeholder(context),
            )
          : SirkuitProductCard.placeholder(context),
    );

    return SirkuitProductCard(
      title: name,
      price: formattedDisc,
      originalPrice: hasDiscount ? _formatRupiah(origPrice) : null,
      discountLabel: discountLabel,
      ratingInfo: ratingInfo,
      storeName: sponsor,
      storeTier: tier,
      storeTierIcon: SponsorTierStore.iconFor(tier),
      topRightOverlay: GestureDetector(
        onTap: () {
          WishlistHelper.toggleWishlist(context, {
            'id': prod['id'],
            'name': name,
            'price': formattedDisc,
            'image': resolvedImg,
            'partner': sponsor,
            'tier': tier,
            'link': (prod['shopee_url'] ?? prod['tokopedia_url'] ?? '').toString(),
          });
          setState(() {});
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: _tokens.bgSurface.withValues(alpha: 0.9),
            shape: BoxShape.circle,
            border: _isDark ? Border.all(color: _tokens.borderDefault) : null,
          ),
          child: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFav ? _tokens.statusDanger : _tokens.textSecondary,
            size: 16,
          ),
        ),
      ),
      image: imageWidget,
      onTap: () {
        final String partnerLogo = extractSponsorLogo(prod);
        context.push(
          '/product-detail',
          extra: {
            ...prod,
            'id': prod['id'],
            'name': name,
            'price': formattedDisc,
            if (hasDiscount) 'original_price': _formatRupiah(origPrice),
            'discount_label': ?discountLabel,
            'image': resolvedImg,
            'partner': sponsor,
            'tier': tier,
            'partner_logo': partnerLogo,
            'sponsor_logo': partnerLogo,
          },
        );
      },
    );
  }
}
