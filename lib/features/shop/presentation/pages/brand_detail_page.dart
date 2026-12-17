import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';

class BrandDetailPage extends StatefulWidget {
  final String brandName;
  const BrandDetailPage({super.key, required this.brandName});

  @override
  State<BrandDetailPage> createState() => _BrandDetailPageState();
}

class _BrandModelEntry {
  final String series;
  final String name;
  final bool hasCourse;
  final bool hasSparepart;
  final bool isLatest;

  const _BrandModelEntry({
    required this.series,
    required this.name,
    required this.hasCourse,
    required this.hasSparepart,
    required this.isLatest,
  });
}

class _BrandDetailPageState extends State<BrandDetailPage> {
  static const List<String> _filterOptions = [
    'Semua',
    'Terbaru',
    'Ada kursus',
    'Ada sparepart',
  ];

  static const Set<String> _brandsWithLogo = {
    'apple',
    'asus',
    'oppo',
    'samsung',
    'vivo',
    'xiaomi',
  };

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  String _selectedFilter = 'Semua';
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();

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

  String get _normalizedBrand => widget.brandName.trim();

  String get _brandKey => _normalizedBrand.toLowerCase();

  bool get _hasBrandLogo => _brandsWithLogo.contains(_brandKey);

  List<_BrandModelEntry> get _catalogModels {
    switch (_brandKey) {
      case 'oppo':
        return const [
          _BrandModelEntry(
            series: 'SERI RENO',
            name: 'Oppo Reno 12 Pro',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI RENO',
            name: 'Oppo Reno 12',
            hasCourse: false,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI RENO',
            name: 'Oppo Reno 11 Pro',
            hasCourse: true,
            hasSparepart: true,
            isLatest: false,
          ),
          _BrandModelEntry(
            series: 'SERI A',
            name: 'Oppo A98',
            hasCourse: false,
            hasSparepart: true,
            isLatest: false,
          ),
          _BrandModelEntry(
            series: 'SERI A',
            name: 'Oppo A78',
            hasCourse: true,
            hasSparepart: true,
            isLatest: false,
          ),
        ];
      case 'apple':
        return const [
          _BrandModelEntry(
            series: 'SERI IPHONE 15',
            name: 'iPhone 15 Pro Max',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI IPHONE 15',
            name: 'iPhone 15',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI IPHONE 14',
            name: 'iPhone 14 Pro Max',
            hasCourse: true,
            hasSparepart: true,
            isLatest: false,
          ),
          _BrandModelEntry(
            series: 'SERI IPHONE 13',
            name: 'iPhone 13 Pro',
            hasCourse: true,
            hasSparepart: true,
            isLatest: false,
          ),
        ];
      case 'samsung':
        return const [
          _BrandModelEntry(
            series: 'SERI GALAXY S',
            name: 'Samsung Galaxy S24 Ultra',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI GALAXY S',
            name: 'Samsung Galaxy S23 Ultra',
            hasCourse: true,
            hasSparepart: true,
            isLatest: false,
          ),
          _BrandModelEntry(
            series: 'SERI GALAXY A',
            name: 'Samsung Galaxy A55',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI GALAXY A',
            name: 'Samsung Galaxy A54',
            hasCourse: false,
            hasSparepart: true,
            isLatest: false,
          ),
        ];
      case 'xiaomi':
        return const [
          _BrandModelEntry(
            series: 'SERI XIAOMI',
            name: 'Xiaomi 14',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI REDMI NOTE',
            name: 'Redmi Note 13 Pro',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI REDMI NOTE',
            name: 'Redmi Note 12',
            hasCourse: false,
            hasSparepart: true,
            isLatest: false,
          ),
          _BrandModelEntry(
            series: 'SERI POCO',
            name: 'Poco X6 Pro',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
        ];
      case 'vivo':
        return const [
          _BrandModelEntry(
            series: 'SERI V',
            name: 'Vivo V30 Pro',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI V',
            name: 'Vivo V29',
            hasCourse: false,
            hasSparepart: true,
            isLatest: false,
          ),
          _BrandModelEntry(
            series: 'SERI Y',
            name: 'Vivo Y100',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
        ];
      default:
        final display = _normalizedBrand.isEmpty ? 'Brand' : _normalizedBrand;
        return [
          _BrandModelEntry(
            series: 'SERI UNGGULAN',
            name: '$display Pro Series',
            hasCourse: true,
            hasSparepart: true,
            isLatest: true,
          ),
          _BrandModelEntry(
            series: 'SERI UNGGULAN',
            name: '$display Reguler Series',
            hasCourse: false,
            hasSparepart: true,
            isLatest: false,
          ),
        ];
    }
  }

  int get _heroModelCount => _brandKey == 'oppo' ? 46 : _catalogModels.length;

  Map<String, List<_BrandModelEntry>> get _filteredGroupedModels {
    final query = _searchController.text.trim().toLowerCase();
    final filtered = _catalogModels.where((item) {
      final matchesFilter = switch (_selectedFilter) {
        'Terbaru' => item.isLatest,
        'Ada kursus' => item.hasCourse,
        'Ada sparepart' => item.hasSparepart,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return item.name.toLowerCase().contains(query) ||
          item.series.toLowerCase().contains(query);
    });

    final map = <String, List<_BrandModelEntry>>{};
    for (final item in filtered) {
      map.putIfAbsent(item.series, () => []).add(item);
    }
    return map;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final grouped = _filteredGroupedModels;
    final String displayBrand =
        _normalizedBrand.isEmpty ? 'Brand' : _normalizedBrand;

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
          title: _isSearching
              ? TextField(
                  controller: _searchController,
                  autofocus: true,
                  style: SirkuitTypography.bodyMd(tokens.textPrimary),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Cari model $displayBrand…',
                    hintStyle: SirkuitTypography.bodyMd(tokens.textTertiary),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                )
              : Text(
                  displayBrand,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
          actions: [
            IconButton(
              icon: Icon(
                _isSearching ? Icons.close_rounded : Icons.search_rounded,
                color: tokens.textPrimary,
              ),
              tooltip: _isSearching ? 'Tutup pencarian' : 'Cari model',
              onPressed: () {
                setState(() {
                  if (_isSearching) {
                    _searchController.clear();
                  }
                  _isSearching = !_isSearching;
                });
              },
            ),
          ],
        ),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // --- 1. Hero (`11:876`) ---
            SliverToBoxAdapter(
              child: Container(
                width: double.infinity,
                color: tokens.bgBrand,
                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SponsorTierBadge(
                          rawTier: 'GOLD',
                          fontSize: 11,
                          iconSize: 14,
                          padding: const EdgeInsets.fromLTRB(10, 4, 8, 4),
                          iconSource: SponsorTierStore.iconFor('GOLD'),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Partner resmi sparepart $displayBrand',
                          style: SirkuitTypography.titleMd(tokens.textOnBrand),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'BraderParts · $_heroModelCount model tersedia',
                          style: SirkuitTypography.bodySm(tokens.textOnBrand),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // --- 2. Tabs (`11:881`) ---
            SliverPersistentHeader(
              pinned: true,
              delegate: _FilterChipsHeaderDelegate(
                backgroundColor: tokens.bgSurface,
                borderColor: isDark ? tokens.borderDefault : null,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1120),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          for (int i = 0; i < _filterOptions.length; i++) ...[
                            if (i > 0) const SizedBox(width: SirkuitSpacing.s8),
                            SirkuitChip(
                              label: _filterOptions[i],
                              selected: _selectedFilter == _filterOptions[i],
                              onTap: () => setState(
                                () => _selectedFilter = _filterOptions[i],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // --- 3. Body Model List (`11:891`) ---
            if (grouped.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(SirkuitSpacing.s24),
                    child: Text(
                      'Tidak ada model yang sesuai filter.',
                      style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    for (int s = 0; s < grouped.entries.length; s++) ...[
                      if (s > 0) const SizedBox(height: SirkuitSpacing.s8),
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1120),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                grouped.entries.elementAt(s).key,
                                style: SirkuitTypography.labelMd(
                                  tokens.textSecondary,
                                ),
                              ),
                              const SizedBox(height: SirkuitSpacing.s8),
                              if (MediaQuery.sizeOf(context).width >=
                                  SirkuitBreakpoints.mediumMax)
                                ...[
                                  for (int i = 0;
                                      i <
                                          grouped.entries
                                              .elementAt(s)
                                              .value
                                              .length;
                                      i += 2) ...[
                                    IntrinsicHeight(
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          Expanded(
                                            child: _buildModelCard(
                                              context,
                                              grouped.entries
                                                  .elementAt(s)
                                                  .value[i],
                                              tokens,
                                            ),
                                          ),
                                          const SizedBox(
                                            width: SirkuitSpacing.s12,
                                          ),
                                          Expanded(
                                            child: i + 1 <
                                                    grouped.entries
                                                        .elementAt(s)
                                                        .value
                                                        .length
                                                ? _buildModelCard(
                                                    context,
                                                    grouped.entries
                                                        .elementAt(s)
                                                        .value[i + 1],
                                                    tokens,
                                                  )
                                                : const SizedBox.shrink(),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(height: SirkuitSpacing.s8),
                                  ],
                                ]
                              else
                                for (final model
                                    in grouped.entries.elementAt(s).value) ...[
                                  _buildModelCard(context, model, tokens),
                                  const SizedBox(height: SirkuitSpacing.s8),
                                ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ]),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildModelCard(
    BuildContext context,
    _BrandModelEntry model,
    SirkuitColors tokens,
  ) {
    final bool isDark = ThemeManager.isDark(context);
    return Material(
      color: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        side: isDark
            ? BorderSide(color: tokens.borderDefault)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/global-search'),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _hasBrandLogo ? Colors.white : tokens.bgBrandSubtle,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  border: _hasBrandLogo && isDark
                      ? Border.all(color: tokens.borderDefault)
                      : null,
                ),
                clipBehavior: Clip.antiAlias,
                padding: _hasBrandLogo
                    ? const EdgeInsets.all(4)
                    : EdgeInsets.zero,
                alignment: Alignment.center,
                child: _hasBrandLogo
                    ? Image.asset(
                        'assets/images/brand_$_brandKey.png',
                        fit: BoxFit.contain,
                        errorBuilder: (_, _, _) => const Center(
                          child: SirkuitIcon(SirkuitIconName.phone, size: 20),
                        ),
                      )
                    : const Center(
                        child: SirkuitIcon(SirkuitIconName.phone, size: 20),
                      ),
              ),
              const SizedBox(width: SirkuitSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      model.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleSm(tokens.textPrimary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s4),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        if (model.hasCourse)
                          _buildModelTag(
                            backgroundColor: tokens.bgBrandSubtle,
                            borderColor: isDark
                                ? tokens.textBrand.withValues(alpha: 0.25)
                                : null,
                            textColor: tokens.textBrand,
                            icon: SirkuitIconName.course,
                            label: 'Ada kursus',
                          ),
                        if (model.hasSparepart)
                          _buildModelTag(
                            backgroundColor: tokens.bgPromoSubtle,
                            borderColor: isDark
                                ? tokens.statusWarning.withValues(alpha: 0.25)
                                : null,
                            textColor: tokens.textPrice,
                            icon: SirkuitIconName.chip,
                            label: 'Ada sparepart',
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: SirkuitSpacing.s8),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: tokens.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModelTag({
    required Color backgroundColor,
    Color? borderColor,
    required Color textColor,
    required SirkuitIconName icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
        border: borderColor != null ? Border.all(color: borderColor) : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SirkuitIcon(icon, size: 16),
          const SizedBox(width: SirkuitSpacing.s4),
          Text(label, style: SirkuitTypography.labelSm(textColor)),
        ],
      ),
    );
  }
}

class _FilterChipsHeaderDelegate extends SliverPersistentHeaderDelegate {
  final Color backgroundColor;
  final Color? borderColor;
  final Widget child;

  _FilterChipsHeaderDelegate({
    required this.backgroundColor,
    this.borderColor,
    required this.child,
  });

  @override
  double get minExtent => 56;

  @override
  double get maxExtent => 56;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: backgroundColor,
        border: borderColor != null
            ? Border(bottom: BorderSide(color: borderColor!))
            : null,
      ),
      alignment: Alignment.centerLeft,
      child: child,
    );
  }

  @override
  bool shouldRebuild(_FilterChipsHeaderDelegate oldDelegate) {
    return backgroundColor != oldDelegate.backgroundColor ||
        borderColor != oldDelegate.borderColor ||
        child != oldDelegate.child;
  }
}
