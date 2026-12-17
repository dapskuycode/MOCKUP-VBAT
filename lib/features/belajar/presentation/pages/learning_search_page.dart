import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/vbat_navigation.dart';
import 'package:vbat_ponsel/features/belajar/presentation/widgets/course_widgets.dart';

enum _SearchGroup { materi, hardwareSolution, ebook }

enum _SearchFilter { all, android, iphone, free, hs }

class _LearningSearchItem {
  final String id;
  final String title;
  final String meta;
  final String tag;
  final String courseName;
  final String image;
  final _SearchGroup group;
  final _SearchFilter filterCategory;
  final bool isLocked;
  final String keywords;

  const _LearningSearchItem({
    required this.id,
    required this.title,
    required this.meta,
    required this.tag,
    required this.courseName,
    required this.image,
    required this.group,
    required this.filterCategory,
    this.isLocked = false,
    this.keywords = '',
  });

  String get searchableText =>
      '$title $meta $tag $courseName $keywords'.toLowerCase();
}

/// Halaman `02j Belajar · hasil cari materi · Compact` (Figma `134:6508`).
class LearningSearchPage extends StatefulWidget {
  final String initialQuery;

  const LearningSearchPage({super.key, this.initialQuery = ''});

  @override
  State<LearningSearchPage> createState() => _LearningSearchPageState();
}

class _LearningSearchPageState extends State<LearningSearchPage> {
  late final TextEditingController _searchController;
  final FocusNode _searchFocusNode = FocusNode();
  late String _query;
  _SearchFilter _selectedFilter = _SearchFilter.all;

  static const List<String> _popularQueries = [
    'skema power',
    'multimeter',
    'charging',
    'iphone',
  ];

