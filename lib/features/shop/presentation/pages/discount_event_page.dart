import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/skeleton_loading.dart';

class DiscountEventPage extends StatefulWidget {
  final Map<String, dynamic>? initialEventData;
  const DiscountEventPage({super.key, this.initialEventData});

  @override
  State<DiscountEventPage> createState() => _DiscountEventPageState();
}

class _DiscountEventPageState extends State<DiscountEventPage> {
  static const List<String> _categories = [
    'Semua',
    'LCD & Layar',
    'Baterai',
    'Tools',
    'Konektor',
    'Aksesoris',
  ];

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  bool _isLoading = true;
  Map<String, dynamic>? _event;
  List<Map<String, dynamic>> _products = [];
  String _selectedCategory = 'Semua';
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  Timer? _countdownTimer;
  Duration _remainingTime = const Duration(
    hours: 2,
    minutes: 14,
    seconds: 33,
  );

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    if (widget.initialEventData != null) {
      _event = Map<String, dynamic>.from(widget.initialEventData!);
      _syncRemainingFromEvent(_event);
    }
    _fetchEventData();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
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
    _countdownTimer?.cancel();
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  void _syncRemainingFromEvent(Map<String, dynamic>? event) {
    if (event == null) return;
    final rawEnd = (event['ends_at'] ?? event['end_at'])?.toString();
    if (rawEnd == null || rawEnd.isEmpty) return;
    final parsed = DateTime.tryParse(rawEnd);
    if (parsed == null) return;
    final diff = parsed.difference(DateTime.now());
    if (diff.inSeconds > 0) {
      _remainingTime = diff;
    }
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
    return 'Rp${buffer.toString()}';
  }

