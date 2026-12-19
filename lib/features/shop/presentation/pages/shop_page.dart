import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/skeleton_loading.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/horizontal_sponsor_slider.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/home_header_sliver.dart';
import 'package:vbat_ponsel/features/shop/data/repositories/feed_repository.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';

class ShopPage extends StatefulWidget {
  const ShopPage({super.key});

  @override
  State<ShopPage> createState() => _ShopPageState();
}

class _ShopPageState extends State<ShopPage> {
  SirkuitColors get _tokens => ThemeManager.tokens(context);
  Color get _primaryBlue => _tokens.textBrand;

  bool get _isDark => ThemeManager.isDark(context);
  Color get _bgLight => _tokens.bgCanvas;
  Color get _cardColor => _tokens.bgSurface;
  Color get _textDark => _tokens.textPrimary;
  Color get _textGray => _tokens.textSecondary;
  Color get _borderColor => _tokens.borderDefault;

  // Active Discount Event from Web Database (Synced dynamically with Laravel Web)
  Map<String, dynamic>? _activeEvent = {
    "has_active": false,
  };
  List<Map<String, dynamic>> _activeEvents = [];

  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;
  bool _loadMoreError = false;
  bool _hasReachedEnd = false;
  String? _nextShopCursor;
  bool _hasMoreShopItems = true;

  // Products currently displayed in the randomized infinite scroll grid
  final List<Map<String, String>> _displayedProducts = [];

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

  // Dynamic all store products for main catalog
  List<Map<String, dynamic>> _catalogProducts = [];

  // Dynamic products for Flash Sale & Event Diskon (Synced with Web Backend)
  List<Map<String, dynamic>> _bestDeals = [
    {
      "name": "LCD iPhone 11 Pro Max Original Quality",
      "price": 1250000,
      "discount_price": 1250000,
      "discount_percentage": 0,
      "image": "assets/images/product_lcd.png",
      "partner": "BraderParts",
      "tier": "DIAMOND",
      "link": "https://shopee.co.id/brader_parts",
    },
    {
      "name": "Baterai Infinix Hot 9/10/11 Play BL-58BX",
      "price": 145000,
      "discount_price": 145000,
      "discount_percentage": 0,
      "image": "assets/images/product_battery.png",
      "partner": "BraderParts",
      "tier": "DIAMOND",
      "link": "https://shopee.co.id/brader_parts",
    },
    {
      "name": "Obeng Set Magnetik 24 in 1 Presisi S2",
      "price": 45000,
      "discount_price": 45000,
      "discount_percentage": 0,
      "image": "assets/images/product_1.png",
      "partner": "TITAN Tools",
      "tier": "PLATINUM",
      "link": "https://shopee.co.id/titan_tools",
    },
    {
      "name": "Flux Amtech NC-559-ASM 10cc",
      "price": 85000,
      "discount_price": 85000,
      "discount_percentage": 0,
      "image": "assets/images/product_1.png",
      "partner": "TITAN Tools",
      "tier": "PLATINUM",
      "link": "https://shopee.co.id/titan_tools",
    },
    {
      "name": "Solder Listrik T12 Digital Auto Sleep",
      "price": 389000,
      "discount_price": 389000,
      "discount_percentage": 0,
      "image": "assets/images/product_1.png",
      "partner": "TITAN Tools",
      "tier": "PLATINUM",
      "link": "https://shopee.co.id/titan_tools",
    },
    {
      "name": "Blower Quick 857D Hot Air Gun Digital",
      "price": 850000,
      "discount_price": 850000,
      "discount_percentage": 0,
      "image": "assets/images/product_1.png",
      "partner": "TITAN Tools",
      "tier": "PLATINUM",
      "link": "https://shopee.co.id/titan_tools",
    },
    {
      "name": "Baterai Samsung S20 Ultra Original IC",
      "price": 249000,
      "discount_price": 249000,
      "discount_percentage": 0,
      "image": "assets/images/product_battery.png",
      "partner": "BT-ACC",
      "tier": "GOLD",
      "link": "https://shopee.co.id",
    },
  ];

  // --- State untuk kategori yang dipilih ---
  String _selectedCategory = "Semua";

  // Flash sale timer
  late Timer _flashSaleTimer;
  Duration _flashSaleTime = const Duration(hours: 2, minutes: 48, seconds: 15);


  // Mapping kategori
  final Map<String, String> _categoryMap = {
    "Semua": "Semua",
    "LCD & Layar": "LCD",
    "Baterai": "Baterai",
    "Konektor\nCharging": "Konektor",
    "Tools & Alat": "Tools",
    "Aksesoris": "Aksesoris",
  };

