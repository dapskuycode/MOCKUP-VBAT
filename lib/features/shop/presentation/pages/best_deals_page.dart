

import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class BestDealsPage extends StatefulWidget {
  const BestDealsPage({super.key});

  @override
  State<BestDealsPage> createState() => _BestDealsPageState();
}

class _BestDealsPageState extends State<BestDealsPage> {
  SirkuitColors get _tokens => ThemeManager.tokens(context);
  Color get _primaryBlue => _tokens.actionPrimary;
  Color get _bgLight => _tokens.bgCanvas;
  Color get _cardColor => _tokens.bgSurface;
  Color get _textDark => _tokens.textPrimary;
  Color get _textGray => _tokens.textSecondary;
  Color get _borderColor => _tokens.borderDefault;

  bool _isLoading = true;
  String _programTitle = "BEST DEALS VBAT";
  bool _hasActiveEvent = false;
  String _eventName = "";
  List<Map<String, dynamic>> _products = [];
  String _selectedCategory = "Semua";
  String _sortBy = "default"; // default, discount, price_asc, price_desc
  final TextEditingController _searchController = TextEditingController();

  late Timer _countdownTimer;
  Duration _remainingTime = const Duration(hours: 36, minutes: 45, seconds: 12);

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
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_remainingTime.inSeconds > 0) {
          _remainingTime = Duration(seconds: _remainingTime.inSeconds - 1);
        }
      });
    });
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _countdownTimer.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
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
            _programTitle = res.data['program_title'] ?? "BEST DEALS VBAT";
            _hasActiveEvent = res.data['event_active'] == true;
            _eventName = res.data['event_name'] ?? "";
            _products = rawProds.map((e) => Map<String, dynamic>.from(e)).toList();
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
      _programTitle = "BEST DEALS PILIHAN VBAT";
      _hasActiveEvent = true;
      _eventName = "FLASH SALE SPESIAL VBAT";
      _products = [
        {
          "id": 1,
          "name": "LCD iPhone 11 Pro Max Original Quality",
          "category": "LCD",
          "description": "Layar jernih true-tone display dengan respon sentuh 120Hz.",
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
          "description": "Baterai replacement berkapasitas 6000mAh pure original IC protection.",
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
          "description": "Pemanasan super cepat dalam 2 detik dengan kontrol digital presisi.",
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
          "description": "Stasiun blower suhu presisi aliran udara halus tidak mudah melepuhkan PCB.",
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

    // Filter Kategori
    if (_selectedCategory != "Semua") {
      list = list.where((p) {
        final cat = (p['category'] ?? '').toString().toLowerCase();
        final name = (p['name'] ?? '').toString().toLowerCase();
        final sel = _selectedCategory.toLowerCase();

        if (sel.contains('lcd')) return cat.contains('lcd') || name.contains('lcd') || name.contains('layar');
        if (sel.contains('baterai')) return cat.contains('baterai') || name.contains('baterai') || name.contains('battery');
        if (sel.contains('konektor')) return cat.contains('konektor') || name.contains('konektor') || name.contains('charger') || name.contains('charging');
        if (sel.contains('tools')) return cat.contains('tools') || name.contains('solder') || name.contains('blower') || name.contains('obeng') || name.contains('alat');
        if (sel.contains('aksesoris')) return cat.contains('aksesoris') || name.contains('lem') || name.contains('kawat') || name.contains('tisu');
        return cat.contains(sel) || name.contains(sel);
      }).toList();
    }

    // Filter Search
    final query = _searchController.text.trim().toLowerCase();
    if (query.isNotEmpty) {
      list = list.where((p) {
        final name = (p['name'] ?? '').toString().toLowerCase();
        final desc = (p['description'] ?? '').toString().toLowerCase();
        final sponsor = (p['sponsor'] is Map ? p['sponsor']['name'] ?? '' : '').toString().toLowerCase();
        return name.contains(query) || desc.contains(query) || sponsor.contains(query);
      }).toList();
    }

    // Sorting
    if (_sortBy == 'discount') {
      list.sort((a, b) => ((b['discount_percentage'] as num?) ?? 0).compareTo((a['discount_percentage'] as num?) ?? 0));
    } else if (_sortBy == 'price_asc') {
      list.sort((a, b) => ((a['discount_price'] ?? a['price'] ?? 0) as num).compareTo((b['discount_price'] ?? b['price'] ?? 0) as num));
    } else if (_sortBy == 'price_desc') {
      list.sort((a, b) => ((b['discount_price'] ?? b['price'] ?? 0) as num).compareTo((a['discount_price'] ?? a['price'] ?? 0) as num));
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    final displayProducts = _filteredProducts;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final int cols = SirkuitBreakpoints.productColumns(screenWidth);
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    return Scaffold(
      backgroundColor: _bgLight,
      appBar: AppBar(
        backgroundColor: _cardColor,
        foregroundColor: _textDark,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _borderColor),
        ),
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: _textDark),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Best Deal',
              style: SirkuitTypography.titleMd(_textDark),
            ),
            Text(
              'Rekomendasi harga & kualitas terbaik',
              style: SirkuitTypography.bodySm(_textGray).copyWith(fontSize: 11),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.favorite_border_rounded, color: _textDark),
            tooltip: 'Wishlist',
            onPressed: () => context.push('/wishlist'),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _fetchBestDeals,
              color: _primaryBlue,
              child: SirkuitAdaptiveBody(
                maxWidth: 1200,
                padding: EdgeInsets.zero,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    // --- 1. Header Banner Promo Best Deals (Sirkuit `10:468`) ---
                    SliverToBoxAdapter(
                      child: Container(
                        margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        padding: const EdgeInsets.all(SirkuitSpacing.s16),
                        decoration: BoxDecoration(
                          color: _tokens.bgPromoSubtle,
                          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                          border: Border.all(
                            color: _tokens.badgePromo.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: SirkuitSpacing.s8,
                              runSpacing: SirkuitSpacing.s8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _tokens.badgePromo,
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    'BEST DEAL',
                                    style: SirkuitTypography.labelSm(
                                      _tokens.badgeOnPromo,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                if (_hasActiveEvent)
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: _cardColor,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: _borderColor),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.schedule_rounded,
                                          size: 13,
                                          color: _tokens.textWarning,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          _formatDuration(_remainingTime),
                                          style: SirkuitTypography.labelSm(
                                            _textDark,
                                          ).copyWith(fontFamily: 'monospace'),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: SirkuitSpacing.s8),
                            Text(
                              _hasActiveEvent && _eventName.isNotEmpty
                                  ? _eventName
                                  : _programTitle,
                              style: SirkuitTypography.titleSm(_textDark),
                            ),
                            const SizedBox(height: SirkuitSpacing.s4),
                            Text(
                              _hasActiveEvent
                                  ? 'Diskon spesial untuk produk pilihan mitra terverifikasi.'
                                  : 'Kumpulan suku cadang dan alat servis pilihan dari sponsor resmi VBAT.',
                              style: SirkuitTypography.bodySm(_textGray),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // --- 2. Kategori Filter Chips (`SirkuitChip` `2:19`) ---
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: 36,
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
                              onTap: () => setState(() {
                                _selectedCategory = cat;
                              }),
                            );
                          },
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(
                      child: SizedBox(height: SirkuitSpacing.s12),
                    ),

                    // --- 3. Search & Sort Bar ---
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          children: [
                            Container(
                              decoration: BoxDecoration(
                                color: _cardColor,
                                borderRadius:
                                    BorderRadius.circular(SirkuitSpacing.r12),
                                border: Border.all(color: _borderColor),
                              ),
                              child: TextField(
                                controller: _searchController,
                                style: SirkuitTypography.bodyMd(_textDark),
                                onChanged: (_) => setState(() {}),
                                decoration: InputDecoration(
                                  hintText:
                                      'Cari produk promo, alat, atau sponsor...',
                                  hintStyle: SirkuitTypography.bodyMd(
                                    _tokens.textTertiary,
                                  ),
                                  prefixIcon: Icon(
                                    Icons.search_rounded,
                                    color: _tokens.textTertiary,
                                    size: 20,
                                  ),
                                  suffixIcon:
                                      _searchController.text.isNotEmpty
                                          ? IconButton(
                                              icon: Icon(
                                                Icons.clear_rounded,
                                                size: 18,
                                                color: _textGray,
                                              ),
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() {});
                                              },
                                            )
                                          : null,
                                  border: InputBorder.none,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 13),
                                ),
                              ),
                            ),
                            const SizedBox(height: SirkuitSpacing.s12),
                            SizedBox(
                              height: 36,
                              child: ListView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                children: [
                                  _buildSortChip('Semua Pilihan', 'default'),
                                  const SizedBox(width: SirkuitSpacing.s8),
                                  _buildSortChip(
                                    'Diskon Tertinggi',
                                    'discount',
                                  ),
                                  const SizedBox(width: SirkuitSpacing.s8),
                                  _buildSortChip(
                                    'Harga Termurah',
                                    'price_asc',
                                  ),
                                  const SizedBox(width: SirkuitSpacing.s8),
                                  _buildSortChip(
                                    'Harga Tertinggi',
                                    'price_desc',
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(
                      child: SizedBox(height: SirkuitSpacing.s12),
                    ),

                    // --- 4. Subtitle Jumlah Produk ---
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Menampilkan ${displayProducts.length} produk',
                                style: SirkuitTypography.labelLg(_textDark),
                              ),
                            ),
                            Text(
                              'Diskon Terverifikasi',
                              style: SirkuitTypography.labelMd(
                                _tokens.textSuccess,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SliverToBoxAdapter(
                      child: SizedBox(height: SirkuitSpacing.s8),
                    ),

                    // --- 5. Grid Produk 2 Kolom (`SirkuitProductCard` `3:2`) ---
                    if (displayProducts.isEmpty)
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
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 12,
                            crossAxisSpacing: 12,
                            childAspectRatio: largeText ? 0.48 : 0.566,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final prod = displayProducts[index];
                              return _buildBestDealCard(context, prod);
                            },
                            childCount: displayProducts.length,
                          ),
                        ),
                      ),

                    const SliverToBoxAdapter(child: SizedBox(height: 60)),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSortChip(String label, String value) {
    return SirkuitChip(
      label: label,
      selected: _sortBy == value,
      onTap: () => setState(() {
        _sortBy = value;
      }),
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
    final String? discountLabel = hasDiscount
        ? '-$discPercent%'
        : (prod['badge']?.toString());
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
            'image': imgPath.isNotEmpty ? imgPath : 'assets/images/product_1.png',
            'link':
                (prod['shopee_url'] ?? prod['tokopedia_url'] ?? 'https://shopee.co.id')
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
