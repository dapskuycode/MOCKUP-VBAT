import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/analytics_tracker.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/product_fields.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/core/widgets/skeleton_loading.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_widget.dart';

class ProductDetailPage extends StatefulWidget {
  /// Enough on its own; [productData] only fills the wait.
  final int? productId;
  final Map<String, dynamic>? productData;
  final ApiClient? apiClient;
  const ProductDetailPage({
    super.key,
    this.productId,
    this.productData,
    this.apiClient,
  });

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  int _currentImageIndex = 0;
  bool get _isWishlisted => WishlistHelper.isWishlisted(_productName);
  bool _isFollowingStore = false;

  final ScrollController _scrollController = ScrollController();
  bool _loading = false;
  bool _failed = false;
  bool _notFound = false;
  late Map<String, dynamic> _product;
  late final int? _productId;
  late final ApiClient _api = widget.apiClient ?? ApiClient(dio: Dio());
  final List<Map<String, dynamic>> _recommendations = [];
  final bool _isLoadingMore = false;

  String _formatRupiah(dynamic raw) {
    if (raw == null) return 'Rp0';
    if (raw is String && raw.trim().startsWith('Rp')) {
      return raw.trim().replaceAll('Rp ', 'Rp');
    }
    final numVal = raw is num
        ? raw
        : (double.tryParse(raw.toString().replaceAll(RegExp(r'[^0-9.]'), '')) ?? 0);
    final str = numVal.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return 'Rp${buffer.toString()}';
  }

  String get _productName => (_product["name"] ?? '').toString();

  String get _productPrice {
    final raw = _product["price"];
    if (raw == null || raw.toString().trim().isEmpty) return 'Rp0';
    return _formatRupiah(raw);
  }

  String? get _originalPrice {
    final raw = _product["original_price"]?.toString().trim();
    if (raw == null || raw.isEmpty || raw == _productPrice) return null;
    return _formatRupiah(raw);
  }

  String? get _promoBadgeLabel {
    final custom = _product["badge_label"]?.toString().trim();
    if (custom != null && custom.isNotEmpty) return custom;
    final discLabel = _product["discount_label"]?.toString().trim();
    if (discLabel != null && discLabel.isNotEmpty && discLabel != '0%') {
      return discLabel;
    }
    final disc = _product["discount"]?.toString().trim();
    if (disc != null && disc.isNotEmpty && disc != '0%' && disc != '0') {
      return disc.startsWith('-') ? disc : '-$disc';
    }
    if (_originalPrice != null) return 'BEST DEAL';
    return null;
  }

  String get _productImage {
    final img = _product["image"] ?? _product["image_path"];
    return resolveMediaUrl(img);
  }

