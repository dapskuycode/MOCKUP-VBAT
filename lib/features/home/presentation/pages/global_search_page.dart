import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/popular_searches.dart';
import 'package:vbat_ponsel/core/utils/product_fields.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';
import 'package:vbat_ponsel/features/belajar/presentation/widgets/course_widgets.dart';

class GlobalSearchPage extends StatefulWidget {
  final ApiClient? apiClient;
  const GlobalSearchPage({super.key, this.apiClient});

  @override
  State<GlobalSearchPage> createState() => _GlobalSearchPageState();
}

class _GlobalSearchPageState extends State<GlobalSearchPage> {
  static const List<String> _tabs = [
    'Semua',
    'Kursus',
    'Produk',
    'Mitra',
    'Informasi',
  ];

  static const String _recentPrefsKey = 'vbat_recent_searches';

  List<String> _popularSearches = [];

  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();

  String _selectedTab = 'Semua';
  String _currentQuery = '';

  final List<String> _recentSearches = [];

  // CW-09: hasil hanya dari `GET /search`, tidak ada data contoh.
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _brands = [];
  List<Map<String, dynamic>> _courses = [];
  List<Map<String, dynamic>> _infos = [];

  late final ApiClient _api = widget.apiClient ?? ApiClient(dio: Dio());
  Timer? _debounce;
  int _request = 0;
  bool _loading = false;
  bool _failed = false;

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _searchFocusNode.addListener(_onFocusChanged);
    _loadRecentSearches();
    _loadPopularSearches();
  }

  Future<void> _loadRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getStringList(_recentPrefsKey) ?? const [];
      if (mounted && saved.isNotEmpty) {
        setState(() {
          _recentSearches
            ..clear()
            ..addAll(saved.take(6));
        });
      }
    } catch (_) {}
  }

  Future<void> _saveRecentSearches() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_recentPrefsKey, _recentSearches);
    } catch (_) {}
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _searchFocusNode.removeListener(_onFocusChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _loadPopularSearches() async {
    final popular = await fetchPopularSearches(_api);
    if (mounted) setState(() => _popularSearches = popular);
  }

  void _onChanged(String value) {
    final query = value.trim();
    if (query == _currentQuery) return setState(() {});
    _debounce?.cancel();
    // Anything still on its way belongs to the older text.
    _request++;
    setState(() {
      _currentQuery = query;
      _loading = query.isNotEmpty;
      _failed = false;
    });
    if (query.isNotEmpty) {
      _debounce = Timer(const Duration(milliseconds: 300), _search);
    }
  }

  static List<Map<String, dynamic>> _rows(dynamic raw) => [
    for (final row in (raw as List).whereType<Map>())
      Map<String, dynamic>.from(row),
  ];

  Future<void> _search() async {
    _debounce?.cancel();
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
    });
    List<List<Map<String, dynamic>>>? found;
    try {
      final res = await _api.get(
        '/search',
        queryParameters: {'q': _currentQuery, 'limit': 30},
      );
      final data = res.data['data'];
      found = [
        _rows(data['products']),
        _rows(data['courses']),
        _rows(data['partners']),
        _rows(data['info']),
      ];
    } catch (_) {}
    if (!mounted || request != _request) return;
    setState(() {
      _loading = false;
      _failed = found == null;
      if (found == null) return;
      _products = found[0];
      _courses = found[1];
      _brands = found[2];
      _infos = found[3];
    });
  }

  void _onSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return _clearSearch();
    setState(() {
      _currentQuery = trimmed;
      _recentSearches.removeWhere(
        (item) => item.toLowerCase() == trimmed.toLowerCase(),
      );
      _recentSearches.insert(0, trimmed);
      if (_recentSearches.length > 6) _recentSearches.removeLast();
    });
    _saveRecentSearches();
    _search();
  }

  void _applyQuickQuery(String query) {
    _searchController.text = query;
    _searchController.selection = TextSelection.fromPosition(
      TextPosition(offset: query.length),
    );
    _onSearch(query);
  }

  void _clearSearch() {
    _searchController.clear();
    _selectedTab = 'Semua';
    _onChanged('');
  }

  void _handleBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/main');
    }
  }

  int get _totalResultsCount =>
      _products.length + _courses.length + _brands.length + _infos.length;

  String _formatRupiah(num val) {
    final str = val.toInt().toString();
    final formatted = str.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]}.',
    );
    return 'Rp$formatted';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final bool isFocusedOrActive =
        _searchFocusNode.hasFocus || _currentQuery.isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        body: Column(
          children: [
            // --- 1. Header Putih/Surface + Search Input + "Batal" (Figma 17:1361) ---
            Container(
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                border: isDark
                    ? Border(bottom: BorderSide(color: tokens.borderDefault))
                    : null,
              ),
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    SirkuitSpacing.s16,
                    SirkuitSpacing.s8,
                    SirkuitSpacing.s16,
                    10,
                  ),
                  child: SirkuitAdaptiveBody(
                    maxWidth: 960,
                    padding: EdgeInsets.zero,
                    child: Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 44,
                            decoration: BoxDecoration(
                              color: tokens.bgMuted,
                              borderRadius: BorderRadius.circular(
                                SirkuitSpacing.r12,
                              ),
                              border: Border.all(
                                color: isFocusedOrActive
                                    ? tokens.actionPrimary
                                    : tokens.borderInput,
                                width: 1.5,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: SirkuitSpacing.s12,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: tokens.textTertiary,
                                ),
                                const SizedBox(width: SirkuitSpacing.s8),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    focusNode: _searchFocusNode,
                                    autofocus: true,
                                    textInputAction: TextInputAction.search,
                                    onChanged: _onChanged,
                                    onSubmitted: _onSearch,
                                    style: SirkuitTypography.bodyMd(
                                      tokens.textPrimary,
                                    ),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Cari kursus, produk, mitra...',
                                      hintStyle: SirkuitTypography.bodyMd(
                                        tokens.textTertiary,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                                if (_searchController.text.isNotEmpty)
                                  GestureDetector(
                                    onTap: _clearSearch,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 6),
                                      child: Icon(
                                        Icons.close_rounded,
                                        size: 18,
                                        color: tokens.textTertiary,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: SirkuitSpacing.s8),
                        TextButton(
                          onPressed: _handleBack,
                          style: TextButton.styleFrom(
                            foregroundColor: tokens.textBrand,
                            padding: const EdgeInsets.symmetric(
                              horizontal: SirkuitSpacing.s8,
                            ),
                            minimumSize: const Size(0, 44),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Batal',
                            style: SirkuitTypography.labelLg(tokens.textBrand),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // --- 2. Body ---
            Expanded(
              child: SirkuitAdaptiveBody(
                maxWidth: 960,
                padding: EdgeInsets.zero,
                child: _currentQuery.isEmpty
                    ? _buildInitialSuggestionsView(tokens)
                    : _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _failed
                    ? SirkuitStatePresets.serverError(onRetry: _search)
                    : (_totalResultsCount == 0
                          ? _buildEmptyState(tokens)
                          : _buildSearchResultsView(tokens)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterAndHistoryHeader(SirkuitColors tokens) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 36,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: _tabs.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: SirkuitSpacing.s8),
            itemBuilder: (context, index) {
              final tab = _tabs[index];
              return SirkuitChip(
                label: tab,
                selected: _selectedTab == tab,
                onTap: () => setState(() => _selectedTab = tab),
              );
            },
          ),
        ),
        if (_recentSearches.isNotEmpty) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 32,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: _recentSearches.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: SirkuitSpacing.s8),
              itemBuilder: (context, index) {
                final query = _recentSearches[index];
                return InkWell(
                  onTap: () => _applyQuickQuery(query),
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(
                        SirkuitSpacing.rFull,
                      ),
                      border: _isDark
                          ? Border.all(color: tokens.borderDefault)
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 14,
                          color: tokens.textTertiary,
                        ),
                        const SizedBox(width: SirkuitSpacing.s4),
                        Text(
                          query,
                          style: SirkuitTypography.labelMd(
                            tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildInitialSuggestionsView(SirkuitColors tokens) {
    return ListView(
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildFilterAndHistoryHeader(tokens),
        const SizedBox(height: SirkuitSpacing.s20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                _popularSearches.isEmpty ? '' : 'Pencarian populer',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
            ),
            if (_recentSearches.isNotEmpty) ...[
              const SizedBox(width: SirkuitSpacing.s8),
              GestureDetector(
                onTap: () => setState(() => _recentSearches.clear()),
                child: Text(
                  'Hapus riwayat',
                  style: SirkuitTypography.labelMd(tokens.textBrand),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: SirkuitSpacing.s12),
        Wrap(
          spacing: SirkuitSpacing.s8,
          runSpacing: SirkuitSpacing.s8,
          children: _popularSearches.map((chip) {
            return InkWell(
              onTap: () => _applyQuickQuery(chip),
              borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                  border: Border.all(color: tokens.borderDefault),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.trending_up_rounded,
                      size: 15,
                      color: tokens.textBrand,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      chip,
                      style: SirkuitTypography.labelMd(tokens.textPrimary),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildSearchResultsView(SirkuitColors tokens) {
    if (_selectedTab == 'Kursus') {
      return ListView(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildFilterAndHistoryHeader(tokens),
          const SizedBox(height: 14),
          if (_courses.isEmpty)
            _buildEmptyTabState(tokens, 'Kursus')
          else
            ..._courses.map((c) => _buildCourseCard(tokens, c)),
        ],
      );
    }

    if (_selectedTab == 'Produk') {
      return ListView(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildFilterAndHistoryHeader(tokens),
          const SizedBox(height: 14),
          if (_products.isEmpty)
            _buildEmptyTabState(tokens, 'Produk')
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: SirkuitProductCard.gridAspectRatio(context),
              ),
              itemCount: _products.length,
              itemBuilder: (context, index) =>
                  _buildProductCard(tokens, _products[index]),
            ),
        ],
      );
    }

    if (_selectedTab == 'Mitra') {
      return ListView(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildFilterAndHistoryHeader(tokens),
          const SizedBox(height: 14),
          if (_brands.isEmpty)
            _buildEmptyTabState(tokens, 'Mitra')
          else
            ..._brands.map((b) => _buildBrandCard(tokens, b)),
        ],
      );
    }

    if (_selectedTab == 'Informasi') {
      return ListView(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        physics: const BouncingScrollPhysics(),
        children: [
          _buildFilterAndHistoryHeader(tokens),
          const SizedBox(height: 14),
          if (_infos.isEmpty)
            _buildEmptyTabState(tokens, 'Informasi')
          else
            ..._infos.map((f) => _buildInfoCard(tokens, f)),
        ],
      );
    }

    // Tab "Semua" (Figma H1 17:1359)
    return ListView(
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      physics: const BouncingScrollPhysics(),
      children: [
        _buildFilterAndHistoryHeader(tokens),
        const SizedBox(height: 14),
        if (_courses.isNotEmpty) ...[
          _buildSectionHeader(
            tokens,
            'Kursus (${_courses.length})',
            'Kursus',
          ),
          const SizedBox(height: 12),
          ..._courses.take(2).map((c) => _buildCourseCard(tokens, c)),
          const SizedBox(height: 8),
        ],
        if (_products.isNotEmpty) ...[
          _buildSectionHeader(
            tokens,
            'Produk (${_products.length})',
            'Produk',
          ),
          const SizedBox(height: 12),
          _buildHorizontalProductsRow(tokens, _products),
          const SizedBox(height: 14),
        ],
        if (_brands.isNotEmpty) ...[
          _buildSectionHeader(
            tokens,
            'Mitra (${_brands.length})',
            'Mitra',
          ),
          const SizedBox(height: 12),
          ..._brands.take(2).map((b) => _buildBrandCard(tokens, b)),
          const SizedBox(height: 8),
        ],
        if (_infos.isNotEmpty) ...[
          _buildSectionHeader(
            tokens,
            'Informasi (${_infos.length})',
            'Informasi',
          ),
          const SizedBox(height: 12),
          ..._infos.take(2).map((f) => _buildInfoCard(tokens, f)),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(
    SirkuitColors tokens,
    String title,
    String targetTab,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
        const SizedBox(width: SirkuitSpacing.s8),
        GestureDetector(
          onTap: () => setState(() => _selectedTab = targetTab),
          child: Text(
            'Lihat semua',
            style: SirkuitTypography.labelMd(tokens.textBrand),
          ),
        ),
      ],
    );
  }

  Widget _buildCourseCard(SirkuitColors tokens, Map<String, dynamic> course) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: _isDark ? Border.all(color: tokens.borderDefault) : null,
        boxShadow: SirkuitShadows.card(_isDark),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          onTap: () => context.push('/courses/${course['id']}'),
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                const SirkuitIconTile(icon: SirkuitIconName.course),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (course['title'] ?? '').toString(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.titleSm(tokens.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        courseCategory(course['course_type']),
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalProductsRow(
    SirkuitColors tokens,
    List<Map<String, dynamic>> products,
  ) {
    return SizedBox(
      height: 316,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: products.length,
        separatorBuilder: (_, _) => const SizedBox(width: SirkuitSpacing.s12),
        itemBuilder: (context, index) => SizedBox(
          width: 172,
          child: _buildProductCard(tokens, products[index]),
        ),
      ),
    );
  }

  Widget _buildProductCard(SirkuitColors tokens, Map<String, dynamic> product) {
    final String title = (product['name'] ?? '').toString();
    final num origNum = parsePrice(product['price']);
    final num priceNum = parsePrice(product['discount_price'] ?? origNum);
    final String partner = (product['store'] ?? '').toString();
    final String tier = SponsorTierBadge.cleanTierName(
      (product['tier'] ?? '').toString(),
    );
    final String image = resolveMediaUrl(product['image_url']);

    final int discountPct = origNum > priceNum
        ? (((origNum - priceNum) / origNum) * 100).round()
        : 0;
    final bool isFav = WishlistHelper.isWishlisted(title);

    return SirkuitProductCard(
      title: title,
      price: _formatRupiah(priceNum),
      originalPrice: origNum > priceNum ? _formatRupiah(origNum) : null,
      discountLabel: discountPct > 0 ? '-$discountPct%' : null,
      storeName: partner,
      storeTier: tier.isNotEmpty ? tier : null,
      storeTierIcon: tier.isNotEmpty ? SponsorTierStore.iconFor(tier) : null,
      topRightOverlay: GestureDetector(
        onTap: () {
          WishlistHelper.toggleWishlist(context, {
            'id': product['id'],
            'name': title,
            'price': _formatRupiah(priceNum),
            'image': image,
            'partner': partner,
            'tier': tier,
            'link': '',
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
      // The search answer has no buy links; the page loads the full product.
      onTap: () => context.push('/product-detail?id=${product['id']}'),
      image: image.startsWith('http')
          ? Image.network(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => SirkuitProductCard.placeholder(context),
            )
          : image.startsWith('assets/')
          ? Image.asset(
              image,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => SirkuitProductCard.placeholder(context),
            )
          : SirkuitProductCard.placeholder(context),
    );
  }

  Widget _buildBrandCard(SirkuitColors tokens, Map<String, dynamic> brand) {
    final String name = (brand['name'] ?? '').toString();
    final String tier = SponsorTierBadge.cleanTierName(
      (brand['tier'] ?? '').toString(),
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: tokens.borderDefault),
        boxShadow: SirkuitShadows.card(_isDark),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        onTap: () => context.push('/sponsor-detail?id=${brand['id']}'),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.borderDefault),
                ),
                clipBehavior: Clip.antiAlias,
                child: () {
                  final resolvedLogo = extractSponsorLogo(brand);
                  if (resolvedLogo.startsWith('http')) {
                    return Image.network(
                      resolvedLogo,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: SirkuitIcon(SirkuitIconName.shop, size: 22),
                      ),
                    );
                  }
                  if (resolvedLogo.isNotEmpty) {
                    return Image.asset(
                      resolvedLogo,
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: SirkuitIcon(SirkuitIconName.shop, size: 22),
                      ),
                    );
                  }
                  return const Center(
                    child: SirkuitIcon(SirkuitIconName.shop, size: 22),
                  );
                }(),
              ),
              const SizedBox(width: SirkuitSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SirkuitTypography.titleSm(
                              tokens.textPrimary,
                            ),
                          ),
                        ),
                        if (tier.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          SponsorTierBadge(
                            rawTier: tier,
                            iconOnly: true,
                            iconSource: SponsorTierStore.iconFor(tier),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: tokens.textTertiary),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(SirkuitColors tokens, Map<String, dynamic> info) {
    final String title = (info['title'] ?? '').toString();
    final String content = (info['body'] ?? '').toString();
    final String category = (info['category'] ?? '').toString();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: tokens.borderDefault),
        boxShadow: SirkuitShadows.card(_isDark),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        onTap: () => context.push('/info/${info['slug']}'),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s8,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: tokens.bgBrandSubtle,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  category,
                  style: SirkuitTypography.labelSm(tokens.textBrand),
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Text(
                title,
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              const SizedBox(height: SirkuitSpacing.s4),
              Text(
                content,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Empty State (Figma E2 Pencarian tidak ditemukan 41:3422) ---
  Widget _buildEmptyState(SirkuitColors tokens) {
    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(48, 88, 48, 48),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SirkuitEmptyIllustration(
                  icon: SirkuitIconName.search,
                  hue: SirkuitIconHue.blue,
                ),
                const SizedBox(height: 28),
                Text(
                  '“$_currentQuery” tidak ditemukan',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.titleMd(
                    tokens.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  'Coba kata lain atau lebih umum, misalnya “LCD Poco”. Periksa juga ejaan.',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.bodyMd(
                    tokens.textSecondary,
                  ).copyWith(fontSize: 13, height: 18 / 13),
                ),
                const SizedBox(height: 28),
                SirkuitButton(
                  label: 'Hapus pencarian',
                  onPressed: _clearSearch,
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                SirkuitButton(
                  label: 'Lihat kategori populer',
                  variant: SirkuitButtonVariant.tertiary,
                  onPressed: _clearSearch,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyTabState(SirkuitColors tokens, String tabName) {
    return SirkuitStateView(
      icon: SirkuitIconName.search,
      hue: SirkuitIconHue.blue,
      title: 'Tidak ada $tabName untuk “$_currentQuery”',
      description: 'Coba pilih tab “Semua” untuk melihat hasil kategori lainnya.',
      actionLabel: 'Lihat semua kategori',
      onAction: () => setState(() => _selectedTab = 'Semua'),
    );
  }
}
