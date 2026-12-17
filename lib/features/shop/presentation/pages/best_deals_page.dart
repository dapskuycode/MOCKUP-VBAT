import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/skeleton_loading.dart';

class BestDealsPage extends StatefulWidget {
  const BestDealsPage({super.key});

  @override
  State<BestDealsPage> createState() => _BestDealsPageState();
}

class _BestDealsPageState extends State<BestDealsPage> {
  SirkuitColors get _tokens => ThemeManager.tokens(context);
  bool get _isDark => ThemeManager.isDark(context);

  bool _isLoading = true;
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
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/shop/best-deals');
      if (res.data != null && res.data['data'] != null) {
        final List rawProds = res.data['data'];
        if (mounted) {
          setState(() {
            _products =
                rawProds.map((e) => Map<String, dynamic>.from(e)).toList();
            _isLoading = false;
          });
        }
      } else {
        _fallbackDeals();
      }
    } catch (_) {
      _fallbackDeals();
    }
  }

  void _fallbackDeals() {
    if (!mounted) return;
    setState(() {
      _products = [
        {
          "id": 1,
          "name": "LCD iPhone 11 Pro Max Original Quality",
          "category": "LCD",
          "description":
              "Layar jernih true-tone display dengan respon sentuh 120Hz.",
          "price": 1250000,
          "discount_price": 1062500,
          "discount_percentage": 15,
          "is_event_discount": true,
          "badge": "DISKON 15%",
          "image": "assets/images/product_lcd.png",
          "shopee_url": "https://shopee.co.id/brader_parts",
          "tokopedia_url": "https://tokopedia.com/braderparts",
          "rating": "4.9",
          "sold": "250+",
          "sponsor": {"name": "BraderParts Indonesia", "tier": "PLATINUM"},
        },
        {
          "id": 2,
          "name": "Baterai Infinix Hot 9/10/11 Play BL-58BX Original",
          "category": "Baterai",
          "description":
              "Baterai replacement berkapasitas 6000mAh pure original IC protection.",
          "price": 145000,
          "discount_price": 123250,
          "discount_percentage": 15,
          "is_event_discount": true,
          "badge": "DISKON 15%",
          "image": "assets/images/product_battery.png",
          "shopee_url": "https://shopee.co.id/brader_parts",
          "tokopedia_url": "https://tokopedia.com/braderparts",
          "rating": "4.9",
          "sold": "1.2k+",
          "sponsor": {"name": "BraderParts Indonesia", "tier": "PLATINUM"},
        },
        {
          "id": 3,
          "name": "Solder Listrik T12 Digital Auto Sleep C210 Fast Heating",
          "category": "Tools",
          "description":
              "Pemanasan super cepat dalam 2 detik dengan kontrol digital presisi.",
          "price": 389000,
          "discount_price": 330650,
          "discount_percentage": 15,
          "is_event_discount": true,
          "badge": "HOT DEAL",
          "image": "assets/images/product_1.png",
          "shopee_url": "https://shopee.co.id/titan_tools",
          "tokopedia_url": "https://tokopedia.com/titantools",
          "rating": "4.8",
          "sold": "540+",
          "sponsor": {"name": "TITAN Tools", "tier": "GOLD"},
        },
        {
          "id": 4,
          "name": "Blower Quick 857D Hot Air Gun Digital SMD Rework",
          "category": "Tools",
          "description":
              "Stasiun blower suhu presisi aliran udara halus tidak mudah melepuhkan PCB.",
          "price": 850000,
          "discount_price": 722500,
          "discount_percentage": 15,
          "is_event_discount": true,
          "badge": "BEST SELLER",
          "image": "assets/images/product_1.png",
          "shopee_url": "https://shopee.co.id/titan_tools",
          "tokopedia_url": "https://tokopedia.com/titantools",
          "rating": "5.0",
          "sold": "890+",
          "sponsor": {"name": "TITAN Tools", "tier": "GOLD"},
        },
      ];
      _isLoading = false;
    });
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
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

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
                SliverToBoxAdapter(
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
                        childAspectRatio: largeText ? 0.46 : 0.535,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (_, _) => const ProductCardSkeleton(),
                        childCount: 4,
                      ),
                    ),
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
                        childAspectRatio: largeText ? 0.46 : 0.535,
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
                SliverToBoxAdapter(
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
    final String? discountLabel =
        hasDiscount ? '-$discPercent%' : (prod['badge']?.toString());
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

    final Widget imageWidget = Container(
      color: _tokens.bgMuted,
      child: imgPath.startsWith('http')
          ? Image.network(
              imgPath,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: _tokens.textTertiary,
                ),
              ),
            )
          : Image.asset(
              imgPath.isNotEmpty ? imgPath : 'assets/images/product_1.png',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: _tokens.textTertiary,
                ),
              ),
            ),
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
      image: imageWidget,
      onTap: () {
        WishlistHelper.openProductMarketplace(
          context,
          productName: name,
          shopeeUrl: prod['shopee_url']?.toString(),
          tokopediaUrl: prod['tokopedia_url']?.toString(),
          productId: (prod['id'] as num?)?.toInt(),
          storeName: sponsor,
          wishlistItem: {
            'name': name,
            'price': formattedDisc,
            'image':
                imgPath.isNotEmpty ? imgPath : 'assets/images/product_1.png',
            'link': (prod['shopee_url'] ??
                    prod['tokopedia_url'] ??
                    'https://shopee.co.id')
                .toString(),
          },
          onWishlistChanged: () {
            if (mounted) setState(() {});
          },
        );
      },
    );
  }
}