  List<Map<String, String>> get _availableFilteredProducts {
    final sourceList = _catalogProducts.isNotEmpty ? _catalogProducts : _bestDeals;
    final list = sourceList.map((p) {
      final origPrice = _formatRupiah(p['price'] ?? 0);
      final discPrice = _formatRupiah(p['discount_price'] ?? p['price'] ?? 0);
      final rawTier = p['sponsor'] != null && p['sponsor']['tier'] != null
          ? p['sponsor']['tier']
          : (p['tier'] ?? 'PARTNER');
      return {
        "id": (p['id'] ?? 0).toString(),
        "name": (p['name'] ?? '').toString(),
        "price": discPrice,
        "original_price": origPrice,
        "discount": "${p['discount_percentage'] ?? 0}%",
        "rating": (p['rating'] ?? '4.9').toString(),
        "sold": (p['sold'] ?? '250+').toString(),
        "category": (p['category'] ?? 'Tools').toString(),
        "image": (p['image'] ?? 'assets/images/product_1.png').toString(),
        "link": (p['shopee_url'] ?? p['link'] ?? 'https://shopee.co.id/brader_parts').toString(),
        "partner": (p['sponsor'] != null && p['sponsor']['name'] != null ? p['sponsor']['name'] : (p['partner'] ?? 'Mitra VBAT')).toString(),
        "tier": rawTier.toString().toUpperCase(),
      };
    }).toList();

    if (_selectedCategory == "Semua") return list;
    return list
        .where((p) => (p["category"] ?? '').toLowerCase().contains(_selectedCategory.toLowerCase()))
        .toList();
  }

  // Acak & tambahkan sejumlah produk ke grid yang sedang tampil
  void _appendRandomBatch(int count) {
    final candidates = _availableFilteredProducts;
    if (candidates.isEmpty) return;
    final random = Random();
    // Shuffled pool untuk variasi acak natural tanpa duplikasi beruntun
    final pool = List<Map<String, String>>.from(candidates)..shuffle(random);
    for (int i = 0; i < count; i++) {
      _displayedProducts.add(Map<String, String>.from(pool[i % pool.length]));
    }
  }

  // Reset dan muat ulang produk acak awal (Figma F2 Rule 7: kelipatan 12 item per halaman)
  void _resetAndPopulateDisplayedProducts() {
    _displayedProducts.clear();
    _appendRandomBatch(12);
  }

