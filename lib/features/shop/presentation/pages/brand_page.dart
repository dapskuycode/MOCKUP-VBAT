import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';

class BrandPage extends StatefulWidget {
  const BrandPage({super.key});

  @override
  State<BrandPage> createState() => _BrandPageState();
}

class _BrandPageState extends State<BrandPage> {
  static const List<String> _popularBrands = [
    'Apple',
    'Samsung',
    'Xiaomi',
    'Oppo',
    'Vivo',
  ];

  static const Set<String> _brandsWithLogo = {
    'apple',
    'asus',
    'oppo',
    'samsung',
    'vivo',
    'xiaomi',
  };

  static const List<String> _allBrands = [
    'Advan',
    'Apple',
    'Asus',
    'Infinix',
    'Itel',
    'Oppo',
    'Realme',
    'Samsung',
    'Tecno',
    'Vivo',
    'Xiaomi',
  ];

  static const List<String> _indexLetters = [
    'A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J', 'K',
    'L', 'M', 'N', 'O', 'P', 'R', 'S', 'T', 'V', 'X', 'Z',
  ];

  final TextEditingController _searchController = TextEditingController();
  final Map<String, GlobalKey> _sectionKeys = {};

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _searchController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  Map<String, List<String>> get _groupedBrands {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _allBrands.where((b) {
      return query.isEmpty || b.toLowerCase().contains(query);
    }).toList();

    final map = <String, List<String>>{};
    for (final brand in filtered) {
      final letter = brand[0].toUpperCase();
      map.putIfAbsent(letter, () => []).add(brand);
    }
    return map;
  }