  List<String> get _galleryImages {
    final rawList = _product["images"];
    if (rawList is List && rawList.isNotEmpty) {
      final parsed = rawList
          .map((e) => resolveMediaUrl(e))
          .where((e) => e.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }
    return [_productImage];
  }

  String get _shopeeUrl {
    final raw = (_product["shopee_url"] ?? '').toString().trim();
    if (raw.isNotEmpty) return raw;
    final link = (_product["link"] ?? '').toString().trim();
    if (link.toLowerCase().contains('shopee')) return link;
    return '';
  }

  String get _tokopediaUrl {
    final raw = (_product["tokopedia_url"] ?? '').toString().trim();
    if (raw.isNotEmpty) return raw;
    final link = (_product["link"] ?? '').toString().trim();
    if (link.toLowerCase().contains('tokopedia')) return link;
    return '';
  }

  String get _productLink {
    if (_shopeeUrl.isNotEmpty) return _shopeeUrl;
    if (_tokopediaUrl.isNotEmpty) return _tokopediaUrl;
    final raw = (_product["link"] ?? '').toString().trim();
    return raw;
  }

  bool get _hasShopee => _shopeeUrl.isNotEmpty;
  bool get _hasTokopedia => _tokopediaUrl.isNotEmpty;
  bool get _isTokopedia => !_hasShopee && _hasTokopedia;
  String get _marketplaceName => _hasShopee && _hasTokopedia
      ? "Shopee & Tokopedia"
      : (_isTokopedia ? "Tokopedia" : "Shopee");

  String get _partnerName {
    final nested = _product["sponsor"];
    if (nested is Map && (nested["name"]?.toString().trim().isNotEmpty ?? false)) {
      return nested["name"].toString().trim();
    }
    final direct = (_product["partner"] ?? _product["sponsor_name"] ?? '').toString().trim();
    return direct.isNotEmpty ? direct : 'Mitra VBAT';
  }

  String get _partnerTier {
    final nested = _product["sponsor"];
    if (nested is Map && (nested["tier"]?.toString().trim().isNotEmpty ?? false)) {
      return nested["tier"].toString().trim().toUpperCase();
    }
    return (_product["tier"] ?? "PARTNER").toString().toUpperCase();
  }

  String get _partnerLogo => extractSponsorLogo(_product);

  String get _productRating => productRating(_product) ?? '';

  String get _productSold => productSold(_product) ?? '';

  String? get _partnerProductCount {
    final raw = _product["partner_product_count"]?.toString().trim();
    if (raw != null && raw.isNotEmpty) return raw;
    return null;
  }

  String get _productDescription {
    if (_product["description"] != null &&
        _product["description"].toString().trim().isNotEmpty) {
      return _product["description"].toString();
    }
    return "Produk resmi dari $_partnerName. Kunjungi toko mitra untuk detail spesifikasi dan ketersediaan stok terbaru.";
  }

  @override
  void initState() {
    super.initState();
    _product = Map<String, dynamic>.from(widget.productData ?? const {});
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    AppConfigStore.revision.addListener(_onThemeChanged);
    final id =
        widget.productId ?? int.tryParse((_product['id'] ?? '').toString());
    _productId = id != null && id > 0 ? id : null;
    AnalyticsTracker.trackProductClick(
      productId: _productId,
      productName: _productName,
    );
    _load();
  }

  Future<void> _load() async {
    final productId = _productId;
    final dio = _api;
    setState(() {
      _loading = productId != null;
      _failed = _notFound = false;
    });

    // 1. Hydrate detail produk & logo sponsor asli dari server jika punya ID
    if (productId != null) {
      try {
        final res = await dio.get('/products/$productId');
        final data = res.data is Map ? res.data['data'] : null;
        if (data is Map && mounted) {
          final map = Map<String, dynamic>.from(data);
          final List<Map<String, dynamic>> related = [];
          if (map['related_products'] is List) {
            for (final r in (map['related_products'] as List).whereType<Map>()) {
              related.add(_normalizeApiProduct(Map<String, dynamic>.from(r)));
            }
          }
          setState(() {
            // The server's price replaces the one the list was opened with.
            for (final key in ['original_price', 'discount_label', 'discount']) {
              _product.remove(key);
            }
            _product = {..._product, ..._normalizeApiProduct(map)};
            if (related.isNotEmpty) {
              _recommendations
                ..clear()
                ..addAll(related);
            }
          });
        }
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _notFound = e is DioException && e.response?.statusCode == 404;
          _failed = !_notFound;
        });
      }
      if (mounted) setState(() => _loading = false);
    }
    if (_productName.isEmpty || _notFound) return;

    // 2. Muat rekomendasi produk asli dari API `/shop/products` bila belum terisi
    if (_recommendations.isEmpty) {
      try {
        final res = await dio.get('/shop/products');
        final list = res.data is Map ? res.data['data'] : null;
        if (list is List && mounted) {
          final parsed = list
              .whereType<Map>()
              .map((e) => _normalizeApiProduct(Map<String, dynamic>.from(e)))
              .where((e) =>
                  (productId == null || e['id'] != productId) &&
                  e['name'] != _productName)
              .take(8)
              .toList();
          if (parsed.isNotEmpty) {
            setState(() {
              _recommendations
                ..clear()
                ..addAll(parsed);
            });
          }
        }
      } catch (_) {}
    }