  static const List<_LearningSearchItem> _catalog = [
    // Materi
    _LearningSearchItem(
      id: 'm-1',
      title: '3.2 Membaca skema jalur power',
      meta: 'Bab 3 · 12 mnt',
      tag: 'ANDROID',
      courseName: 'Diagnostik Motherboard Android',
      image: 'assets/images/course_1.png',
      group: _SearchGroup.materi,
      filterCategory: _SearchFilter.android,
      keywords: 'skema jalur power android ic motherboard',
    ),
    _LearningSearchItem(
      id: 'm-2',
      title: 'Skema power iPhone X–13',
      meta: 'Bab 2 · 15 mnt',
      tag: 'IPHONE',
      courseName: 'Microsoldering & Logic Board iPhone',
      image: 'assets/images/course_soldering.png',
      group: _SearchGroup.materi,
      filterCategory: _SearchFilter.iphone,
      keywords: 'skema power iphone logic board pmic',
    ),
    _LearningSearchItem(
      id: 'm-3',
      title: 'Dasar membaca skema',
      meta: 'Free Course · 8 mnt',
      tag: 'GRATIS',
      courseName: 'Membaca Skema HP dari Nol',
      image: 'assets/images/PHOTO-2026-07-22-20-20-24.jpg',
      group: _SearchGroup.materi,
      filterCategory: _SearchFilter.free,
      keywords: 'dasar membaca skema jalur power gratis pemula',
    ),
    _LearningSearchItem(
      id: 'm-4',
      title: 'Ganti Konektor Charger USB-C',
      meta: 'Bab 2 · 10 mnt',
      tag: 'ANDROID',
      courseName: 'Teknik Solder & Penggantian Konektor',
      image: 'assets/images/course_soldering.png',
      group: _SearchGroup.materi,
      filterCategory: _SearchFilter.android,
      keywords: 'usb c charger port konektor solder android',
    ),
    _LearningSearchItem(
      id: 'm-5',
      title: 'Kalibrasi Face ID & TrueDepth',
      meta: 'Bab 4 · 14 mnt',
      tag: 'IPHONE',
      courseName: 'Spesialis Servis iPhone Seri 11–15',
      image: 'assets/images/product_lcd.png',
      group: _SearchGroup.materi,
      filterCategory: _SearchFilter.iphone,
      keywords: 'face id truedepth sensor iphone layar',
    ),
    _LearningSearchItem(
      id: 'm-6',
      title: 'Cek Short Multimeter Pemula',
      meta: 'Free Course · 6 mnt',
      tag: 'GRATIS',
      courseName: 'Dasar Multimeter untuk Teknisi Pemula',
      image: 'assets/images/course_1.png',
      group: _SearchGroup.materi,
      filterCategory: _SearchFilter.free,
      keywords: 'multimeter short avometer gratis dasar',
    ),

    // Hardware Solution
    _LearningSearchItem(
      id: 'hs-1',
      title: 'Power IC · Samsung A52',
      meta: 'Samsung · 6 langkah',
      tag: 'HS',
      courseName: 'Diagnostik Motherboard Android',
      image: 'assets/images/product_battery.png',
      group: _SearchGroup.hardwareSolution,
      filterCategory: _SearchFilter.hs,
      isLocked: true,
      keywords: 'skema jalur power ic samsung a52 hardware solution',
    ),
    _LearningSearchItem(
      id: 'hs-2',
      title: 'Charging Line · Redmi Note 12',
      meta: 'Xiaomi · 5 langkah',
      tag: 'TERBUKA',
      courseName: 'Teknik Solder & Penggantian Konektor',
      image: 'assets/images/course_soldering.png',
      group: _SearchGroup.hardwareSolution,
      filterCategory: _SearchFilter.hs,
      isLocked: false,
      keywords: 'charging cas xiaomi redmi hardware solution',
    ),

    // E-book
    _LearningSearchItem(
      id: 'eb-1',
      title: 'Skema Android Lengkap',
      meta: 'Hal. 12–20 cocok',
      tag: 'E-BOOK',
      courseName: 'Perpustakaan E-Book VBAT',
      image: 'assets/images/illustration_tech.png',
      group: _SearchGroup.ebook,
      filterCategory: _SearchFilter.android,
      keywords: 'ebook pdf skema jalur power android lengkap',
    ),
    _LearningSearchItem(
      id: 'eb-2',
      title: 'Panduan Troubleshooting iPhone',
      meta: 'Hal. 8–15 cocok',
      tag: 'E-BOOK',
      courseName: 'Perpustakaan E-Book VBAT',
      image: 'assets/images/PHOTO-2026-07-22-20-21-55.jpg',
      group: _SearchGroup.ebook,
      filterCategory: _SearchFilter.iphone,
      keywords: 'ebook pdf panduan troubleshooting iphone',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery;
    _searchController = TextEditingController(text: widget.initialQuery);
    _searchFocusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _searchFocusNode.removeListener(_handleFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<_LearningSearchItem> get _queryMatches {
    final List<String> terms = _query
        .trim()
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (terms.isEmpty) {
      return _catalog;
    }
    return _catalog.where((item) {
      final String hay = item.searchableText;
      return terms.every(hay.contains);
    }).toList();
  }

  List<_LearningSearchItem> _applyFilter(List<_LearningSearchItem> matches) {
    if (_selectedFilter == _SearchFilter.all) {
      return matches;
    }
    return matches
        .where((item) => item.filterCategory == _selectedFilter)
        .toList();
  }

  void _applyQuery(String value) {
    if (_searchController.text != value) {
      _searchController.value = TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      );
    }
    setState(() => _query = value);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedFilter = _SearchFilter.all;
    });
  }