  Future<void> _fetchEventData() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/shop/events/active');
      if (res.data != null &&
          res.data['has_active_event'] == true &&
          res.data['data'] != null) {
        final data = Map<String, dynamic>.from(res.data['data'] as Map);
        final List rawProds = data['products'] ?? [];
        if (mounted) {
          setState(() {
            _event = data;
            _syncRemainingFromEvent(data);
            _products = rawProds
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
            _isLoading = false;
          });
        }
      } else {
        _fallbackEvent();
      }
    } catch (_) {
      _fallbackEvent();
    }
  }

  void _fallbackEvent() {
    if (!mounted) return;
    setState(() {
      _event ??= {
        'name': 'Flash Event Diskon',
        'badge_label': 'BEST DEAL',
        'type': 'percentage',
        'value': 18,
        'banner_text': 'Diskon spesial untuk produk pilihan',
      };
      _products = [
        {
          'id': 3,
          'name': 'Solder Listrik T12 Digital Auto Sleep',
          'price': 420000,
          'discount_price': 390000,
          'discount_percentage': 18,
          'rating': '4.8',
          'sold': '120',
          'image': 'assets/images/product_1.png',
          'category': 'Tools',
          'sponsor': {'name': 'BraderParts', 'tier': 'DIAMOND'},
          'shopee_url': 'https://shopee.co.id/brader_parts',
        },
        {
          'id': 2,
          'name': 'Baterai Infinix Hot 9/10/11 Play BL-58BX',
          'price': 420000,
          'discount_price': 145000,
          'discount_percentage': 18,
          'rating': '4.8',
          'sold': '120',
          'image': 'assets/images/product_battery.png',
          'category': 'Baterai',
          'sponsor': {'name': 'BraderParts', 'tier': 'DIAMOND'},
          'shopee_url': 'https://shopee.co.id/brader_parts',
        },
        {
          'id': 1,
          'name': 'LCD iPhone 11 Pro Max Original Quality',
          'price': 1250000,
          'discount_price': 1062500,
          'discount_percentage': 15,
          'rating': '4.9',
          'sold': '85',
          'image': 'assets/images/product_lcd.png',
          'category': 'LCD & Layar',
          'sponsor': {'name': 'BraderParts', 'tier': 'DIAMOND'},
          'shopee_url': 'https://shopee.co.id/brader_parts',
        },
        {
          'id': 4,
          'name': 'Blower Quick 857D Hot Air Gun Digital',
          'price': 850000,
          'discount_price': 722500,
          'discount_percentage': 15,
          'rating': '4.9',
          'sold': '190',
          'image': 'assets/images/product_1.png',
          'category': 'Tools',
          'sponsor': {'name': 'TITAN Tools', 'tier': 'PLATINUM'},
          'shopee_url': 'https://shopee.co.id/titan_tools',
        },
      ];
      _isLoading = false;
    });
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();
    return _products.where((p) {
      final name = (p['name'] ?? '').toString().toLowerCase();
      final cat = (p['category'] ?? '').toString().toLowerCase();

      final matchesQuery = query.isEmpty || name.contains(query);
      final matchesCategory =
          _selectedCategory == 'Semua' ||
          cat.contains(_selectedCategory.toLowerCase()) ||
          name.contains(_selectedCategory.toLowerCase());

      return matchesQuery && matchesCategory;
    }).toList();
  }

  void _shareEvent(String title, String subtitle) {
    Clipboard.setData(ClipboardData(text: '$title — $subtitle'));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Info event diskon disalin'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final String eventName = (_event?['name'] ?? 'Flash Event Diskon')
        .toString()
        .trim();
    final String bannerText =
        (_event?['banner_text'] ?? 'Diskon spesial untuk produk pilihan')
            .toString()
            .trim();
    final String badgeLabel = (_event?['badge_label'] ?? 'BEST DEAL')
        .toString()
        .trim()
        .toUpperCase();
    final displayProducts = _filteredProducts;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final int cols = SirkuitBreakpoints.productColumns(screenWidth);
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    final String twoHours = _remainingTime.inHours
        .clamp(0, 99)
        .toString()
        .padLeft(2, '0');
    final String twoMinutes = (_remainingTime.inMinutes % 60)
        .toString()
        .padLeft(2, '0');
    final String twoSeconds = (_remainingTime.inSeconds % 60)
        .toString()
        .padLeft(2, '0');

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
            eventName.isEmpty ? 'Flash Event Diskon' : eventName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            IconButton(
              icon: Icon(Icons.share_rounded, color: tokens.textPrimary),
              tooltip: 'Bagikan event',
              onPressed: () => _shareEvent(eventName, bannerText),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _fetchEventData,
          color: tokens.actionPrimary,
          child: CustomScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              // --- 1. Event Header (`11:1065`) ---
              SliverToBoxAdapter(
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: tokens.bgPromoSubtle,
                    border: isDark
                        ? Border(
                            bottom: BorderSide(
                              color: tokens.statusWarning.withValues(
                                alpha: 0.3,
                              ),
                            ),
                          )
                        : null,
                  ),
                  padding: const EdgeInsets.all(SirkuitSpacing.s16),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.badgePromo,
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.r4,
                                ),
                              ),
                              child: Text(
                                badgeLabel.isEmpty ? 'BEST DEAL' : badgeLabel,
                                style: SirkuitTypography.labelSm(
                                  tokens.badgeOnPromo,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              bannerText.isEmpty
                                  ? 'Diskon spesial untuk produk pilihan'
                                  : bannerText,
                              style: SirkuitTypography.titleMd(
                                tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Berakhir dalam',
                                  style: SirkuitTypography.bodySm(
                                    tokens.textSecondary,
                                  ),
                                ),
                                _buildCountdownPill(tokens, isDark, twoHours),
                                _buildCountdownPill(tokens, isDark, twoMinutes),
                                _buildCountdownPill(tokens, isDark, twoSeconds),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // --- 2. Search & Category Filter Chips (`11:1078`, `11:1081`) ---
              SliverToBoxAdapter(
                child: SirkuitAdaptiveBody(
                  maxWidth: 1200,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r12,
                            ),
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
                              hintText: 'Cari produk diskon…',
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
                                        color: tokens.textTertiary,
                                        size: 18,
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
                                vertical: 11,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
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
                              onTap: () =>
                                  setState(() => _selectedCategory = cat),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                    ],
                  ),
                ),
              ),

              // --- 3. Product Grid (`11:1090`) ---
              if (_isLoading)
                SliverToBoxAdapter(
                  child: SirkuitAdaptiveBody(
                    maxWidth: 1200,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: largeText ? 0.46 : 0.535,
                      ),
                      itemCount: 4,
                      itemBuilder: (_, _) => const ProductCardSkeleton(),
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
                          'Tidak ada produk diskon yang cocok dengan pencarian atau kategori ini.',
                    ),
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: SirkuitAdaptiveBody(
                    maxWidth: 1200,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: largeText ? 0.46 : 0.535,
                      ),
                      itemCount: displayProducts.length,
                      itemBuilder: (context, index) =>
                          _buildDiscountCard(context, displayProducts[index]),
                    ),
                  ),
                ),

              // --- 4. Feed Footer (`50:313`) ---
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
    );
  }

  Widget _buildCountdownPill(
    SirkuitColors tokens,
    bool isDark,
    String value,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: isDark ? tokens.bgSurface : tokens.textPrimary,
        borderRadius: BorderRadius.circular(6),
        border: isDark
            ? Border.all(color: tokens.statusWarning.withValues(alpha: 0.35))
            : null,
      ),
      child: Text(
        value,
        style: SirkuitTypography.labelMd(
          isDark ? tokens.textPrimary : tokens.bgSurface,
        ),
      ),
    );
  }

  Widget _buildDiscountCard(BuildContext context, Map<String, dynamic> prod) {
    final tokens = _tokens;
    final String name = (prod['name'] ?? 'Produk Diskon').toString();
    final num origPrice = (prod['price'] as num?) ?? 0;
    final num discPrice = (prod['discount_price'] as num?) ?? origPrice;
    final int discPercent = (prod['discount_percentage'] as num?)?.toInt() ?? 0;
    final bool hasDiscount = discPercent > 0 && discPrice < origPrice;
    final String imgPath = (prod['image'] ?? prod['image_path'] ?? '')
        .toString();
    final String sponsor = (prod['sponsor'] is Map
            ? prod['sponsor']['name'] ?? 'Mitra Resmi'
            : 'Mitra Resmi')
        .toString();
    final String tier = (prod['sponsor'] is Map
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
      color: tokens.bgMuted,
      child: imgPath.startsWith('http')
          ? Image.network(
              imgPath,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: tokens.textTertiary,
                ),
              ),
            )
          : Image.asset(
              imgPath.isNotEmpty ? imgPath : 'assets/images/product_1.png',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: tokens.textTertiary,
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
        final String partnerLogo = extractSponsorLogo(prod);
        context.push(
          '/product-detail',
          extra: {
            'id': prod['id'],
            'name': name,
            'description': prod['description'],
            'price': formattedDisc,
            'original_price': hasDiscount ? _formatRupiah(origPrice) : null,
            'discount_label': discountLabel,
            'rating': rating,
            'sold': sold,
            'partner': sponsor,
            'partner_logo': partnerLogo,
            'sponsor_logo': partnerLogo,
            if (prod['sponsor'] is Map) 'sponsor': prod['sponsor'],
            'tier': tier,
            'image': imgPath.isNotEmpty ? imgPath : 'assets/images/product_1.png',
            'shopee_url': prod['shopee_url']?.toString(),
            'tokopedia_url': prod['tokopedia_url']?.toString(),
            'link':
                (prod['shopee_url'] ??
                        prod['tokopedia_url'] ??
                        'https://shopee.co.id')
                    .toString(),
          },
        );
      },
    );
  }
}
