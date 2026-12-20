import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';

class GlobalSearchPage extends StatefulWidget {
  const GlobalSearchPage({super.key});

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

  // CW-09: daftar produk, mitra, kursus, dan informasi hanya diisi dari API.
  List<Map<String, dynamic>> _dynamicProducts = [];
  List<Map<String, dynamic>> _allBrands = [];

  List<Map<String, dynamic>> _allCourses = [];

  List<Map<String, dynamic>> _allForums = [];

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _searchFocusNode.addListener(_onFocusChanged);
    _loadRecentSearches();
    _fetchDynamicData();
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
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _searchFocusNode.removeListener(_onFocusChanged);
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  Future<void> _fetchDynamicData() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );

      // 1. Fetch Live Products from Database (/shop/products)
      try {
        final dealsRes = await dio.get('/shop/products');
        if (dealsRes.data != null && dealsRes.data['data'] != null) {
          final List list = dealsRes.data['data'];
          if (list.isNotEmpty && mounted) {
            final mapped = list.map<Map<String, dynamic>>((item) {
              final sponsor = item['sponsor'];
              final String tier = sponsor is Map
                  ? SponsorTierBadge.cleanTierName(
                      (sponsor['tier_label'] ?? sponsor['tier'] ?? '')
                          .toString(),
                    )
                  : '';
              return {
                'type': 'product',
                'id': item['id'],
                'name': item['name'] ?? '',
                'category': (item['category'] ?? '').toString().toUpperCase(),
                'price': item['discount_price'] ?? item['price'] ?? 0,
                'originalPrice': item['price'] ?? 0,
                'partner': (sponsor != null && sponsor['name'] != null)
                    ? sponsor['name']
                    : 'Mitra VBAT',
                'tier': tier,
                'rating': (item['rating'] ?? '').toString(),
                'sold': (item['sold'] ?? '').toString(),
                'image': (item['image'] ?? '').toString(),
                'link':
                    (item['shopee_url'] ?? item['tokopedia_url'] ?? '').toString(),
              };
            }).toList();

            setState(() {
              _dynamicProducts = mapped;
            });
          }
        }
      } catch (_) {}

      // 2. Fetch Partner Brands from Database (/sponsors/partners)
      try {
        final brandRes = await dio.get('/sponsors/partners');
        if (brandRes.data != null && brandRes.data['data'] != null) {
          final List list = brandRes.data['data'];
          if (list.isNotEmpty && mounted) {
            final mapped = list.map<Map<String, dynamic>>((item) {
              final prods = (item['products'] as List?) ?? [];
              final tierName = SponsorTierBadge.cleanTierName(
                (item['tier_label'] ?? item['tier'] ?? '').toString(),
              );
              return {
                'type': 'brand',
                'id': item['id'],
                'name': item['name'] ?? '',
                'subtitle': item['description'] ?? '',
                'tier': tierName,
                'rating': (item['rating'] ?? '').toString(),
                'productsCount':
                    prods.isEmpty ? '' : '${prods.length} Produk',
                'logo': item['logo'] ?? '',
                'link': item['website_url'] ?? '',
              };
            }).toList();

            setState(() {
              _allBrands = mapped;
            });
          }
        }
      } catch (_) {}

      // 3. Fetch Live Courses (/courses)
      try {
        final courseRes = await dio.get('/courses');
        final rawCourses = courseRes.data is Map ? courseRes.data['data'] : null;
        if (rawCourses is List && mounted) {
          setState(() {
            _allCourses = rawCourses.whereType<Map>().map<Map<String, dynamic>>((c) {
              return {
                'type': 'course',
                'id': c['id'],
                'title': (c['title'] ?? '').toString(),
                'instructor': (c['instructor_name'] ?? 'VBAT Academy').toString(),
                'topic': (c['category'] ?? c['package_type'] ?? '').toString(),
                'image': resolveMediaUrl(c['thumbnail_url'] ?? c['image']),
              };
            }).toList();
          });
        }
      } catch (_) {}

      // 4. Fetch Live Information Posts (/info)
      try {
        final infoRes = await dio.get('/info');
        final rawInfo = infoRes.data is Map ? infoRes.data['data'] : null;
        if (rawInfo is List && mounted) {
          setState(() {
            _allForums = rawInfo.whereType<Map>().map<Map<String, dynamic>>((f) {
              return {
                'type': 'info',
                'id': f['id'],
                'title': (f['title'] ?? '').toString(),
                'content': (f['excerpt'] ?? f['body'] ?? f['content'] ?? '').toString(),
                'category': (f['category'] ?? 'Informasi').toString(),
              };
            }).toList();
          });
        }
      } catch (_) {}

      // 5. Fetch Popular Searches (/search/popular)
      try {
        final popRes = await dio.get('/search/popular');
        final rawPop = popRes.data is Map ? popRes.data['data'] : null;
        if (rawPop is List && mounted) {
          setState(() {
            _popularSearches = rawPop
                .map((e) => e is Map ? (e['query'] ?? e['keyword'] ?? '').toString() : e.toString())
                .where((s) => s.trim().isNotEmpty)
                .take(8)
                .toList();
          });
        }
      } catch (_) {}
    } catch (_) {}
  }

  void _onSearch(String query) {
    final trimmed = query.trim();
    setState(() {
      _currentQuery = trimmed;
      if (trimmed.isNotEmpty) {
        _recentSearches.removeWhere(
          (item) => item.toLowerCase() == trimmed.toLowerCase(),
        );
        _recentSearches.insert(0, trimmed);
        if (_recentSearches.length > 6) {
          _recentSearches.removeLast();
        }
      }
    });
    if (trimmed.isNotEmpty) {
      _saveRecentSearches();
    }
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
    setState(() {
      _currentQuery = '';
      _selectedTab = 'Semua';
    });
  }

  void _handleBack() {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      context.go('/main');
    }
  }

  List<Map<String, dynamic>> get _filteredProducts {
    if (_currentQuery.isEmpty) return _dynamicProducts;
    final q = _currentQuery.toLowerCase();
    return _dynamicProducts.where((p) {
      return p['name'].toString().toLowerCase().contains(q) ||
          p['category'].toString().toLowerCase().contains(q) ||
          p['partner'].toString().toLowerCase().contains(q);
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredCourses {
    if (_currentQuery.isEmpty) return _allCourses;
    final q = _currentQuery.toLowerCase();
    return _allCourses.where((c) {
      return c['title'].toString().toLowerCase().contains(q) ||
          c['instructor'].toString().toLowerCase().contains(q) ||
          c['topic'].toString().toLowerCase().contains(q);
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredBrands {
    if (_currentQuery.isEmpty) return _allBrands;
    final q = _currentQuery.toLowerCase();
    return _allBrands.where((b) {
      return b['name'].toString().toLowerCase().contains(q) ||
          b['subtitle'].toString().toLowerCase().contains(q);
    }).toList();
  }

  List<Map<String, dynamic>> get _filteredForums {
    if (_currentQuery.isEmpty) return _allForums;
    final q = _currentQuery.toLowerCase();
    return _allForums.where((f) {
      return f['title'].toString().toLowerCase().contains(q) ||
          f['content'].toString().toLowerCase().contains(q) ||
          f['category'].toString().toLowerCase().contains(q);
    }).toList();
  }

  int get _totalResultsCount =>
      _filteredProducts.length +
      _filteredCourses.length +
      _filteredBrands.length +
      _filteredForums.length;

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
                                    onChanged: (val) => setState(
                                      () => _currentQuery = val.trim(),
                                    ),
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
                'Pencarian populer',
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
        if (_dynamicProducts.isNotEmpty) ...[
          const SizedBox(height: SirkuitSpacing.s20),
          _buildSectionHeader(
            tokens,
            'Produk (${_dynamicProducts.length})',
            'Produk',
          ),
          const SizedBox(height: 12),
          _buildHorizontalProductsRow(tokens, _dynamicProducts),
        ],
        const SizedBox(height: SirkuitSpacing.s20),
        _buildSectionHeader(tokens, 'Kursus (${_allCourses.length})', 'Kursus'),
        const SizedBox(height: 12),
        ..._allCourses.take(3).map((c) => _buildCourseCard(tokens, c)),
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
          if (_filteredCourses.isEmpty)
            _buildEmptyTabState(tokens, 'Kursus')
          else
            ..._filteredCourses.map((c) => _buildCourseCard(tokens, c)),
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
          if (_filteredProducts.isEmpty)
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
              itemCount: _filteredProducts.length,
              itemBuilder: (context, index) =>
                  _buildProductCard(tokens, _filteredProducts[index]),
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
          if (_filteredBrands.isEmpty)
            _buildEmptyTabState(tokens, 'Mitra')
          else
            ..._filteredBrands.map((b) => _buildBrandCard(tokens, b)),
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
          if (_filteredForums.isEmpty)
            _buildEmptyTabState(tokens, 'Informasi')
          else
            ..._filteredForums.map((f) => _buildForumCard(tokens, f)),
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
        if (_filteredCourses.isNotEmpty) ...[
          _buildSectionHeader(
            tokens,
            'Kursus (${_filteredCourses.length})',
            'Kursus',
          ),
          const SizedBox(height: 12),
          ..._filteredCourses.take(2).map((c) => _buildCourseCard(tokens, c)),
          const SizedBox(height: 8),
        ],
        if (_filteredProducts.isNotEmpty) ...[
          _buildSectionHeader(
            tokens,
            'Produk (${_filteredProducts.length})',
            'Produk',
          ),
          const SizedBox(height: 12),
          _buildHorizontalProductsRow(tokens, _filteredProducts),
          const SizedBox(height: 14),
        ],
        if (_filteredBrands.isNotEmpty) ...[
          _buildSectionHeader(
            tokens,
            'Mitra (${_filteredBrands.length})',
            'Mitra',
          ),
          const SizedBox(height: 12),
          ..._filteredBrands.take(2).map((b) => _buildBrandCard(tokens, b)),
          const SizedBox(height: 8),
        ],
        if (_filteredForums.isNotEmpty) ...[
          _buildSectionHeader(
            tokens,
            'Informasi (${_filteredForums.length})',
            'Informasi',
          ),
          const SizedBox(height: 12),
          ..._filteredForums.take(2).map((f) => _buildForumCard(tokens, f)),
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
    final String title = course['title'] as String;
    final String topic = course['topic'] as String? ?? 'Materi Video';
    final String duration = course['duration'] as String? ?? '';
    final String image =
        course['image'] as String? ?? 'assets/images/course_soldering.png';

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
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Membuka materi: $title'),
                backgroundColor: tokens.actionPrimary,
                duration: const Duration(seconds: 2),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                  child: SizedBox(
                    width: 72,
                    height: 48,
                    child: Image.asset(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _buildPlaceholder(tokens),
                    ),
                  ),
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.titleSm(tokens.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$topic · video $duration',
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
    final String title = product['name'] as String;
    final num priceNum = product['price'] as num? ?? 0;
    final num origNum = product['originalPrice'] as num? ?? priceNum;
    final String partner = product['partner'] as String? ?? 'Mitra VBAT';
    final String tier = product['tier'] as String? ?? '';
    final String image = product['image'] as String? ?? '';
    final String rating = product['rating'] as String? ?? '';
    final String sold = product['sold'] as String? ?? '';
    final String link = product['link'] as String? ?? '';

    final int discountPct = origNum > priceNum && origNum > 0
        ? (((origNum - priceNum) / origNum) * 100).round()
        : 0;
    final String? ratingInfo = rating.isNotEmpty
        ? (sold.isNotEmpty ? '$rating · $sold terjual' : rating)
        : null;
    final bool isFav = WishlistHelper.items.any((x) => x['name'] == title);

    return SirkuitProductCard(
      title: title,
      price: _formatRupiah(priceNum),
      originalPrice: origNum > priceNum ? _formatRupiah(origNum) : null,
      discountLabel: discountPct > 0 ? '-$discountPct%' : null,
      ratingInfo: ratingInfo,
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
            'link': link,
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
        context.push(
          '/product-detail',
          extra: {
            ...product,
            'name': title,
            'price': _formatRupiah(priceNum),
            if (origNum > priceNum) 'original_price': _formatRupiah(origNum),
            if (discountPct > 0) 'discount_label': '-$discountPct%',
            'image': image,
            'partner': partner,
            'tier': tier,
            'partner_logo': extractSponsorLogo(product),
            'link': link,
          },
        );
      },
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
    final String name = brand['name'] as String;
    final String subtitle = brand['subtitle'] as String;
    final String tier = brand['tier'] as String? ?? '';
    final String logo = brand['logo'] as String? ?? '';
    final String productsCount = brand['productsCount'] as String? ?? '';
    final String link = brand['link'] as String? ?? '';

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
        onTap: () => WishlistHelper.showMarketplaceSheet(context, name, link),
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
                  final resolvedLogo = resolveMediaUrl(logo);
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
                    if (subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                    ],
                    if (productsCount.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        productsCount,
                        style: SirkuitTypography.labelMd(tokens.textBrand),
                      ),
                    ],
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

  Widget _buildForumCard(SirkuitColors tokens, Map<String, dynamic> forum) {
    final String title = forum['title'] as String;
    final String author = forum['author'] as String;
    final String date = forum['date'] as String;
    final String content = forum['content'] as String;
    final String category = forum['category'] as String;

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
        onTap: () => context.push('/forum-detail', extra: forum),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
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
                  const SizedBox(width: SirkuitSpacing.s8),
                  Expanded(
                    child: Text(
                      '$author · $date',
                      style: SirkuitTypography.bodySm(tokens.textTertiary),
                    ),
                  ),
                ],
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

  Widget _buildPlaceholder(SirkuitColors tokens) {
    return Container(
      color: tokens.bgMuted,
      child: Center(
        child: Icon(
          Icons.image_rounded,
          color: tokens.textTertiary,
          size: 28,
        ),
      ),
    );
  }
}