  void _scrollToLetter(String letter) {
    final key = _sectionKeys[letter];
    final ctx = key?.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final grouped = _groupedBrands;
    final availableLetters = grouped.keys.toSet();

    for (final letter in availableLetters) {
      _sectionKeys.putIfAbsent(letter, () => GlobalKey());
    }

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
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Brand HP',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final bool isSplit =
                constraints.maxWidth >= SirkuitBreakpoints.mediumMax;
            final Widget searchAndList = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- 1. SearchBar (`11:747`) ---
                  Container(
                    height: 44,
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
                        hintText: 'Cari brand HP…',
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
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  if (!isSplit) ...[
                    // --- 2. Sponsored Banner (`11:750`) ---
                    Material(
                      color: tokens.bgBrandSubtle,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      child: InkWell(
                        onTap: () => context.push('/best-deals'),
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              const SirkuitIconTile(
                                icon: SirkuitIconName.shop,
                                hue: SirkuitIconHue.orange,
                                size: SirkuitIconTileSize.s48,
                              ),
                              const SizedBox(width: SirkuitSpacing.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SponsorTierBadge(
                                      rawTier: 'GOLD',
                                      fontSize: 11,
                                      iconSize: 14,
                                      padding: const EdgeInsets.fromLTRB(
                                        10,
                                        4,
                                        8,
                                        4,
                                      ),
                                      iconSource:
                                          SponsorTierStore.iconFor('GOLD'),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Sparepart resmi semua brand bersama BraderParts',
                                      style: SirkuitTypography.labelLg(
                                        tokens.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // --- 3. Brand terpopuler (`11:757` & `11:758`) ---
                    Text(
                      'Brand terpopuler',
                      style: SirkuitTypography.titleSm(tokens.textPrimary),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final brand in _popularBrands)
                          Expanded(
                            child: _buildPopularBrand(context, brand, tokens),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                  ],

                  // --- 4. Semua brand (A–Z) (`11:779` & `11:780`) ---
                  Text(
                    'Semua brand (A–Z)',
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: 14),

                  if (grouped.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: SirkuitStateView(
                        icon: SirkuitIconName.search,
                        hue: SirkuitIconHue.blue,
                        title: 'Brand tidak ditemukan',
                        description: 'Coba kata kunci pencarian yang lain.',
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                        border: isDark
                            ? Border.all(color: tokens.borderDefault)
                            : null,
                        boxShadow: SirkuitShadows.card(isDark),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final entry in grouped.entries) ...[
                            Padding(
                              key: _sectionKeys[entry.key],
                              padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                              child: Text(
                                entry.key,
                                style: SirkuitTypography.labelMd(
                                  tokens.textBrand,
                                ),
                              ),
                            ),
                            for (final brand in entry.value)
                              _buildBrandListItem(context, brand, tokens),
                          ],
                        ],
                      ),
                    ),
                ],
              );

            final Widget tabletSideOverview = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: tokens.bgBrandSubtle,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  child: InkWell(
                    onTap: () => context.push('/best-deals'),
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          const SirkuitIconTile(
                            icon: SirkuitIconName.shop,
                            hue: SirkuitIconHue.orange,
                            size: SirkuitIconTileSize.s48,
                          ),
                          const SizedBox(width: SirkuitSpacing.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SponsorTierBadge(
                                  rawTier: 'GOLD',
                                  fontSize: 11,
                                  iconSize: 14,
                                  padding: const EdgeInsets.fromLTRB(
                                    10,
                                    4,
                                    8,
                                    4,
                                  ),
                                  iconSource: SponsorTierStore.iconFor('GOLD'),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Sparepart resmi semua brand bersama BraderParts',
                                  style: SirkuitTypography.labelLg(
                                    tokens.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                Container(
                  padding: const EdgeInsets.all(SirkuitSpacing.s16),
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
                      Text(
                        'Brand terpopuler',
                        style: SirkuitTypography.titleSm(tokens.textPrimary),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: SirkuitSpacing.s16,
                        runSpacing: SirkuitSpacing.s16,
                        children: [
                          for (final brand in _popularBrands)
                            SizedBox(
                              width: 84,
                              child: _buildPopularBrand(context, brand, tokens),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );

            return Stack(
              children: [
                SirkuitAdaptiveBody(
                  maxWidth: isSplit ? 1120 : 840,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      isSplit ? 24 : 16,
                      isSplit ? 24 : 16,
                      isSplit ? 36 : 28,
                      32,
                    ),
                    physics: const BouncingScrollPhysics(),
                    children: [
                      if (isSplit)
                        SirkuitSplitLayout(
                          primaryFlex: 6,
                          secondaryFlex: 4,
                          spacing: SirkuitSpacing.s24,
                          primary: searchAndList,
                          secondary: tabletSideOverview,
                        )
                      else
                        searchAndList,
                    ],
                  ),
                ),

                // --- 5. Indeks Huruf A-Z Floating (`11:817`) ---
                Positioned(
                  right: 6,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final letter in _indexLetters)
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: availableLetters.contains(letter)
                                  ? () => _scrollToLetter(letter)
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 1,
                                ),
                                child: Text(
                                  letter,
                                  style: SirkuitTypography.labelSm(
                                    availableLetters.contains(letter)
                                        ? tokens.textBrand
                                        : tokens.textDisabled,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPopularBrand(
    BuildContext context,
    String name,
    SirkuitColors tokens,
  ) {
    final bool hasLogo = _brandsWithLogo.contains(name.toLowerCase());
    return GestureDetector(
      onTap: () => context.push('/brand-detail/$name'),
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.all(6),
            child: hasLogo
                ? Image.asset(
                    'assets/images/brand_${name.toLowerCase()}.png',
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const Center(
                      child: SirkuitIcon(SirkuitIconName.phone, size: 24),
                    ),
                  )
                : const Center(
                    child: SirkuitIcon(SirkuitIconName.phone, size: 24),
                  ),
          ),
          const SizedBox(height: 6),
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: SirkuitTypography.labelSm(tokens.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildBrandListItem(
    BuildContext context,
    String name,
    SirkuitColors tokens,
  ) {
    final bool hasLogo = _brandsWithLogo.contains(name.toLowerCase());
    return InkWell(
      onTap: () => context.push('/brand-detail/$name'),
      child: Container(
        height: 52,
        padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s16),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: hasLogo ? Colors.white : tokens.bgBrandSubtle,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
              ),
              clipBehavior: Clip.antiAlias,
              padding: hasLogo ? const EdgeInsets.all(2) : EdgeInsets.zero,
              alignment: Alignment.center,
              child: hasLogo
                  ? Image.asset(
                      'assets/images/brand_${name.toLowerCase()}.png',
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => const Center(
                        child: SirkuitIcon(SirkuitIconName.phone, size: 16),
                      ),
                    )
                  : const Center(
                      child: SirkuitIcon(SirkuitIconName.phone, size: 16),
                    ),
            ),
            const SizedBox(width: SirkuitSpacing.s12),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.bodyMd(tokens.textPrimary),
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: tokens.textTertiary,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
