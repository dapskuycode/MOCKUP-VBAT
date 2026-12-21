import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/product_fields.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';

class SponsorDetailPage extends StatefulWidget {
  /// Loads the store from the server. [sponsorData] only fills the wait.
  final int? sponsorId;
  final Map<String, dynamic>? sponsorData;
  final ApiClient? apiClient;

  const SponsorDetailPage({
    super.key,
    this.sponsorId,
    this.sponsorData,
    this.apiClient,
  });

  @override
  State<SponsorDetailPage> createState() => _SponsorDetailPageState();
}

class _SponsorDetailPageState extends State<SponsorDetailPage> {
  late Map<String, dynamic> _sponsor;
  late List<Map<String, dynamic>> _allProducts;
  List<Map<String, dynamic>> _filteredProducts = [];
  int? _productTotal;
  bool _loading = false;
  bool _failed = false;
  bool _notFound = false;
  String _selectedCategory = "Semua";
  bool _isFollowing = false;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    AppConfigStore.revision.addListener(_onThemeChanged);
    _sponsor = widget.sponsorData ?? _getEmptySponsor();
    _initProducts();
    if (widget.sponsorId != null) _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = _notFound = false;
    });
    try {
      // shortcut: the server sends 100 products at most, page through them once a store has more.
      final res = await (widget.apiClient ?? ApiClient(dio: Dio())).get(
        '/sponsors/${widget.sponsorId}/storefront',
        queryParameters: {'per_page': 100},
      );
      final body = res.data as Map;
      final sponsor = _fromStorefront(body['data'] as Map);
      if (!mounted) return;
      setState(() {
        _sponsor = sponsor;
        _productTotal = int.tryParse('${(body['meta'] as Map?)?['total_products']}');
        _initProducts();
      });
      _applyFilter(_searchController.text, _selectedCategory);
    } catch (e) {
      if (!mounted) return;
      final missing = e is DioException && e.response?.statusCode == 404;
      setState(() {
        _notFound = missing;
        _failed = !missing;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static Map<String, dynamic> _fromStorefront(Map data) {
    final sponsor = Map<String, dynamic>.from(data['sponsor'] as Map);
    String nameOf(String key) =>
        ((sponsor[key] is Map ? sponsor[key]['name'] : null) ?? '').toString();
    final header = resolveMediaUrl(sponsor['header_image_url']);
    return {
      ...sponsor,
      'tier_label': (data['badge'] as Map?)?['label'] ?? sponsor['tier'],
      'logo': resolveMediaUrl(sponsor['logo_url']),
      'header_image_url': header.isNotEmpty
          ? header
          : resolveMediaUrl(sponsor['co_branding_header_url']),
      'location': nameOf('city').isNotEmpty
          ? nameOf('city')
          : nameOf('province'),
      'products': [
        for (final row in (data['products'] as List).whereType<Map>())
          {
            ...Map<String, dynamic>.from(row),
            'image': resolveMediaUrl(row['image_path']),
            'link': productLink(row),
          },
      ],
    };
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    AppConfigStore.revision.removeListener(_onThemeChanged);
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  /// Data cadangan saat halaman dibuka tanpa membawa data sponsor.
  ///
  /// Tidak ada nama, deskripsi, maupun produk palsu di sini. Halaman menampilkan
  /// keadaan kosong dan menunggu data sebenarnya dari pemanggil (daftar mitra
  /// atau API). Dengan demikian, aplikasi tidak pernah menampilkan mitra atau
  /// produk yang tidak ada.
  Map<String, dynamic> _getEmptySponsor() {
    return {
      "name": "",
      "short_name": "",
      "tier": "",
      "tier_label": "",
      "logo": "",
      "description": "",
      "website_url": "",
      "products": const <Map<String, dynamic>>[],
    };
  }

  /// True bila data sponsor belum tersedia.
  bool get _hasSponsorData =>
      (_sponsor["name"] ?? "").toString().trim().isNotEmpty;

  void _initProducts() {
    final List prods = (_sponsor["products"] as List?) ?? [];
    _allProducts = prods.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    _filteredProducts = List.from(_allProducts);
  }

  void _applyFilter(String query, String category) {
    setState(() {
      _filteredProducts = _allProducts.where((p) {
        final matchesQuery = query.isEmpty ||
            (p["name"] ?? "")
                .toString()
                .toLowerCase()
                .contains(query.toLowerCase());
        final matchesCat =
            category == "Semua" || (p["category"] ?? "") == category;
        return matchesQuery && matchesCat;
      }).toList();
    });
  }

  Future<void> _launchUrl(String url) => SafeLink.open(context, url);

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

  String _marketplaceButtonLabel(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('shopee')) return 'Shopee';
    if (lower.contains('tokopedia')) return 'Tokopedia';
    return 'Kunjungi Toko';
  }

  Widget _buildProductThumbnail(
    String? image,
    String name,
    SirkuitColors tokens,
  ) {
    final raw = resolveMediaUrl(image);
    final Widget fallback = SirkuitProductCard.placeholder(context);

    if (raw.startsWith("http://") || raw.startsWith("https://")) {
      return Image.network(
        raw,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    if (raw.startsWith("assets/")) {
      return Image.asset(
        raw,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      );
    }

    return fallback;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final double screenWidth = MediaQuery.sizeOf(context).width;

    // CW-02: tier selalu dibersihkan lewat SponsorTierBadge supaya tidak ada
    // lagi tulisan "PLATINUM SPONSOR" di mana pun.
    final String tierLabel = SponsorTierBadge.cleanTierName(
      (_sponsor["tier_label"] ?? _sponsor["tier"] ?? "").toString(),
    );
    final String rawTier =
        (_sponsor["tier"] ?? _sponsor["tier_label"] ?? "PARTNER")
            .toString()
            .toUpperCase();
    final String sponsorName = (_sponsor["name"] ?? "Mitra Sponsor").toString();
    final String sponsorDesc = (_sponsor["description"] ?? "").toString();

    // WM-01: Website dan Marketplace dipisah. Yang kosong tidak ditampilkan.
    final String marketplaceUrl =
        (_sponsor["marketplace_url"] ?? "").toString().trim();
    final String websiteUrl =
        (_sponsor["website_url"] ?? "").toString().trim();
    final bool hasMarketplace = marketplaceUrl.isNotEmpty;
    final bool hasWebsite = websiteUrl.isNotEmpty;

    // WR-02: gambar header sponsor bila ada.
    final String headerImage =
        (_sponsor["header_image_url"] ?? _sponsor["header_url"] ?? "")
            .toString()
            .trim();
    final bool hasHeaderImage = headerImage.isNotEmpty;

    final String logo = (_sponsor["logo"] ?? "").toString().trim();
    final String rating = (_sponsor["rating"] ?? "").toString().trim();
    final String followers =
        (_sponsor["followers_count"] ?? _sponsor["followers"] ?? "")
            .toString()
            .trim();
    final String location =
        (_sponsor["location"] ?? _sponsor["city"] ?? "").toString().trim();

    // CW-09: bila data sponsor tidak tersedia, tampilkan keadaan kosong yang
    // jujur. Tidak ada mitra atau produk contoh yang ditampilkan.
    if (!_hasSponsorData || _notFound) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: tokens.bgCanvas,
          appBar: AppBar(
            backgroundColor: tokens.bgBrand,
            foregroundColor: tokens.textOnBrand,
            systemOverlayStyle: SystemUiOverlayStyle.light,
            elevation: 0,
            title: Text(
              'Toko Mitra',
              style: SirkuitTypography.titleSm(tokens.textOnBrand),
            ),
          ),
          body: _loading
              ? const Center(child: CircularProgressIndicator())
              : _failed
              ? SirkuitStatePresets.serverError(onRetry: _load)
              : const SirkuitStateView(
                  icon: SirkuitIconName.shop,
                  hue: SirkuitIconHue.blue,
                  title: 'Toko tidak ditemukan',
                  description: 'Silakan buka kembali dari daftar mitra.',
                ),
        ),
      );
    }

    final categories = <String>["Semua"];
    for (final p in _allProducts) {
      final cat = (p["category"] ?? "").toString().trim();
      if (cat.isNotEmpty && !categories.contains(cat)) {
        categories.add(cat);
      }
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        body: CustomScrollView(
          controller: _scrollController,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // --- 1. AppBar `Toko Mitra` seragam putih/surface (`K12`) ---
            SliverAppBar(
              pinned: true,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 56,
              backgroundColor: tokens.bgSurface,
              foregroundColor: tokens.textPrimary,
              systemOverlayStyle:
                  isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
              title: Text(
                'Toko Mitra',
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              actions: [
                IconButton(
                  icon: Icon(Icons.share_rounded, color: tokens.textPrimary),
                  onPressed: () {
                    final shareUrl = hasMarketplace
                        ? marketplaceUrl
                        : (hasWebsite ? websiteUrl : '');
                    if (shareUrl.isNotEmpty) {
                      Clipboard.setData(ClipboardData(text: shareUrl));
                    }
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Tautan toko $sponsorName berhasil disalin',
                        ),
                        duration: const Duration(seconds: 2),
                      ),
                    );
                  },
                ),
              ],
            ),

            // --- 2. ShopHeader (Figma 27:41) ---
            SliverToBoxAdapter(
              child: SirkuitAdaptiveBody(
                child: _buildShopHeader(
                  context,
                  tokens: tokens,
                  sponsorName: sponsorName,
                  tierLabel: tierLabel,
                  rawTier: rawTier,
                  logo: logo,
                  headerImage: headerImage,
                  hasHeaderImage: hasHeaderImage,
                  rating: rating,
                  followers: followers,
                  location: location,
                ),
              ),
            ),

            // --- 3. Body: Tentang mitra, Search, Chips (Figma 10:742) ---
            SliverToBoxAdapter(
              child: SirkuitAdaptiveBody(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Tentang mitra (`10:753`)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(SirkuitSpacing.s16),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r16,
                          ),
                          border: isDark
                              ? Border.all(color: tokens.borderDefault)
                              : null,
                          boxShadow: SirkuitShadows.card(isDark),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Tentang mitra',
                              style: SirkuitTypography.titleSm(
                                tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              // CW-03: tidak ada lagi deskripsi contoh yang
                              // dipatok di kode.
                              sponsorDesc.isNotEmpty
                                  ? sponsorDesc
                                  : 'Deskripsi mitra belum diisi.',
                              style: SirkuitTypography.bodyMd(
                                tokens.textSecondary,
                              ),
                            ),
                            if (hasMarketplace || hasWebsite) ...[
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  if (hasMarketplace)
                                    Expanded(
                                      child: SirkuitButton(
                                        label: _marketplaceButtonLabel(
                                          marketplaceUrl,
                                        ),
                                        onPressed: () =>
                                            _launchUrl(marketplaceUrl),
                                      ),
                                    ),
                                  if (hasMarketplace && hasWebsite)
                                    const SizedBox(width: 12),
                                  if (hasWebsite)
                                    Expanded(
                                      child: SirkuitButton(
                                        label: 'Website',
                                        variant: SirkuitButtonVariant.secondary,
                                        onPressed: () => _launchUrl(websiteUrl),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // SearchBar (`10:761`)
                      Container(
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
                          onChanged: (val) =>
                              _applyFilter(val, _selectedCategory),
                          decoration: InputDecoration(
                            hintText: 'Cari produk di toko ini...',
                            hintStyle: SirkuitTypography.bodyMd(
                              tokens.textTertiary,
                            ),
                            prefixIcon: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: tokens.textTertiary,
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
                                      _applyFilter('', _selectedCategory);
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

                      // Filter Chips (`10:764`)
                      if (categories.length > 1) ...[
                        const SizedBox(height: 14),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          child: Row(
                            children: List.generate(categories.length, (index) {
                              final cat = categories[index];
                              return Padding(
                                padding: EdgeInsets.only(
                                  right: index < categories.length - 1 ? 8 : 0,
                                ),
                                child: SirkuitChip(
                                  label: cat,
                                  selected: _selectedCategory == cat,
                                  onTap: () {
                                    setState(() => _selectedCategory = cat);
                                    _applyFilter(_searchController.text, cat);
                                  },
                                ),
                              );
                            }),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // --- 4. Grid Produk (`10:773` -> `SirkuitProductCard`) ---
            if (_allProducts.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                  child: SirkuitStateView(
                    icon: SirkuitIconName.shop,
                    hue: SirkuitIconHue.blue,
                    title: 'Toko ini belum punya produk',
                    description:
                        'Produk resmi dari mitra akan tampil di sini setelah ditambahkan.',
                  ),
                ),
              )
            else if (_filteredProducts.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                  child: SirkuitStateView(
                    icon: SirkuitIconName.search,
                    hue: SirkuitIconHue.blue,
                    title: 'Produk tidak ditemukan',
                    description: 'Coba gunakan kata kunci pencarian yang lain.',
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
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
                    (context, index) => _buildProductCard(
                      context,
                      _filteredProducts[index],
                      sponsorName: sponsorName,
                      rawTier: rawTier,
                      tokens: tokens,
                    ),
                    childCount: _filteredProducts.length,
                  ),
                ),
              ),

            // --- 5. Feed Footer (`52:5368`) ---
            SliverToBoxAdapter(
              child: SirkuitFeedFooter(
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
    );
  }

  Widget _buildShopHeader(
    BuildContext context, {
    required SirkuitColors tokens,
    required String sponsorName,
    required String tierLabel,
    required String rawTier,
    required String logo,
    required String headerImage,
    required bool hasHeaderImage,
    required String rating,
    required String followers,
    required String location,
  }) {
    final String locationLine = location.isNotEmpty
        ? '$location · Mitra resmi VBAT'
        : 'Mitra resmi VBAT';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: _isDark
            ? Border(bottom: BorderSide(color: tokens.borderDefault))
            : null,
      ),
      padding: const EdgeInsets.only(bottom: SirkuitSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Cover Banner (`27:42`) — WR-01 palet aplikasi, WR-02 override gambar
              Container(
                height: 112,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF0A1F40),
                      Color(0xFF1B4F9B),
                      Color(0xFF0EA5E9),
                    ],
                  ),
                  image: hasHeaderImage
                      ? DecorationImage(
                          image: NetworkImage(headerImage),
                          fit: BoxFit.cover,
                          onError: (_, _) {},
                        )
                      : null,
                ),
                clipBehavior: Clip.antiAlias,
                child: hasHeaderImage
                    ? null
                    : Stack(
                        children: [
                          Positioned(
                            right: -20,
                            top: -28,
                            child: Transform.rotate(
                              angle: -0.26,
                              child: Icon(
                                Icons.diamond_rounded,
                                size: 120,
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 12,
                            top: 40,
                            child: Transform.rotate(
                              angle: 0.18,
                              child: Icon(
                                Icons.diamond_rounded,
                                size: 70,
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                          ),
                          Positioned(
                            right: 140,
                            top: 46,
                            child: Transform.rotate(
                              angle: -0.35,
                              child: Icon(
                                Icons.diamond_rounded,
                                size: 40,
                                color: Colors.white.withValues(alpha: 0.12),
                              ),
                            ),
                          ),
                        ],
                      ),
              ),

              // Avatar ring + Follow button (`27:55`)
              Positioned(
                left: 16,
                right: 16,
                top: 72,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF7DD3FC),
                            Color(0xFF0EA5E9),
                            Color(0xFF2A66B8),
                          ],
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: ClipOval(
                          child: SizedBox(
                            width: 64,
                            height: 64,
                            child: logo.startsWith('http')
                                ? Image.network(
                                    logo,
                                    fit: BoxFit.contain,
                                    errorBuilder: (_, _, _) => const Center(
                                      child: SirkuitIcon(
                                        SirkuitIconName.shop,
                                        size: 30,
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
                                        size: 30,
                                      ),
                                    ),
                                  )
                                : const Center(
                                    child: SirkuitIcon(
                                      SirkuitIconName.shop,
                                      size: 30,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    if (AppConfigStore.isEnabled('follow_enabled')) Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() => _isFollowing = !_isFollowing);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                _isFollowing
                                    ? 'Berhasil mengikuti $sponsorName'
                                    : 'Berhenti mengikuti $sponsorName',
                              ),
                              duration: const Duration(seconds: 1),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: _isFollowing
                              ? tokens.bgBrandSubtle
                              : tokens.bgSurface,
                          foregroundColor: tokens.textBrand,
                          elevation: 0,
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r12,
                            ),
                          ),
                          side: BorderSide(
                            color: tokens.actionPrimary,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          _isFollowing ? 'Diikuti' : 'Ikuti',
                          style: SirkuitTypography.labelLg(tokens.textBrand),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Identity (`27:62`) — clearance for overlapping avatar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 46, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (tierLabel.isNotEmpty) ...[
                      SponsorTierBadge(
                        rawTier: tierLabel,
                        size: TierBadgeSize.l,
                        tierColor: _sponsor["tier_color"] is Color
                            ? _sponsor["tier_color"] as Color
                            : null,
                        iconSource: SponsorTierStore.iconFor(tierLabel),
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                    ],
                    Expanded(
                      child: Text(
                        sponsorName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const SirkuitIcon(SirkuitIconName.pin, size: 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        locationLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    if (rating.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SirkuitIcon(SirkuitIconName.star, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            rating,
                            style: SirkuitTypography.labelLg(
                              tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SirkuitIcon(SirkuitIconName.box, size: 18),
                        const SizedBox(width: 4),
                        Text(
                          '${_productTotal ?? _allProducts.length}',
                          style: SirkuitTypography.labelLg(tokens.textPrimary),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'produk',
                          style: SirkuitTypography.bodySm(tokens.textSecondary),
                        ),
                      ],
                    ),
                    if (followers.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SirkuitIcon(SirkuitIconName.users, size: 18),
                          const SizedBox(width: 4),
                          Text(
                            followers,
                            style: SirkuitTypography.labelLg(
                              tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'pengikut',
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SirkuitIcon(SirkuitIconName.seal, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Mitra Resmi',
                          style: SirkuitTypography.labelSm(tokens.textPrimary),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SirkuitIcon(SirkuitIconName.truck, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Marketplace Resmi',
                          style: SirkuitTypography.labelSm(tokens.textPrimary),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    Map<String, dynamic> product, {
    required String sponsorName,
    required String rawTier,
    required SirkuitColors tokens,
  }) {
    final String pTitle = (product["name"] ?? "Produk").toString();
    final num priceNum = parsePrice(product["price"]);
    final num discNum = product["discount_price"] == null
        ? priceNum
        : parsePrice(product["discount_price"]);
    final int discPct = (product["discount_percentage"] as num?)?.toInt() ??
        (priceNum > 0 && discNum < priceNum
            ? (((priceNum - discNum) / priceNum) * 100).round()
            : 0);
    final bool hasDiscount = discPct > 0 && discNum < priceNum;
    final String pPrice = _formatRupiah(hasDiscount ? discNum : priceNum);
    final String? pOriginalPrice = hasDiscount
        ? _formatRupiah(priceNum)
        : product["original_price"]?.toString();
    final String? pDiscountLabel = hasDiscount
        ? '-$discPct%'
        : product["discount_label"]?.toString();
    final String? ratingInfo = productRatingInfo(product);
    final String pLink = productLink(product);
    final String? pImage = product["image"]?.toString();
    final bool isFav = WishlistHelper.isWishlisted(pTitle);

    return SirkuitProductCard(
      title: pTitle,
      price: pPrice,
      originalPrice: pOriginalPrice,
      discountLabel: pDiscountLabel,
      ratingInfo: ratingInfo,
      storeName: sponsorName,
      storeTier: rawTier,
      storeTierIcon: SponsorTierStore.iconFor(rawTier),
      image: Container(
        color: tokens.bgMuted,
        child: _buildProductThumbnail(pImage, pTitle, tokens),
      ),
      topRightOverlay: GestureDetector(
        onTap: () {
          WishlistHelper.toggleWishlist(context, {
            "id": product["id"],
            "name": pTitle,
            "price": pPrice,
            "image": pImage ?? "",
            "partner": sponsorName,
            "tier": rawTier,
            "link": pLink,
          });
          setState(() {});
        },
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: tokens.bgSurface.withValues(alpha: 0.9),
            shape: BoxShape.circle,
            border: _isDark ? Border.all(color: tokens.borderDefault) : null,
          ),
          child: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFav ? tokens.statusDanger : tokens.textSecondary,
            size: 16,
          ),
        ),
      ),
      onTap: () {
        final String sponsorLogo = extractSponsorLogo(_sponsor);
        context.push('/product-detail', extra: {
          "id": product["id"],
          "name": pTitle,
          "description": product["description"],
          "price": pPrice,
          "original_price": pOriginalPrice,
          "discount_label": pDiscountLabel,
          "price_raw": hasDiscount ? discNum : priceNum,
          "image": pImage,
          "category": (product["category"] ?? "Sparepart").toString(),
          "rating": productRating(product),
          "sold": productSold(product),
          "partner": sponsorName,
          "partner_logo": sponsorLogo,
          "sponsor_logo": sponsorLogo,
          "tier": rawTier,
          "shopee_url": product["shopee_url"]?.toString(),
          "tokopedia_url": product["tokopedia_url"]?.toString(),
          "link": pLink,
        });
      },
    );
  }
}