  void _handleItemTap(_LearningSearchItem item) {
    switch (item.group) {
      case _SearchGroup.materi:
        context.push(
          '/video-player',
          extra: {
            'title': item.title,
            'courseName': item.courseName,
            'isPreview': false,
            'isFreeClass': item.filterCategory == _SearchFilter.free,
          },
        );
      case _SearchGroup.hardwareSolution:
        if (item.isLocked) {
          HardwareLockedSheet.show(
            context,
            prerequisiteTitle: 'Prasyarat: Baca 3 materi pertama',
            description:
                'Selesaikan materi pengantar jalur tegangan di ${item.courseName} untuk membuka panduan skema "${item.title}".',
            progressLabel: '1/3 selesai',
            progressRatio: 1 / 3,
            ctaLabel: 'Lanjutkan kelas terkait',
            onCta: () {
              context.push(
                '/video-player',
                extra: {
                  'title': '3.2 Membaca skema jalur power',
                  'courseName': item.courseName,
                  'isPreview': false,
                  'isFreeClass': false,
                },
              );
            },
          );
        } else {
          context.push('/hardware-solution');
        }
      case _SearchGroup.ebook:
        context.push('/ebooks');
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isCompact = !SirkuitBreakpoints.useNavRail(screenWidth);
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    final List<_LearningSearchItem> matches = _queryMatches;
    final List<_LearningSearchItem> visible = _applyFilter(matches);

    final int allCount = matches.length;
    final int androidCount = matches
        .where((i) => i.filterCategory == _SearchFilter.android)
        .length;
    final int iphoneCount = matches
        .where((i) => i.filterCategory == _SearchFilter.iphone)
        .length;
    final int freeCount = matches
        .where((i) => i.filterCategory == _SearchFilter.free)
        .length;
    final int hsCount = matches
        .where((i) => i.filterCategory == _SearchFilter.hs)
        .length;

    final List<_LearningSearchItem> materiItems = visible
        .where((i) => i.group == _SearchGroup.materi)
        .toList();
    final List<_LearningSearchItem> hsItems = visible
        .where((i) => i.group == _SearchGroup.hardwareSolution)
        .toList();
    final List<_LearningSearchItem> ebookItems = visible
        .where((i) => i.group == _SearchGroup.ebook)
        .toList();

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      bottomNavigationBar: isCompact
          ? VbatBottomNav(
              activeLogicalIndex: 2,
              tokens: tokens,
              onSelectLogicalIndex: (index) {
                SessionManager.currentTabIndex.value = index;
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  context.go('/main');
                }
              },
            )
          : null,
      body: Column(
        children: [
          _buildHeader(context, tokens),
          Expanded(
            child: SirkuitAdaptiveBody(
              maxWidth: 960,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 16 : 24,
                  14,
                  isCompact ? 16 : 24,
                  28,
                ),
                children: [
                  if (_query.trim().isEmpty) ...[
                    _buildQuickSuggestions(tokens),
                    const SizedBox(height: 14),
                  ],
                  _buildFilterRow(
                    tokens: tokens,
                    allCount: allCount,
                    androidCount: androidCount,
                    iphoneCount: iphoneCount,
                    freeCount: freeCount,
                    hsCount: hsCount,
                  ),
                  const SizedBox(height: 16),
                  if (visible.isEmpty)
                    SirkuitStateView(
                      icon: SirkuitIconName.search,
                      title: 'Materi tidak ditemukan',
                      description: _query.trim().isNotEmpty
                          ? 'Tidak ada hasil untuk "${_query.trim()}". Coba kata kunci lain atau reset filter.'
                          : 'Belum ada materi pada filter yang dipilih.',
                      actionLabel: 'Reset pencarian',
                      onAction: _clearSearch,
                      padding: const EdgeInsets.symmetric(vertical: 28),
                    )
                  else ...[
                    if (materiItems.isNotEmpty) ...[
                      _buildGroupSection(
                        title: 'Materi',
                        items: materiItems,
                        tokens: tokens,
                        largeText: largeText,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (hsItems.isNotEmpty) ...[
                      _buildGroupSection(
                        title: 'Hardware Solution',
                        items: hsItems,
                        tokens: tokens,
                        largeText: largeText,
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (ebookItems.isNotEmpty)
                      _buildGroupSection(
                        title: 'E-book',
                        items: ebookItems,
                        tokens: tokens,
                        largeText: largeText,
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, SirkuitColors tokens) {
    final bool isFocused = _searchFocusNode.hasFocus;
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(bottom: BorderSide(color: tokens.borderDefault)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Kembali',
                    child: InkWell(
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          context.go('/main');
                        }
                      },
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 22,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Cari materi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleLg(tokens.textPrimary)
                          .copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                constraints: const BoxConstraints(minHeight: 46),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  border: Border.all(
                    color: isFocused
                        ? tokens.actionPrimary
                        : tokens.borderInput,
                    width: isFocused ? 2 : 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    const SirkuitIcon(SirkuitIconName.search, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        autofocus: widget.initialQuery.isEmpty,
                        textInputAction: TextInputAction.search,
                        onChanged: (value) => setState(() => _query = value),
                        style: SirkuitTypography.bodyMd(
                          tokens.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 11,
                          ),
                          hintText: 'Cari materi di semua kelas',
                          hintStyle: SirkuitTypography.bodyMd(
                            tokens.textTertiary,
                          ),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      Semantics(
                        button: true,
                        label: 'Hapus pencarian',
                        child: InkWell(
                          onTap: _clearSearch,
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSuggestions(SirkuitColors tokens) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pencarian populer',
          style: SirkuitTypography.labelSm(tokens.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _popularQueries.map((keyword) {
            return InkWell(
              onTap: () => _applyQuery(keyword),
              borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                  border: Border.all(color: tokens.borderDefault),
                ),
                child: Text(
                  keyword,
                  style: SirkuitTypography.labelSm(
                    tokens.textSecondary,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildFilterRow({
    required SirkuitColors tokens,
    required int allCount,
    required int androidCount,
    required int iphoneCount,
    required int freeCount,
    required int hsCount,
  }) {
    final List<({_SearchFilter filter, String label})> chips = [
      (filter: _SearchFilter.all, label: 'Semua $allCount'),
      (filter: _SearchFilter.android, label: 'Android $androidCount'),
      (filter: _SearchFilter.iphone, label: 'iPhone $iphoneCount'),
      (filter: _SearchFilter.free, label: 'Free $freeCount'),
      (filter: _SearchFilter.hs, label: 'HS $hsCount'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (int i = 0; i < chips.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            _buildFilterChip(
              label: chips[i].label,
              active: _selectedFilter == chips[i].filter,
              tokens: tokens,
              onTap: () => setState(() => _selectedFilter = chips[i].filter),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool active,
    required SirkuitColors tokens,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? tokens.bgBrandSubtle : tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
          border: active
              ? Border.all(color: tokens.actionPrimary.withValues(alpha: 0.25))
              : Border.all(color: tokens.borderDefault),
        ),
        child: Text(
          label,
          style: SirkuitTypography.labelSm(
            active ? tokens.textBrand : tokens.textSecondary,
          ).copyWith(fontWeight: active ? FontWeight.w700 : FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildGroupSection({
    required String title,
    required List<_LearningSearchItem> items,
    required SirkuitColors tokens,
    required bool largeText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: SirkuitTypography.titleSm(
                  tokens.textPrimary,
                ).copyWith(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${items.length} hasil',
              style: SirkuitTypography.bodySm(tokens.textTertiary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.borderDefault),
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0) Divider(height: 1, color: tokens.borderDefault),
                _buildResultRow(
                  item: items[i],
                  tokens: tokens,
                  largeText: largeText,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultRow({
    required _LearningSearchItem item,
    required SirkuitColors tokens,
    required bool largeText,
  }) {
    final bool isFreeTag = item.tag == 'GRATIS';
    return InkWell(
      onTap: () => _handleItemTap(item),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
              child: SizedBox(
                width: 64,
                height: 40,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(item.image, fit: BoxFit.cover),
                    if (item.isLocked)
                      Container(
                        color: const Color(0x8C050812),
                        alignment: Alignment.center,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFFFFF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_rounded,
                            size: 13,
                            color: Color(0xFF0F1729),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: largeText ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: SirkuitTypography.titleSm(
                      tokens.textPrimary,
                    ).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (item.isLocked)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F1729),
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r4,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.lock_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Terkunci',
                                style: SirkuitTypography.labelSm(Colors.white)
                                    .copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isFreeTag
                                ? tokens.bgMuted
                                : tokens.bgBrandSubtle,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r4,
                            ),
                          ),
                          child: Text(
                            item.tag,
                            style:
                                SirkuitTypography.labelSm(
                                  isFreeTag
                                      ? tokens.textSuccess
                                      : tokens.textBrand,
                                ).copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      Text(
                        item.meta,
                        style: SirkuitTypography.bodySm(
                          tokens.textTertiary,
                        ).copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: tokens.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