  void _selectCategory(String cat) {
    setState(() {
      _selectedCategory = cat;
      _hasReachedEnd = false;
      _loadMoreError = false;
      _resetAndPopulateDisplayedProducts();
    });
  }

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _resetAndPopulateDisplayedProducts();
    _fetchActiveEvent();
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 400) {
        _loadMore();
      }
    });

    _flashSaleTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_flashSaleTime.inSeconds > 0) {
          _flashSaleTime = Duration(seconds: _flashSaleTime.inSeconds - 1);
        }
      });
    });
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _fetchActiveEvent() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/shop/events/active');
      if (res.data != null && res.data['has_active_event'] == true) {
        final List rawEvents = res.data['events'] ?? (res.data['data'] != null ? [res.data['data']] : []);
        final parsedEvents = rawEvents.map((e) => Map<String, dynamic>.from(e)).toList();
        if (mounted) {
          setState(() {
            _activeEvents = parsedEvents;
            if (parsedEvents.isNotEmpty) {
              _activeEvent = {
                "id": parsedEvents.first['id'],
                "name": parsedEvents.first['name'],
                "value": parsedEvents.first['value'],
                "banner_text": parsedEvents.first['banner_text'],
                "has_active": true,
              };
            }
          });
        }
      } else if (res.data != null && res.data['has_active_event'] == false) {
        if (mounted) {
          setState(() {
            _activeEvents = [];
            _activeEvent = {"has_active": false};
          });
        }
      }

      // Fetch dynamic products with calculated event discount (Best Deals)
      final dealsRes = await dio.get('/shop/best-deals');
      if (dealsRes.data != null && dealsRes.data['data'] != null) {
        final List list = dealsRes.data['data'];
        if (list.isNotEmpty && mounted) {
          setState(() {
            _bestDeals = list.map((item) => Map<String, dynamic>.from(item)).toList();
          });
        }
      }

      // Fetch all store products for main catalog
      try {
        final prodsRes = await dio.get('/shop/products');
        if (prodsRes.data != null && prodsRes.data['data'] != null) {
          final List list = prodsRes.data['data'];
          if (list.isNotEmpty && mounted) {
            setState(() {
              _catalogProducts = list.map((item) => Map<String, dynamic>.from(item)).toList();
              _resetAndPopulateDisplayedProducts();
            });
          }
        }
      } catch (_) {}

      // Fetch dynamic horizontal sponsor banners (Kelipatan 12 produk, 1 - 6 slide)
      final bannerRes = await dio.get('/banners/shop-horizontal');
      if (bannerRes.data != null && bannerRes.data['data'] != null) {
        final List list = bannerRes.data['data'];
        if (mounted) {
          setState(() {
            if (list.isEmpty) {
              _horizontalSponsorBanners = [];
            } else {
              _horizontalSponsorBanners = list.map((item) {
                return {
                  "id": item['id'],
                  "title": item['title'] ?? '',
                  "sponsor": item['sponsor_name'] ?? item['sponsor']?['name'] ?? 'Sponsor',
                  "tier": (item['tier'] ?? item['sponsor']?['tier'] ?? 'PARTNER').toString().toUpperCase(),
                  "image": item['media_path'] ?? 'assets/images/banner_braderparts.png',
                  "media_type": item['media_type'] ?? 'image',
                  "link": item['target_url'] ?? 'https://shopee.co.id',
                };
              }).toList();
            }
          });
        }
      }
    } catch (_) {
      // Offline fallback
    }

    // Initial Shop Feed from FeedRepository
    try {
      final initialFeed = await FeedRepository.getShopFeed(perPage: 12);
      if (mounted && initialFeed.items.isNotEmpty) {
        setState(() {
          _nextShopCursor = initialFeed.nextCursor;
          _hasMoreShopItems = initialFeed.hasMore;
          
          final existingNames = _catalogProducts.map((p) => p['name']).toSet();
          for (final item in initialFeed.items) {
            if (!existingNames.contains(item['name'])) {
              _catalogProducts.add(item);
              existingNames.add(item['name']);
            }
          }
          _resetAndPopulateDisplayedProducts();
        });
      }
    } catch (_) {}
  }

  void _loadMore() async {
    if (_isLoadingMore || _hasReachedEnd) return;
    setState(() {
      _isLoadingMore = true;
      _loadMoreError = false;
    });

    // Cek feed berikutnya dari backend jika cursor masih tersedia (12 item = 6 baris penuh)
    if (_hasMoreShopItems && _nextShopCursor != null) {
      try {
        final feedRes = await FeedRepository.getShopFeed(
          cursor: _nextShopCursor,
          perPage: 12,
        );

        if (mounted) {
          _nextShopCursor = feedRes.nextCursor;
          _hasMoreShopItems = feedRes.hasMore;

          final existingNames = _catalogProducts.map((p) => p['name']).toSet();
          for (final item in feedRes.items) {
            if (!existingNames.contains(item['name'])) {
              _catalogProducts.add(item);
              existingNames.add(item['name']);
            }
          }
          if (!_hasMoreShopItems && _nextShopCursor == null) {
            _hasReachedEnd = true;
          }
        }
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _isLoadingMore = false;
          _loadMoreError = true;
        });
        return;
      }
    }

    // Delay shimmer loading halus 600ms, lalu tambahkan 12 produk (kelipatan penuh sebelum banner)
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() {
      _appendRandomBatch(12);
      if (!_hasMoreShopItems && _displayedProducts.length >= 24) {
        _hasReachedEnd = true;
      }
      _isLoadingMore = false;
    });
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _scrollController.dispose();
    _flashSaleTimer.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(d.inHours);
    final minutes = twoDigits(d.inMinutes.remainder(60));
    final seconds = twoDigits(d.inSeconds.remainder(60));
    return "$hours:$minutes:$seconds";
  }

  @override
  Widget build(BuildContext context) {
    if (_displayedProducts.isEmpty && _availableFilteredProducts.isNotEmpty) {
      _resetAndPopulateDisplayedProducts();
    }
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    return Scaffold(
      backgroundColor: _bgLight,
      body: RefreshIndicator(
        onRefresh: _fetchActiveEvent,
        color: _primaryBlue,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            // --- 1. Header (`SearchBar` + Wishlist + Notif Figma 10:455) ---
            const HomeHeaderSliver(
              searchHint: 'Cari sparepart, alat, mitra',
              wishlistFirst: true,
            ),

            // --- 1.1 Event Diskon Banner (`10:468` Event diskon dari web admin) ---
            if (_activeEvents.isNotEmpty || (_activeEvent?['has_active'] == true))
              SliverToBoxAdapter(
                child: _buildShopDiscountEventBanner(context),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: SirkuitSpacing.s16)),

            // --- 2. Quick Filter Row (3 Kartu Sejajar `10:473`) ---
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s16,
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _buildQuickFilter(
                          SirkuitIconName.tools,
                          'Semua Alat',
                          'Semua',
                          iconSize: 22,
                          onTap: () {
                            _selectCategory('Semua');
                            _scrollController.animateTo(
                              420,
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeInOut,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      Expanded(
                        child: _buildQuickFilter(
                          SirkuitIconName.bestdeal,
                          'Best Deal',
                          'Diskon terbaik',
                          iconSize: 28,
                          onTap: () => context.push('/best-deals'),
                        ),
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      Expanded(
                        child: _buildQuickFilter(
                          SirkuitIconName.partner,
                          'Mitra Resmi',
                          'Produk terjamin',
                          iconSize: 28,
                          onTap: () {
                            _scrollController.animateTo(
                              260,
                              duration: const Duration(milliseconds: 500),
                              curve: Curves.easeInOut,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // --- 3. Kategori Icon Grid (5 Ikon Duotone Sirkuit `10:486`) ---
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  SirkuitSpacing.s16,
                  SirkuitSpacing.s20,
                  SirkuitSpacing.s16,
                  SirkuitSpacing.s20,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildCategoryIcon(
                        SirkuitIconName.lcd,
                        SirkuitIconHue.blue,
                        'LCD & Layar',
                      ),
                    ),
                    Expanded(
                      child: _buildCategoryIcon(
                        SirkuitIconName.battery,
                        SirkuitIconHue.green,
                        'Baterai',
                      ),
                    ),
                    Expanded(
                      child: _buildCategoryIcon(
                        SirkuitIconName.connector,
                        SirkuitIconHue.amber,
                        'Konektor\nCharging',
                      ),
                    ),
                    Expanded(
                      child: _buildCategoryIcon(
                        SirkuitIconName.tools,
                        SirkuitIconHue.orange,
                        'Tools & Alat',
                      ),
                    ),
                    Expanded(
                      child: _buildCategoryIcon(
                        SirkuitIconName.accessories,
                        SirkuitIconHue.sky,
                        'Aksesoris',
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // --- 4. Brand & Mitra Resmi (`StoreRow` `10:510` · `CW-09`) ---
            const SliverToBoxAdapter(child: _BrandPartnerShowcase()),

            // --- 4.1 Toko Resmi VBAT (`94:5901`) ---
            SliverToBoxAdapter(
              child: Material(
                color: _cardColor,
                child: InkWell(
                  onTap: () => context.push('/official-store'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SirkuitSpacing.s16,
                      vertical: SirkuitSpacing.s12,
                    ),
                    decoration: BoxDecoration(
                      border: Border(
                        top: BorderSide(color: _borderColor),
                        bottom: BorderSide(color: _borderColor),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: _tokens.bgBrandSubtle,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          alignment: Alignment.center,
                          child: const SirkuitIcon(
                            SirkuitIconName.ebook,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: SirkuitSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Toko Resmi VBAT',
                                style: SirkuitTypography.labelLg(_textDark),
                              ),
                              Text(
                                'E-book, kaos & merchandise alumni',
                                style: SirkuitTypography.bodySm(_textGray),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: _tokens.textTertiary,
                          size: 22,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: SirkuitSpacing.s20)),

            // --- 5. Best Deal Horizontal Strip (`10:549` + `10:552`) ---
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SirkuitSpacing.s16,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: SirkuitSpacing.s8,
                            runSpacing: SirkuitSpacing.s4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                'Best Deal',
                                style: SirkuitTypography.titleMd(_textDark),
                              ),
                              if (_activeEvent != null &&
                                  _activeEvent!['has_active'] == true)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _tokens.bgPromoSubtle,
                                    borderRadius: BorderRadius.circular(6),
                                    border: _isDark
                                        ? Border.all(
                                            color: _tokens.statusWarning
                                                .withValues(alpha: 0.3),
                                          )
                                        : null,
                                  ),
                                  child: Text(
                                    _formatDuration(_flashSaleTime),
                                    style: SirkuitTypography.labelSm(
                                      _tokens.textPrice,
                                    ).copyWith(fontFamily: 'monospace'),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: () => context.push('/best-deals'),
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Text(
                              'Lihat semua',
                              style: SirkuitTypography.labelMd(_primaryBlue),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  SizedBox(
                    height: largeText ? 310 : 272,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(
                        horizontal: SirkuitSpacing.s16,
                      ),
                      physics: const BouncingScrollPhysics(),
                      itemCount: _bestDeals.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: SirkuitSpacing.s12),
                      itemBuilder: (context, idx) {
                        final item = _bestDeals[idx];
                        final origPrice = _formatRupiah(item['price'] ?? 0);
                        final discPrice = _formatRupiah(
                          item['discount_price'] ?? item['price'] ?? 0,
                        );
                        final int discNum =
                            (item['discount_percentage'] as num?)?.toInt() ?? 0;
                        final String? discLabel =
                            discNum > 0 ? '-$discNum%' : null;
                        final String partnerName = (item['sponsor'] != null &&
                                item['sponsor']['name'] != null
                            ? item['sponsor']['name']
                            : (item['partner'] ?? 'Mitra VBAT'))
                            .toString();
                        final String partnerTier = (item['sponsor'] != null &&
                                item['sponsor']['tier'] != null
                            ? item['sponsor']['tier']
                            : (item['tier'] ?? 'PARTNER'))
                            .toString()
                            .toUpperCase();
                        return _buildFlashSaleCard(
                          item['name'] ?? '',
                          discPrice,
                          origPrice,
                          discLabel,
                          item['image'] ?? 'assets/images/product_battery.png',
                          partnerName: partnerName,
                          partnerTier: partnerTier,
                          partnerLogo: extractSponsorLogo(item),
                          link: (item['shopee_url'] ??
                                  item['link'] ??
                                  'https://shopee.co.id/brader_parts')
                              .toString(),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),

            // --- 6. Rekomendasi Header (`10:598`) ---
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: Wrap(
                  spacing: SirkuitSpacing.s8,
                  runSpacing: SirkuitSpacing.s8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Rekomendasi untukmu',
                      style: SirkuitTypography.titleMd(_textDark),
                    ),
                    if (_selectedCategory != 'Semua')
                      GestureDetector(
                        onTap: () => _selectCategory('Semua'),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _tokens.bgBrandSubtle,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.rFull,
                            ),
                            border: _isDark
                                ? Border.all(
                                    color: _tokens.textBrand.withValues(
                                      alpha: 0.25,
                                    ),
                                  )
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _selectedCategory,
                                style: SirkuitTypography.labelSm(_primaryBlue),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.close_rounded,
                                size: 14,
                                color: _primaryBlue,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),

            // --- 7. Grid Rekomendasi + Sponsor Banner (`10:600`) ---
            ..._buildRecommendationSlivers(_displayedProducts),

            // Empty state jika kategori terpilih belum memiliki produk
            if (_displayedProducts.isEmpty && !_isLoadingMore)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(SirkuitSpacing.s24),
                  child: SirkuitStateView(
                    icon: SirkuitIconName.box,
                    hue: SirkuitIconHue.blue,
                    title: 'Belum ada produk',
                    description: 'Belum ada produk untuk kategori ini.',
                  ),
                ),
              ),

            // Skeleton loading placeholder & FeedFooter (`F1` `52:5557` + `50:295` + `50:313`)
            if (_isLoadingMore)
              const SliverPadding(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                sliver: SliverToBoxAdapter(
                  child: FeedLoadingSkeletonRow(mixedHomeFeed: false),
                ),
              ),
            if (_displayedProducts.isNotEmpty)
              SliverToBoxAdapter(
                child: SirkuitFeedFooter(
                  state: _loadMoreError
                      ? SirkuitFeedFooterState.error
                      : (_hasReachedEnd
                          ? SirkuitFeedFooterState.end
                          : SirkuitFeedFooterState.loading),
                  onRetry: _loadMore,
                  onScrollTop: _scrollToTop,
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 100)),
          ],
        ),
      ),
    );
  }

  // --- Build Recommendation Slivers with sparse sponsor banners (F2 Rule 7) ---
  List<Widget> _buildRecommendationSlivers(
    List<Map<String, String>> products,
  ) {
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;
    final int cols = SirkuitBreakpoints.productColumns(screenWidth);
    List<Widget> slivers = [];
    int groupSize = 6;
    int groupIndex = 0;
    int i = 0;
    int totalCount = products.length;

    while (i < totalCount) {
      final int startIndex = i;
      final int end = (startIndex + groupSize < totalCount)
          ? startIndex + groupSize
          : totalCount;
      final int count = end - startIndex;
      final bool isFinalGroup = end >= totalCount;
      // F2 Rule 7 (58:6051): produk ganjil di ujung dipasangkan dengan kartu "Lihat produk lain".
      final bool appendTailCard = isFinalGroup && count % cols != 0;

      slivers.add(
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: largeText ? 0.46 : 0.55,
            ),
            delegate: SliverChildBuilderDelegate((context, index) {
              if (appendTailCard && index == count) {
                return _buildSeeMoreProductsCard(context);
              }
              final productIndex = (startIndex + index) % products.length;
              final product = products[productIndex];
              final int? promoDiscount =
                  (_activeEvent != null && _activeEvent!['has_active'] == true)
                      ? (_activeEvent!['value'] as num?)?.toInt()
                      : null;
              return _buildProductCard(
                context,
                product,
                promoDiscount: promoDiscount,
              );
            }, childCount: count + (appendTailCard ? 1 : 0)),
          ),
        ),
      );

      // Sisipkan sponsor banner setiap 2 grup (kelipatan 12 produk)
      if (end < totalCount &&
          groupIndex % 2 == 1 &&
          _horizontalSponsorBanners.isNotEmpty) {
        slivers.add(SliverToBoxAdapter(child: _buildSponsorBanner(groupIndex)));
      }

      groupIndex++;
      i = end;
    }
    return slivers;
  }

  /// Kartu penyeimbang di ujung grid ganjil (`F2 Rule 7`, `58:6051`).
  Widget _buildSeeMoreProductsCard(BuildContext context) {
    final bool isFiltered = _selectedCategory != 'Semua';
    return Container(
      decoration: BoxDecoration(
        color: _tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: _tokens.borderDefault),
        boxShadow: SirkuitShadows.card(_isDark),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          onTap: () {
            if (isFiltered) {
              _selectCategory('Semua');
            } else {
              context.push('/best-deals');
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(SirkuitSpacing.s16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SirkuitIconTile(
                  icon: SirkuitIconName.shop,
                  hue: SirkuitIconHue.blue,
                  size: SirkuitIconTileSize.s48,
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  'Lihat produk lain',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.titleSm(_tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s4),
                Text(
                  isFiltered
                      ? 'Tampilkan semua kategori'
                      : 'Cek promo Best Deal mitra',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.bodySm(_tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  isFiltered ? 'Lihat semua' : 'Buka Best Deal',
                  style: SirkuitTypography.labelMd(_tokens.textBrand),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Backlog 2.2: Dynamic horizontal sponsor banners (1 - 6 slides)
  List<Map<String, dynamic>> _horizontalSponsorBanners = [
    {
      "title": "Diskon Akbar BraderParts 30%",
      "sponsor": "BraderParts Indonesia",
      "tier": "PLATINUM",
      "image": "assets/images/banner_braderparts.png",
      "link": "https://shopee.co.id/brader_parts",
    },
    {
      "title": "TITAN Tools: Peralatan Presisi Teknisi",
      "sponsor": "TITAN Tools Official",
      "tier": "GOLD",
      "image": "assets/images/banner_promo_diskon.png",
      "link": "https://tokopedia.com",
    },
  ];

  // --- Sponsor Banner Carousel (disisipkan setiap 12 card produk - rasio sama persis dengan Beranda) ---
  Widget _buildSponsorBanner(int groupIndex) {
    return HorizontalSponsorSlider(
      banners: _horizontalSponsorBanners,
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      aspectRatio: 2.7,
      borderRadius: 12,
    );
  }

  // --- Best Deal Card (`SirkuitProductCard(compact: true)`) ---
  Widget _buildFlashSaleCard(
    String name,
    String price,
    String originalPrice,
    String? discount,
    String assetImage, {
    required String partnerName,
    required String partnerTier,
    String partnerLogo = '',
    required String link,
  }) {
    final Widget imageWidget = Container(
      color: _tokens.bgMuted,
      child: assetImage.startsWith('http')
          ? Image.network(
              assetImage,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: SirkuitIcon(SirkuitIconName.phone, size: 32),
              ),
            )
          : Image.asset(
              assetImage,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: SirkuitIcon(SirkuitIconName.phone, size: 32),
              ),
            ),
    );

    return SizedBox(
      width: 136,
      child: SirkuitProductCard(
        compact: true,
        title: name,
        price: price,
        originalPrice: discount != null ? originalPrice : null,
        discountLabel: discount,
        storeName: partnerName,
        storeTier: partnerTier,
        storeTierIcon: SponsorTierStore.iconFor(partnerTier),
        image: imageWidget,
        onTap: () {
          context.push(
            '/product-detail',
            extra: {
              'name': name,
              'price': price,
              'original_price': discount != null ? originalPrice : null,
              'discount_label': discount,
              'image': assetImage,
              'rating': '4.9',
              'sold': '250+',
              'partner': partnerName,
              'tier': partnerTier,
              'partner_logo': partnerLogo,
              'sponsor_logo': partnerLogo,
              'link': link,
            },
          );
        },
      ),
    );
  }

  // --- Event Diskon Card (`10:468` Event diskon dari web admin) ---
  Widget _buildShopDiscountEventBanner(BuildContext context) {
    final Map<String, dynamic> event = _activeEvents.isNotEmpty
        ? _activeEvents.first
        : (_activeEvent ?? const <String, dynamic>{});
    final String name =
        (event['name'] ?? 'Flash Event Diskon').toString().trim();
    final String subtitle =
        (event['banner_text'] ?? 'Diskon spesial untuk produk pilihan mitra')
            .toString()
            .trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Material(
        color: _tokens.bgPromoSubtle,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          side: _isDark
              ? BorderSide(
                  color: _tokens.statusWarning.withValues(alpha: 0.3),
                )
              : BorderSide.none,
        ),
        child: InkWell(
          onTap: () => context.push('/discount-event', extra: event),
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          child: Padding(
            padding: const EdgeInsets.all(SirkuitSpacing.s16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: _tokens.badgePromo,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                  ),
                  child: Text(
                    'BEST DEAL',
                    style: SirkuitTypography.labelSm(_tokens.badgeOnPromo),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${name.isNotEmpty ? name : 'Flash Event Diskon'} · berakhir ${_formatDuration(_flashSaleTime)}',
                  style: SirkuitTypography.titleSm(_tokens.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle.isNotEmpty
                      ? subtitle
                      : 'Diskon spesial untuk produk pilihan mitra',
                  style: SirkuitTypography.bodySm(_tokens.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // --- Quick Filter Card (`10:473`) ---
  Widget _buildQuickFilter(
    SirkuitIconName icon,
    String title,
    String subtitle, {
    double iconSize = 24,
    bool isActive = false,
    required VoidCallback onTap,
  }) {
    return Material(
      color: isActive ? _tokens.bgBrandSubtle : _tokens.bgSurface,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: isActive
                ? Border.all(color: _tokens.actionPrimary, width: 1.5)
                : (_isDark ? Border.all(color: _tokens.borderDefault) : null),
            boxShadow: isActive ? null : SirkuitShadows.card(_isDark),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SirkuitIcon(icon, size: iconSize),
              const SizedBox(height: 2),
              Text(
                title,
                style: SirkuitTypography.labelMd(
                  isActive ? _primaryBlue : _textDark,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: SirkuitTypography.bodySm(_tokens.textTertiary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Category Icon with active highlight (`10:486` / `9:90`) ---
  Widget _buildCategoryIcon(
    SirkuitIconName icon,
    SirkuitIconHue hue,
    String label,
  ) {
    final String mappedKey = _categoryMap[label] ?? label;
    final bool isActive = _selectedCategory == mappedKey;

    return GestureDetector(
      onTap: () {
        if (_selectedCategory == mappedKey) {
          _selectCategory('Semua');
        } else {
          _selectCategory(mappedKey);
        }
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 68),
        child: Column(
          children: [
            Container(
              decoration: isActive
                  ? BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _tokens.actionPrimary,
                        width: 2,
                      ),
                    )
                  : null,
              child: SirkuitIconTile(
                icon: icon,
                hue: hue,
                size: SirkuitIconTileSize.s48,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: SirkuitTypography.labelSm(
                isActive ? _primaryBlue : _textGray,
              ).copyWith(height: 14 / 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    Map<String, dynamic> product, {
    int? promoDiscount,
  }) {
    final bool isPromoXtra = promoDiscount != null && promoDiscount > 0;
    final String title = product['name'] ?? '';
    final String price = product['price'] ?? '';
    final String rating = product['rating'] ?? '';
    final String sold = product['sold'] ?? '';
    final String image = product['image'] ?? 'assets/images/product_1.png';
    final String storeName = (product['partner'] ?? 'Mitra VBAT').toString();
    final String storeTier = (product['tier'] ?? 'PARTNER').toString();

    final String? originalPrice = isPromoXtra
        ? 'Rp${((int.tryParse(price.replaceAll(RegExp(r'[^0-9]'), '')) ?? 100000) / (1.0 - (promoDiscount / 100.0))).round()}'
            .replaceAllMapped(
              RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
              (m) => '${m[1]}.',
            )
        : null;

    final String? ratingInfo = rating.isNotEmpty && sold.isNotEmpty
        ? '$rating · $sold terjual'
        : sold.isNotEmpty
        ? '$sold terjual'
        : null;

    final Widget imageWidget = Container(
      color: _tokens.bgMuted,
      child: image.startsWith('http')
          ? Image.network(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.image_outlined,
                  color: _tokens.textTertiary,
                ),
              ),
            )
          : Image.asset(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.image_outlined,
                  color: _tokens.textTertiary,
                ),
              ),
            ),
    );

    return SirkuitProductCard(
      title: title,
      price: price,
      originalPrice: originalPrice,
      discountLabel: isPromoXtra ? '-$promoDiscount%' : null,
      ratingInfo: ratingInfo,
      storeName: storeName,
      storeTier: storeTier,
      storeTierIcon: SponsorTierStore.iconFor(storeTier),
      image: imageWidget,
      topRightOverlay: GestureDetector(
        onTap: () {
          WishlistHelper.toggleWishlist(context, {
            'name': title,
            'price': price,
            'image': image,
            'link': product['link'] ?? 'https://shopee.co.id/brader_parts',
          });
          setState(() {});
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: _tokens.bgSurface.withValues(alpha: 0.9),
            shape: BoxShape.circle,
          ),
          child: Icon(
            WishlistHelper.isWishlisted(title)
                ? Icons.favorite_rounded
                : Icons.favorite_border_rounded,
            color: WishlistHelper.isWishlisted(title)
                ? _tokens.statusDanger
                : _tokens.textSecondary,
            size: 16,
          ),
        ),
      ),
      onTap: () => context.push('/product-detail', extra: product),
    );
  }
}

// --- Brand & Mitra Resmi (`10:507` + `10:510` `SponsorStoreCard`) ---
class _BrandPartnerShowcase extends StatefulWidget {
  const _BrandPartnerShowcase();

  @override
  State<_BrandPartnerShowcase> createState() => _BrandPartnerShowcaseState();
}

class _BrandPartnerShowcaseState extends State<_BrandPartnerShowcase> {
  /// Daftar mitra. Selalu diisi dari API /sponsors/partners.
  ///
  /// CW-09: tidak ada lagi daftar mitra, produk, harga, atau tautan contoh
  /// yang dipatok di kode. Bila API tidak mengembalikan data, bagian ini tidak
  /// ditampilkan sama sekali sehingga aplikasi tidak pernah menayangkan mitra
  /// yang tidak ada.
  List<Map<String, dynamic>> _partners = [];

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _fetchPartnersFromApi();
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  Future<void> _fetchPartnersFromApi() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/sponsors/partners');
      if (res.data != null && res.data['data'] != null) {
        final List list = res.data['data'];
        if (list.isNotEmpty && mounted) {
          setState(() {
            _partners = list.map((item) {
              final tier = (item['tier'] ?? 'PARTNER').toString().toUpperCase();
              Color color = const Color(0xFF3182CE);
              if (item['tier_color'] != null &&
                  item['tier_color'].toString().startsWith('#')) {
                try {
                  color = Color(
                    int.parse(
                      item['tier_color'].toString().replaceFirst('#', '0xFF'),
                    ),
                  );
                } catch (_) {}
              }

              final List prods = (item['products'] as List?) ?? [];
              return {
                "id": item['id'],
                "name": item['name'] ?? '',
                "short_name": item['short_name'] ??
                    (item['name'] ?? '').toString().split(' ').first,
                "tier": tier,
                "tier_label": item['tier_label'] ?? tier,
                "color": color,
                "verified": item['verified'] ?? true,
                "logo": item['logo'] ?? '',
                "description": item['description'] ?? '',
                "website_url": item['website_url'] ?? '',
                "marketplace_url": item['marketplace_url'] ?? '',
                "whatsapp": item['whatsapp'],
                "products": prods.map((p) {
                  return {
                    "id": p['id'],
                    "name": p['name'] ?? '',
                    "price": p['price'] ?? 0,
                    "category": p['category'] ?? 'Sparepart',
                    "image": p['image'] ?? '',
                    "rating": (p['rating'] ?? '').toString(),
                    "sold": (p['sold'] ?? '').toString(),
                    "link": p['link'] ?? '',
                  };
                }).toList(),
              };
            }).toList();
          });
        }
      }
    } catch (_) {
      // CW-09: gagal memuat berarti bagian mitra tidak ditampilkan.
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_partners.isEmpty) return const SizedBox.shrink();

    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Brand & Mitra Resmi',
                  style: SirkuitTypography.titleMd(tokens.textPrimary),
                ),
              ),
              InkWell(
                onTap: () =>
                    context.push('/sponsor-detail', extra: _partners.first),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 4,
                  ),
                  child: Text(
                    'Semua brand',
                    style: SirkuitTypography.labelMd(tokens.textBrand),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: SirkuitSpacing.s12),
        SizedBox(
          height: 298,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s16),
            physics: const BouncingScrollPhysics(),
            itemCount: _partners.length,
            separatorBuilder: (_, _) => const SizedBox(width: SirkuitSpacing.s12),
            itemBuilder: (context, index) {
              final p = _partners[index];
              final String pTier = (p['tier'] ?? 'PARTNER').toString();
              final String name = (p['name'] ?? '').toString();
              final String desc = (p['description'] ?? '').toString();
              final String logo = (p['logo'] ?? '').toString();
              final List prods = (p['products'] as List?) ?? const [];

              return Container(
                width: 260,
                padding: const EdgeInsets.all(SirkuitSpacing.s12),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  border: isDark
                      ? Border.all(color: tokens.borderDefault)
                      : null,
                  boxShadow: SirkuitShadows.card(isDark),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white,
                            border: Border.all(color: tokens.borderDefault),
                          ),
                          child: ClipOval(
                            child: logo.startsWith('http')
                                ? Image.network(
                                    logo,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: SirkuitIcon(
                                        SirkuitIconName.shop,
                                        size: 22,
                                      ),
                                    ),
                                  )
                                : logo.isNotEmpty
                                ? Image.asset(
                                    logo,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: SirkuitIcon(
                                        SirkuitIconName.shop,
                                        size: 22,
                                      ),
                                    ),
                                  )
                                : const Center(
                                    child: SirkuitIcon(
                                      SirkuitIconName.shop,
                                      size: 22,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SponsorTierBadge(
                                rawTier: pTier,
                                size: TierBadgeSize.m,
                                iconSource: SponsorTierStore.iconFor(pTier),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SirkuitTypography.titleSm(
                                  tokens.textPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      desc.isNotEmpty ? desc : 'Mitra resmi suku cadang & alat VBAT',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const SirkuitIcon(SirkuitIconName.star, size: 16),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            '${prods.length} produk resmi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SirkuitTypography.labelMd(
                              tokens.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        for (int thumbIdx = 0; thumbIdx < 3; thumbIdx++) ...[
                          Expanded(
                            child: Container(
                              height: 72,
                              decoration: BoxDecoration(
                                color: tokens.bgMuted,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: thumbIdx < prods.length
                                  ? _buildStoreThumb(
                                      (prods[thumbIdx]['image'] ?? '')
                                          .toString(),
                                      tokens,
                                    )
                                  : const Center(
                                      child: SirkuitIcon(
                                        SirkuitIconName.box,
                                        size: 20,
                                      ),
                                    ),
                            ),
                          ),
                          if (thumbIdx < 2) const SizedBox(width: 6),
                        ],
                      ],
                    ),
                    const Spacer(),
                    SirkuitButton(
                      label: 'Kunjungi Toko',
                      variant: SirkuitButtonVariant.secondary,
                      onPressed: () =>
                          context.push('/sponsor-detail', extra: p),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: SirkuitSpacing.s16),
      ],
    );
  }

  Widget _buildStoreThumb(String img, SirkuitColors tokens) {
    if (img.startsWith('http')) {
      return Image.network(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.image_outlined,
          size: 20,
          color: tokens.textTertiary,
        ),
      );
    }
    if (img.isNotEmpty) {
      return Image.asset(
        img,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Icon(
          Icons.image_outlined,
          size: 20,
          color: tokens.textTertiary,
        ),
      );
    }
    return const Center(child: SirkuitIcon(SirkuitIconName.box, size: 20));
  }
}
