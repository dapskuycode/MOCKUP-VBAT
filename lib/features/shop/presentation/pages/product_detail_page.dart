import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/analytics_tracker.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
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
  final Map<String, dynamic>? productData;
  const ProductDetailPage({super.key, this.productData});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  int _currentImageIndex = 0;
  bool _isWishlisted = false;
  bool _isFollowingStore = false;

  final ScrollController _scrollController = ScrollController();
  final List<Map<String, dynamic>> _recommendations = [];
  bool _isLoadingMore = false;

  final List<Map<String, dynamic>> _recommendationTemplates = [
    {
      "type": "product",
      "name": "Baterai Infinix Hot 10 Play BL-58BX Original",
      "price": "Rp145.000",
      "original_price": "Rp180.000",
      "discount_label": "-19%",
      "rating": "4.9",
      "sold": "1,5 rb",
      "partner": "BraderParts",
      "tier": "DIAMOND",
      "image": "assets/images/product_battery.png",
      "link":
          "https://shopee.co.id/Braderparts-Baterai-Battery-Batre-BL-58BX-for-Infinix-Hot-9-Play-Hot-10-Play-Hot-10S-Hot-11-Play-Hot-12-Play-i.57356590.22913463095",
    },
    {
      "type": "product",
      "name": "LCD iPhone 11 Pro Max OLED Original Quality",
      "price": "Rp1.250.000",
      "rating": "4.8",
      "sold": "850",
      "partner": "BraderParts",
      "tier": "DIAMOND",
      "image": "assets/images/product_lcd.png",
      "link":
          "https://shopee.co.id/brader_parts?categoryId=100013&entryPoint=ShopByPDP&itemId=22913463095",
    },
    {
      "type": "product",
      "name": "Obeng Set Magnetik 24 in 1 Presisi S2 Steel",
      "price": "Rp45.000",
      "rating": "4.8",
      "sold": "3,2 rb",
      "partner": "TITAN Tools",
      "tier": "PLATINUM",
      "image": "assets/images/product_1.png",
      "link": "https://shopee.co.id/brader_parts",
    },
    {
      "type": "product",
      "name": "Flux Amtech NC-559-ASM Original 10cc",
      "price": "Rp85.000",
      "original_price": "Rp105.000",
      "discount_label": "-18%",
      "rating": "4.9",
      "sold": "4,5 rb",
      "partner": "TITAN Tools",
      "tier": "PLATINUM",
      "image": "assets/images/product_1.png",
      "link": "https://shopee.co.id/brader_parts",
    },
    {
      "type": "product",
      "name": "Blower Quick 857D Hot Air Gun Digital",
      "price": "Rp850.000",
      "rating": "4.9",
      "sold": "190",
      "partner": "Pragmafix",
      "tier": "GOLD",
      "image": "assets/images/product_1.png",
      "link": "https://shopee.co.id/brader_parts",
    },
  ];

  String get _productName =>
      (widget.productData?["name"] ??
              "LCD iPhone 11 Pro Max OLED Kualitas Original")
          .toString();

  String get _productPrice =>
      (widget.productData?["price"] ?? "Rp1.250.000")
          .toString()
          .replaceAll('Rp ', 'Rp');

  String? get _originalPrice {
    final raw = widget.productData?["original_price"]?.toString().trim();
    if (raw == null || raw.isEmpty || raw == _productPrice) return null;
    return raw.replaceAll('Rp ', 'Rp');
  }

  String? get _promoBadgeLabel {
    final custom = widget.productData?["badge_label"]?.toString().trim();
    if (custom != null && custom.isNotEmpty) return custom;
    final discLabel = widget.productData?["discount_label"]?.toString().trim();
    if (discLabel != null && discLabel.isNotEmpty && discLabel != '0%') {
      return discLabel;
    }
    final disc = widget.productData?["discount"]?.toString().trim();
    if (disc != null && disc.isNotEmpty && disc != '0%' && disc != '0') {
      return disc.startsWith('-') ? disc : '-$disc';
    }
    if (_originalPrice != null) return 'BEST DEAL';
    return null;
  }

  String get _productImage {
    final img =
        widget.productData?["image"] ?? widget.productData?["image_path"];
    if (img != null && img.toString().trim().isNotEmpty) {
      return img.toString().trim();
    }
    return "assets/images/product_lcd.png";
  }

  List<String> get _galleryImages {
    final rawList = widget.productData?["images"];
    if (rawList is List && rawList.isNotEmpty) {
      final parsed = rawList
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parsed.isNotEmpty) return parsed;
    }
    return [_productImage];
  }

  String get _productLink {
    final raw =
        widget.productData?["link"] ??
        widget.productData?["shopee_url"] ??
        widget.productData?["tokopedia_url"];
    if (raw != null && raw.toString().trim().isNotEmpty) {
      return raw.toString().trim();
    }
    return "https://shopee.co.id/brader_parts";
  }

  bool get _isTokopedia => _productLink.toLowerCase().contains("tokopedia");
  String get _marketplaceName => _isTokopedia ? "Tokopedia" : "Shopee";

  String get _partnerName =>
      (widget.productData?["partner"] ?? "BraderParts Indonesia").toString();

  String get _partnerTier =>
      (widget.productData?["tier"] ?? "DIAMOND").toString().toUpperCase();

  String get _partnerLogo => extractSponsorLogo(widget.productData);

  String get _productRating =>
      (widget.productData?["rating"] ?? '').toString().trim();

  String get _productSold =>
      (widget.productData?["sold"] ?? '').toString().trim();

  String? get _partnerProductCount {
    final raw = widget.productData?["partner_product_count"]?.toString().trim();
    if (raw != null && raw.isNotEmpty) return raw;
    return null;
  }

  String get _productDescription {
    if (widget.productData?["description"] != null &&
        widget.productData!["description"].toString().trim().isNotEmpty) {
      return widget.productData!["description"].toString();
    }
    final nameLower = _productName.toLowerCase();
    if (nameLower.contains("baterai") ||
        nameLower.contains("battery") ||
        nameLower.contains("batre")) {
      return "Kapasitas standar pabrik, double IC protection original. Cocok untuk penggunaan harian dan garansi distributor resmi.";
    } else if (nameLower.contains("obeng") ||
        nameLower.contains("flux") ||
        nameLower.contains("blower") ||
        nameLower.contains("solder") ||
        nameLower.contains("pinset")) {
      return "Alat servis presisi industrial grade dengan material tahan panas dan proteksi anti-statis ESD.";
    }
    return "Layar OLED kualitas original dengan sentuhan presisi dan dukungan kalibrasi warna True Tone.";
  }

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _isWishlisted = WishlistHelper.items.any((x) => x["name"] == _productName);

    _generateRecommendations(count: 6);

    final productId = widget.productData?['id'] is int
        ? widget.productData!['id'] as int
        : null;
    AnalyticsTracker.trackProductClick(
      productId: productId,
      productName: _productName,
    );

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 500) {
        _loadMoreRecommendations();
      }
    });
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _generateRecommendations({required int count}) {
    final Random random = Random();
    for (int i = 0; i < count; i++) {
      final template =
          _recommendationTemplates[random.nextInt(
            _recommendationTemplates.length,
          )];
      _recommendations.add(Map<String, dynamic>.from(template));
    }
  }

  void _loadMoreRecommendations() {
    if (_isLoadingMore) return;
    setState(() => _isLoadingMore = true);

    Future.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      setState(() {
        _generateRecommendations(count: 6);
        _isLoadingMore = false;
      });
    });
  }

  void _toggleWishlist() {
    final isAdded = WishlistHelper.toggleWishlist(context, {
      "name": _productName,
      "price": _productPrice,
      "image": _productImage,
      "link": _productLink,
    });
    setState(() => _isWishlisted = isAdded);
  }

  Future<void> _handleDirectMarketplacePurchase(BuildContext context) async {
    final url = _productLink;
    final platform = _marketplaceName;

    final productId = widget.productData?['id'] is int
        ? widget.productData!['id'] as int
        : 1;
    AnalyticsTracker.trackMarketplaceOutbound(
      productId: productId,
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
    final raw = image.trim();
    final n = _productName.toLowerCase();
    String fallbackAsset = "assets/images/product_1.png";
    if (n.contains("lcd") ||
        n.contains("layar") ||
        n.contains("screen") ||
        n.contains("oled")) {
      fallbackAsset = "assets/images/product_lcd.png";
    } else if (n.contains("baterai") ||
        n.contains("battery") ||
        n.contains("batre") ||
        n.contains("bl-58bx")) {
      fallbackAsset = "assets/images/product_battery.png";
    }

    if (raw.startsWith("http://") || raw.startsWith("https://")) {
      return Image.network(
        raw,
        fit: fit,
        errorBuilder: (_, _, _) => Image.asset(
          fallbackAsset,
          fit: fit,
          errorBuilder: (_, _, _) => Center(
            child: Icon(
              Icons.inventory_2_outlined,
              size: iconSize,
              color: _tokens.textTertiary,
            ),
          ),
        ),
      );
    }

    String assetPath = raw;
    if (assetPath.isEmpty ||
        assetPath.contains("brand_apple") ||
        assetPath.contains("brand_infinix")) {
      assetPath = fallbackAsset;
    }

    return Image.asset(
      assetPath,
      fit: fit,
      errorBuilder: (_, _, _) => Image.asset(
        fallbackAsset,
        fit: fit,
        errorBuilder: (_, _, _) => Center(
          child: Icon(
            Icons.inventory_2_outlined,
            size: iconSize,
            color: _tokens.textTertiary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;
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
          const SizedBox(height: SirkuitSpacing.s8),
          Row(
            children: [
              const SirkuitIcon(SirkuitIconName.box, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Stok terbatas · dijual di $_marketplaceName',
                  style: SirkuitTypography.bodySm(
                    tokens.textWarning,
                  ),
                ),
              ),
            ],
          ),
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
                  onPressed: () {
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
                  childAspectRatio: largeText ? 0.46 : 0.55,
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
                    childAspectRatio: largeText ? 0.46 : 0.55,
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
          Expanded(
            child: SirkuitButton(
              label: 'Beli di $_marketplaceName',
              onPressed: () => _handleDirectMarketplacePurchase(context),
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
    final String img = (item['image'] ?? 'assets/images/product_1.png')
        .toString();
    final String rating = (item['rating'] ?? '').toString().trim();
    final String sold = (item['sold'] ?? '').toString().trim();
    final String? ratingInfo = rating.isNotEmpty
        ? (sold.isNotEmpty ? '$rating · $sold terjual' : rating)
        : null;
    final String partner = (item['partner'] ?? 'Mitra VBAT').toString();
    final String tier = (item['tier'] ?? 'PARTNER').toString().toUpperCase();

    return SirkuitProductCard(
      title: (item['name'] ?? '').toString(),
      price: (item['price'] ?? '').toString().replaceAll('Rp ', 'Rp'),
      originalPrice: item['original_price']?.toString(),
      discountLabel: item['discount_label']?.toString(),
      ratingInfo: ratingInfo,
      storeName: partner,
      storeTier: tier,
      storeTierIcon: SponsorTierStore.iconFor(tier),
      image: Container(
        color: _tokens.bgMuted,
        child: _buildProductImage(img, fit: BoxFit.cover, iconSize: 32),
      ),
      onTap: () => context.push('/product-detail', extra: item),
    );
  }
}