    // 3. Bila logo sponsor masih kosong, cocokan nama toko ke `/sponsors/partners`
    if (_partnerLogo.isEmpty && _partnerName.isNotEmpty) {
      try {
        final res = await dio.get('/sponsors/partners');
        final list = res.data is Map ? res.data['data'] : null;
        if (list is List && mounted) {
          final targetLower = _partnerName.toLowerCase();
          for (final s in list.whereType<Map>()) {
            final sName = (s['name'] ?? '').toString().trim().toLowerCase();
            if (sName == targetLower ||
                sName.contains(targetLower) ||
                targetLower.contains(sName)) {
              final sLogo = extractSponsorLogo(Map<String, dynamic>.from(s));
              if (sLogo.isNotEmpty) {
                setState(() {
                  _product = {
                    ..._product,
                    'partner': (s['name'] ?? _partnerName).toString(),
                    'partner_logo': sLogo,
                    'sponsor_logo': sLogo,
                    if ((s['tier'] ?? '').toString().isNotEmpty)
                      'tier': s['tier'].toString(),
                  };
                });
              }
              break;
            }
          }
        }
      } catch (_) {}
    }
  }

  Map<String, dynamic> _normalizeApiProduct(Map<String, dynamic> raw) {
    final sponsor = raw['sponsor'] is Map
        ? Map<String, dynamic>.from(raw['sponsor'] as Map)
        : null;
    final logo = extractSponsorLogo(raw);
    final basePrice = parsePrice(raw['price']);
    final discPrice = parsePrice(
      raw['event_price'] ?? raw['discount_price'] ?? raw['price'],
    );
    final discounted = discPrice < basePrice;
    final discPct = discounted
        ? ((basePrice - discPrice) / basePrice * 100).round()
        : 0;
    return {
      ...raw,
      'type': 'product',
      'name': (raw['name'] ?? '').toString(),
      'price': _formatRupiah(discPrice),
      if (discounted) 'original_price': _formatRupiah(basePrice),
      if (discPct > 0) 'discount_label': '-$discPct%',
      'image': resolveMediaUrl(raw['image'] ?? raw['image_path']),
      'partner': (sponsor?['name'] ?? raw['partner'] ?? raw['sponsor_name'] ?? 'Mitra VBAT').toString(),
      'tier': (sponsor?['tier'] ?? raw['tier'] ?? 'PARTNER').toString().toUpperCase(),
      'partner_logo': logo,
      'sponsor_logo': logo,
      'rating': (raw['rating'] ?? '').toString(),
      'sold': (raw['sold'] ?? '').toString(),
      'link': productLink(raw),
    };
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    AppConfigStore.revision.removeListener(_onThemeChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _toggleWishlist() {
    WishlistHelper.toggleWishlist(context, {
      "id": _productId,
      "partner": _partnerName,
      "tier": _partnerTier,
      "partner_logo": _partnerLogo,
      "name": _productName,
      "price": _productPrice,
      "image": _productImage,
      "link": _productLink,
    });
    setState(() {});
  }

  Future<void> _handleDirectMarketplacePurchase(BuildContext context) async {
    await _openMarketplaceUrl(context, _marketplaceName, _productLink);
  }

  Future<void> _openMarketplaceUrl(
    BuildContext context,
    String platform,
    String url,
  ) async {
    if (url.trim().isEmpty) return;

    AnalyticsTracker.trackProductClick(
      productId: _productId,
      productName: _productName,
      url: url,
      platform: platform,
    );

    if (url.isEmpty || !url.startsWith("http")) {
      SirkuitStatePresets.showErrorSnackBar(
        context,
        'Link marketplace belum dikonfigurasi untuk produk ini.',
      );
      return;
    }

    if (!await SafeLink.open(context, url) && context.mounted) {
      SirkuitStatePresets.showErrorSnackBar(
        context,
        'Tidak dapat membuka tautan marketplace',
        actionLabel: 'Ulangi',
        onAction: () => _handleDirectMarketplacePurchase(context),
      );
    }
  }

  Widget _buildProductImage(
    String image, {
    BoxFit fit = BoxFit.cover,
    double iconSize = 64,
  }) {
    final raw = resolveMediaUrl(image);
    final Widget fallback = Center(
      child: Icon(
        Icons.inventory_2_outlined,
        size: iconSize,
        color: _tokens.textTertiary,
      ),
    );

    if (raw.startsWith("http://") || raw.startsWith("https://")) {
      return Image.network(
        raw,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    if (raw.startsWith("assets/")) {
      return Image.asset(
        raw,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return fallback;
  }

  Widget _buildWithoutProduct(SirkuitColors tokens) => Scaffold(
    backgroundColor: tokens.bgCanvas,
    appBar: AppBar(
      backgroundColor: tokens.bgSurface,
      foregroundColor: tokens.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 56,
      title: Text(
        'Detail Produk',
        style: SirkuitTypography.titleSm(tokens.textPrimary),
      ),
    ),
    body: _loading
        ? const Center(child: CircularProgressIndicator())
        : _failed
        ? SirkuitStatePresets.serverError(onRetry: _load)
        : const SirkuitStateView(
            icon: SirkuitIconName.box,
            title: 'Produk tidak ditemukan',
            description: 'Produk ini sudah tidak dijual atau tautannya keliru.',
          ),
  );

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    if (_productName.isEmpty || _notFound) return _buildWithoutProduct(tokens);
    final bool isDark = _isDark;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isSplit = screenWidth >= SirkuitBreakpoints.mediumMax;
    final double gridHPad =
        isSplit ? max(24.0, (screenWidth - 1120) / 2) : 16.0;
    final List<String> gallery = _galleryImages;

    final Widget galleryWidget = Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(
            isSplit ? SirkuitSpacing.r16 : 0,
          ),
          child: AspectRatio(
            aspectRatio: 1,
            child: Container(
              color: tokens.bgCanvas,
              child: PageView.builder(
                itemCount: gallery.length,
                onPageChanged: (index) =>
                    setState(() => _currentImageIndex = index),
                itemBuilder: (context, index) {
                  final String mediaUrl = gallery[index];
                  final String lowerUrl = mediaUrl.toLowerCase();
                  final bool isVideo =
                      index == 0 &&
                      (lowerUrl.endsWith('.mp4') ||
                          lowerUrl.endsWith('.webm') ||
                          lowerUrl.endsWith('.mov'));
                  if (isVideo) {
                    return VideoPreviewWidget(
                      videoUrl: mediaUrl,
                      fallbackImage: _productImage,
                      showPromoBadge: false,
                      showMuteButton: true,
                      showProgressBar: true,
                    );
                  }
                  return _buildProductImage(
                    mediaUrl,
                    fit: BoxFit.cover,
                  );
                },
              ),
            ),
          ),
        ),
        if (gallery.length > 1)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(gallery.length, (index) {
                final bool active = _currentImageIndex == index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: active ? 16 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: active ? tokens.actionPrimary : tokens.borderStrong,
                    borderRadius: BorderRadius.circular(3),
                  ),
                );
              }),
            ),
          ),
      ],
    );

    final Widget mainInfoBox = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: isSplit ? BorderRadius.circular(SirkuitSpacing.r16) : null,
        border: isSplit
            ? (isDark ? Border.all(color: tokens.borderDefault) : null)
            : (isDark
                ? Border(top: BorderSide(color: tokens.borderDefault))
                : null),
      ),
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: SirkuitSpacing.s8,
            runSpacing: SirkuitSpacing.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                _productPrice,
                style: SirkuitTypography.priceLg(tokens.textPrice),
              ),
              if (_originalPrice != null)
                Text(
                  _originalPrice!,
                  style: SirkuitTypography.bodyMd(
                    tokens.textTertiary,
                  ).copyWith(
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              if (_promoBadgeLabel != null)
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
                    _promoBadgeLabel!,
                    style: SirkuitTypography.labelSm(
                      tokens.badgeOnPromo,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          Text(
            _productName,
            style: SirkuitTypography.titleMd(tokens.textPrimary),
          ),
          if (_productLink.isNotEmpty) ...[
            const SizedBox(height: SirkuitSpacing.s8),
            Row(
              children: [
                const SirkuitIcon(SirkuitIconName.box, size: 16),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Dijual di $_marketplaceName',
                    style: SirkuitTypography.bodySm(tokens.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );

    final Widget descriptionBox = Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: isSplit ? BorderRadius.circular(SirkuitSpacing.r16) : null,
        border: isSplit
            ? (isDark ? Border.all(color: tokens.borderDefault) : null)
            : (isDark
                ? Border(bottom: BorderSide(color: tokens.borderDefault))
                : null),
      ),
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Deskripsi produk',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          const SizedBox(height: 6),
          Text(
            _productDescription,
            style: SirkuitTypography.bodyMd(tokens.textSecondary),
          ),
        ],
      ),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        bottomNavigationBar: _buildStickyBar(context, tokens),
        body: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // --- 1. Top App Bar (Figma 10:655) ---
            SliverAppBar(
              backgroundColor: tokens.bgSurface,
              foregroundColor: tokens.textPrimary,
              surfaceTintColor: Colors.transparent,
              systemOverlayStyle: isDark
                  ? SystemUiOverlayStyle.light
                  : SystemUiOverlayStyle.dark,
              pinned: true,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 56,
              shape: isDark
                  ? Border(bottom: BorderSide(color: tokens.borderDefault))
                  : null,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
              title: Text(
                "Detail Produk",
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.share_rounded, color: tokens.textPrimary),
                  onPressed: _productLink.isEmpty ? null : () {
                    Clipboard.setData(ClipboardData(text: _productLink));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Tautan produk disalin'),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                ),
                IconButton(
                  icon: Icon(
                    _isWishlisted
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: _isWishlisted
                        ? tokens.statusDanger
                        : tokens.textPrimary,
                  ),
                  onPressed: _toggleWishlist,
                ),
              ],
            ),

            if (isSplit)
              SliverToBoxAdapter(
                child: SirkuitAdaptiveBody(
                  maxWidth: 1120,
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
                  child: SirkuitSplitLayout(
                    primaryFlex: 5,
                    secondaryFlex: 5,
                    spacing: SirkuitSpacing.s24,
                    primary: galleryWidget,
                    secondary: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        mainInfoBox,
                        const SizedBox(height: SirkuitSpacing.s12),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                            border: isDark
                                ? Border.all(color: tokens.borderDefault)
                                : null,
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: _buildStoreRow(
                            context,
                            tokens,
                            showDividers: false,
                          ),
                        ),
                        const SizedBox(height: SirkuitSpacing.s12),
                        descriptionBox,
                      ],
                    ),
                  ),
                ),
              )
            else ...[
              // --- 2. Galeri 1:1 + Dots (Figma 10:669) ---
              SliverToBoxAdapter(
                child: SirkuitAdaptiveBody(
                  maxWidth: 640,
                  child: galleryWidget,
                ),
              ),

              // --- 3. Info Produk Utama (Figma 10:677) ---
              SliverToBoxAdapter(
                child: SirkuitAdaptiveBody(child: mainInfoBox),
              ),

              // --- 4. StoreRow Toko Mitra (Figma 29:1987 & 28:167) ---
              SliverToBoxAdapter(
                child: SirkuitAdaptiveBody(
                  child: _buildStoreRow(context, tokens),
                ),
              ),

              // --- 5. Deskripsi Produk (Figma 10:698) ---
              SliverToBoxAdapter(
                child: SirkuitAdaptiveBody(child: descriptionBox),
              ),
            ],

            // --- 6. Produk lain (Figma 10:701) ---
            SliverToBoxAdapter(
              child: SirkuitAdaptiveBody(
                maxWidth: isSplit ? 1120 : 840,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    isSplit ? 24 : 16,
                    16,
                    isSplit ? 24 : 16,
                    12,
                  ),
                  child: Text(
                    'Produk lain',
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                ),
              ),
            ),

            SliverPadding(
              padding: EdgeInsets.symmetric(horizontal: gridHPad),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: SirkuitBreakpoints.productColumns(
                    screenWidth,
                  ),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: SirkuitProductCard.gridAspectRatio(context),
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) =>
                      _buildRecommendationCard(context, _recommendations[index]),
                  childCount: _recommendations.length,
                ),
              ),
            ),

            if (_isLoadingMore)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(gridHPad, 12, gridHPad, 0),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: SirkuitBreakpoints.productColumns(
                      screenWidth,
                    ),
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: SirkuitProductCard.gridAspectRatio(context),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (_, _) => const ProductCardSkeleton(),
                    childCount: 2,
                  ),
                ),
              ),

            const SliverToBoxAdapter(
              child: SirkuitFeedFooter(
                state: SirkuitFeedFooterState.loading,
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }

  Widget _buildStoreRow(
    BuildContext context,
    SirkuitColors tokens, {
    bool showDividers = true,
  }) {
    return Container(
      width: double.infinity,
      color: tokens.bgSurface,
      padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: showDividers
            ? BoxDecoration(
                border: Border(
                  top: BorderSide(color: tokens.borderDefault),
                  bottom: BorderSide(color: tokens.borderDefault),
                ),
              )
            : null,
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF7DD4FC), Color(0xFF2966B8)],
                ),
              ),
              child: CircleAvatar(
                radius: 22,
                backgroundColor: Colors.white,
                child: ClipOval(
                  child: _partnerLogo.isNotEmpty
                      ? (_partnerLogo.startsWith('http')
                          ? Image.network(
                              _partnerLogo,
                              width: 44,
                              height: 44,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Center(
                                child: SirkuitIcon(
                                  SirkuitIconName.shop,
                                  size: 22,
                                ),
                              ),
                            )
                          : Image.asset(
                              _partnerLogo,
                              width: 44,
                              height: 44,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Center(
                                child: SirkuitIcon(
                                  SirkuitIconName.shop,
                                  size: 22,
                                ),
                              ),
                            ))
                      : const Center(
                          child: SirkuitIcon(SirkuitIconName.shop, size: 22),
                        ),
                ),
              ),
            ),
            const SizedBox(width: SirkuitSpacing.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SponsorTierBadge(
                        rawTier: _partnerTier,
                        size: TierBadgeSize.s,
                        iconOnly: true,
                        iconSource: SponsorTierStore.iconFor(_partnerTier),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _partnerName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.titleSm(tokens.textPrimary)
                              .copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ],
                  ),
                  if (_productRating.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const SirkuitIcon(SirkuitIconName.star, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          _productRating,
                          style: SirkuitTypography.labelSm(tokens.textPrimary),
                        ),
                        if (_productSold.isNotEmpty) ...[
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '($_productSold)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SirkuitTypography.bodySm(
                                tokens.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const SirkuitIcon(SirkuitIconName.box, size: 14),
                      const SizedBox(width: 4),
                      if (_partnerProductCount != null) ...[
                        Text(
                          _partnerProductCount!,
                          style: SirkuitTypography.labelMd(
                            tokens.textPrimary,
                          ).copyWith(fontSize: 13),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          _partnerProductCount != null
                              ? 'total produk'
                              : 'Mitra resmi VBAT',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.bodySm(
                            tokens.textSecondary,
                          ).copyWith(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (AppConfigStore.isEnabled('follow_enabled')) ...[
            const SizedBox(width: SirkuitSpacing.s12),
            OutlinedButton(
              onPressed: () {
                setState(() => _isFollowingStore = !_isFollowingStore);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      _isFollowingStore
                          ? 'Berhasil mengikuti $_partnerName'
                          : 'Berhenti mengikuti $_partnerName',
                    ),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                side: BorderSide(color: tokens.actionPrimary, width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                ),
              ),
              child: Text(
                _isFollowingStore ? 'Diikuti' : 'Ikuti',
                style: SirkuitTypography.labelLg(tokens.textBrand),
              ),
            ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStickyBar(BuildContext context, SirkuitColors tokens) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.paddingOf(context).bottom + 16,
      ),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(top: BorderSide(color: tokens.borderDefault)),
      ),
      child: SirkuitAdaptiveBody(
        maxWidth: 1120,
        padding: EdgeInsets.zero,
        child: Row(
          children: [
          Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            child: InkWell(
              onTap: _toggleWishlist,
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              child: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  border: Border.all(color: tokens.borderStrong),
                ),
                alignment: Alignment.center,
                child: Icon(
                  _isWishlisted
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  color: _isWishlisted
                      ? tokens.statusDanger
                      : tokens.textBrand,
                  size: 24,
                ),
              ),
            ),
          ),
          const SizedBox(width: SirkuitSpacing.s12),
          if (_hasShopee && _hasTokopedia) ...[
            Expanded(
              child: SirkuitButton(
                label: 'Shopee',
                onPressed: () => _openMarketplaceUrl(context, 'Shopee', _shopeeUrl),
              ),
            ),
            const SizedBox(width: SirkuitSpacing.s8),
            Expanded(
              child: SirkuitButton(
                label: 'Tokopedia',
                variant: SirkuitButtonVariant.secondary,
                onPressed: () =>
                    _openMarketplaceUrl(context, 'Tokopedia', _tokopediaUrl),
              ),
            ),
          ] else
            Expanded(
              child: SirkuitButton(
                label: _productLink.isNotEmpty
                    ? 'Beli di $_marketplaceName'
                    : 'Tautan belum tersedia',
                onPressed: _productLink.isNotEmpty
                    ? () => _handleDirectMarketplacePurchase(context)
                    : null,
              ),
            ),
        ],
      ),
      ),
    );
  }

  Widget _buildRecommendationCard(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final String img = resolveMediaUrl(item['image']);
    final String? ratingInfo = productRatingInfo(item);
    final String partner = (item['partner'] ?? 'Mitra VBAT').toString();
    final String tier = (item['tier'] ?? 'PARTNER').toString().toUpperCase();
    final String itemName = (item['name'] ?? '').toString();
    final bool isFav = WishlistHelper.items.any((x) => x['name'] == itemName);

    return SirkuitProductCard(
      title: itemName,
      price: (item['price'] ?? '').toString().replaceAll('Rp ', 'Rp'),
      originalPrice: item['original_price']?.toString(),
      discountLabel: item['discount_label']?.toString(),
      ratingInfo: ratingInfo,
      storeName: partner,
      storeTier: tier,
      storeTierIcon: SponsorTierStore.iconFor(tier),
      topRightOverlay: GestureDetector(
        onTap: () {
          WishlistHelper.toggleWishlist(context, {
            'id': item['id'],
            'name': itemName,
            'price': (item['price'] ?? '').toString(),
            'image': img,
            'partner': partner,
            'tier': tier,
            'link': (item['link'] ?? '').toString(),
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
      image: Container(
        color: _tokens.bgMuted,
        child: img.startsWith('http')
            ? Image.network(
                img,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    SirkuitProductCard.placeholder(context),
              )
            : SirkuitProductCard.placeholder(context),
      ),
      onTap: () => context.push('/product-detail', extra: item),
    );
  }
}
