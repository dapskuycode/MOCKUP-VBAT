import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/vbat_navigation.dart';

/// Halaman `02d Free Course · kategori · Compact` (Figma `113:6174`).
class FreeCoursePage extends StatefulWidget {
  const FreeCoursePage({super.key});

  @override
  State<FreeCoursePage> createState() => _FreeCoursePageState();
}

class _FreeCategoryItem {
  final String id;
  final String label;
  final String countLabel;
  final SirkuitIconName icon;

  const _FreeCategoryItem({
    required this.id,
    required this.label,
    required this.countLabel,
    required this.icon,
  });
}

class _FreeCourseItem {
  final String id;
  final String title;
  final String categoryId;
  final String categoryLabel;
  final int materialCount;
  final String duration;
  final String image;
  final String viewsLabel;

  const _FreeCourseItem({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.categoryLabel,
    required this.materialCount,
    required this.duration,
    required this.image,
    required this.viewsLabel,
  });
}

class _QuickTipItem {
  final String id;
  final String title;
  final String duration;
  final String categoryId;
  final String image;

  const _QuickTipItem({
    required this.id,
    required this.title,
    required this.duration,
    required this.categoryId,
    required this.image,
  });
}

class _FreeCoursePageState extends State<FreeCoursePage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategoryId;
  bool _showAllCourses = false;

  static const List<_FreeCategoryItem> _categories = [
    _FreeCategoryItem(
      id: 'dasar',
      label: 'Dasar servis',
      countLabel: '8 kelas',
      icon: SirkuitIconName.tools,
    ),
    _FreeCategoryItem(
      id: 'skema',
      label: 'Skema',
      countLabel: '5 kelas',
      icon: SirkuitIconName.chip,
    ),
    _FreeCategoryItem(
      id: 'lcd',
      label: 'LCD & layar',
      countLabel: '6 kelas',
      icon: SirkuitIconName.lcd,
    ),
    _FreeCategoryItem(
      id: 'baterai',
      label: 'Baterai',
      countLabel: '4 kelas',
      icon: SirkuitIconName.battery,
    ),
    _FreeCategoryItem(
      id: 'konektor',
      label: 'Konektor',
      countLabel: '3 kelas',
      icon: SirkuitIconName.connector,
    ),
    _FreeCategoryItem(
      id: 'software',
      label: 'Software',
      countLabel: '5 kelas',
      icon: SirkuitIconName.gear,
    ),
    _FreeCategoryItem(
      id: 'tips',
      label: 'Tips cepat',
      countLabel: '20 video',
      icon: SirkuitIconName.clock,
    ),
    _FreeCategoryItem(
      id: 'bisnis',
      label: 'Bisnis konter',
      countLabel: '3 kelas',
      icon: SirkuitIconName.briefcase,
    ),
  ];

  static const List<_FreeCourseItem> _courses = [
    _FreeCourseItem(
      id: 'fc-1',
      title: 'Dasar Multimeter untuk Teknisi Pemula',
      categoryId: 'dasar',
      categoryLabel: 'Umum',
      materialCount: 6,
      duration: '48:00',
      image: 'assets/images/course_1.png',
      viewsLabel: '12,5 rb',
    ),
    _FreeCourseItem(
      id: 'fc-2',
      title: 'Kenali Komponen Board iPhone',
      categoryId: 'skema',
      categoryLabel: 'Kelas iPhone',
      materialCount: 5,
      duration: '39:00',
      image: 'assets/images/course_soldering.png',
      viewsLabel: '9,8 rb',
    ),
    _FreeCourseItem(
      id: 'fc-3',
      title: 'Bongkar Pasang HP Android dengan Aman',
      categoryId: 'dasar',
      categoryLabel: 'Dasar servis',
      materialCount: 7,
      duration: '44:00',
      image: 'assets/images/PHOTO-2026-07-22-20-20-24.jpg',
      viewsLabel: '7,1 rb',
    ),
    _FreeCourseItem(
      id: 'fc-4',
      title: 'Ganti LCD & Kalibrasi Touch Screen',
      categoryId: 'lcd',
      categoryLabel: 'LCD & layar',
      materialCount: 4,
      duration: '32:00',
      image: 'assets/images/product_lcd.png',
      viewsLabel: '6,4 rb',
    ),
    _FreeCourseItem(
      id: 'fc-5',
      title: 'Diagnosa Kesehatan Baterai & Jalur VBAT',
      categoryId: 'baterai',
      categoryLabel: 'Baterai',
      materialCount: 4,
      duration: '28:00',
      image: 'assets/images/product_battery.png',
      viewsLabel: '5,9 rb',
    ),
    _FreeCourseItem(
      id: 'fc-6',
      title: 'Solder Konektor Charging Type-C Rapi',
      categoryId: 'konektor',
      categoryLabel: 'Konektor',
      materialCount: 3,
      duration: '24:00',
      image: 'assets/images/illustration_tech.png',
      viewsLabel: '4,8 rb',
    ),
    _FreeCourseItem(
      id: 'fc-7',
      title: 'Flashing & Backup Data Firmware Aman',
      categoryId: 'software',
      categoryLabel: 'Software',
      materialCount: 5,
      duration: '36:00',
      image: 'assets/images/course_1.png',
      viewsLabel: '5,2 rb',
    ),
    _FreeCourseItem(
      id: 'fc-8',
      title: 'Manajemen Stok Sparepart Konter Pemula',
      categoryId: 'bisnis',
      categoryLabel: 'Bisnis konter',
      materialCount: 3,
      duration: '26:00',
      image: 'assets/images/PHOTO-2026-07-22-20-21-55.jpg',
      viewsLabel: '4,1 rb',
    ),
  ];

  static const List<_QuickTipItem> _quickTips = [
    _QuickTipItem(
      id: 'qt-1',
      title: 'Cek short pakai multimeter',
      duration: '0:58',
      categoryId: 'dasar',
      image: 'assets/images/course_1.png',
    ),
    _QuickTipItem(
      id: 'qt-2',
      title: 'Baterai drop? Cek ini dulu',
      duration: '0:45',
      categoryId: 'baterai',
      image: 'assets/images/product_battery.png',
    ),
    _QuickTipItem(
      id: 'qt-3',
      title: 'Lepas LCD tanpa retak',
      duration: '1:00',
      categoryId: 'lcd',
      image: 'assets/images/product_lcd.png',
    ),
    _QuickTipItem(
      id: 'qt-4',
      title: 'Bersihkan konektor',
      duration: '0:52',
      categoryId: 'konektor',
      image: 'assets/images/course_soldering.png',
    ),
  ];

  static const List<_FreeCourseItem> _popularCourses = [
    _FreeCourseItem(
      id: 'pop-1',
      title: 'Dasar Multimeter untuk Teknisi Pemula',
      categoryId: 'dasar',
      categoryLabel: 'Umum',
      materialCount: 6,
      duration: '48:00',
      image: 'assets/images/course_1.png',
      viewsLabel: '12,5 rb',
    ),
    _FreeCourseItem(
      id: 'pop-2',
      title: 'Membaca Skema HP dari Nol',
      categoryId: 'skema',
      categoryLabel: 'Skema',
      materialCount: 5,
      duration: '42:00',
      image: 'assets/images/course_soldering.png',
      viewsLabel: '9,8 rb',
    ),
    _FreeCourseItem(
      id: 'pop-3',
      title: 'Bongkar Pasang HP Android dengan Aman',
      categoryId: 'dasar',
      categoryLabel: 'Dasar servis',
      materialCount: 7,
      duration: '44:00',
      image: 'assets/images/PHOTO-2026-07-22-20-20-24.jpg',
      viewsLabel: '7,1 rb',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_FreeCourseItem> get _filteredCourses {
    final String q = _query.trim().toLowerCase();
    return _courses.where((c) {
      final bool matchesCategory =
          _selectedCategoryId == null ||
          _selectedCategoryId == 'tips' ||
          c.categoryId == _selectedCategoryId;
      final bool matchesQuery =
          q.isEmpty ||
          c.title.toLowerCase().contains(q) ||
          c.categoryLabel.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  List<_QuickTipItem> get _filteredQuickTips {
    final String q = _query.trim().toLowerCase();
    return _quickTips.where((tip) {
      final bool matchesCategory =
          _selectedCategoryId == null ||
          _selectedCategoryId == 'tips' ||
          tip.categoryId == _selectedCategoryId;
      final bool matchesQuery =
          q.isEmpty || tip.title.toLowerCase().contains(q);
      return matchesCategory && matchesQuery;
    }).toList();
  }

  List<_FreeCourseItem> get _filteredPopular {
    final String q = _query.trim().toLowerCase();
    return _popularCourses.where((c) {
      final bool matchesQuery =
          q.isEmpty ||
          c.title.toLowerCase().contains(q) ||
          c.categoryLabel.toLowerCase().contains(q);
      return matchesQuery;
    }).toList();
  }

  void _openVideoPreview({
    required String title,
    required String courseName,
  }) {
    context.push(
      '/video-player',
      extra: {
        'title': title,
        'courseName': courseName,
        'isPreview': false,
        'isFreeClass': true,
      },
    );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategoryId = null;
      _showAllCourses = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isCompact = !SirkuitBreakpoints.useNavRail(screenWidth);
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    final filteredCourses = _filteredCourses;
    final visibleCourses =
        (_showAllCourses || _selectedCategoryId != null || _query.isNotEmpty)
        ? filteredCourses
        : filteredCourses.take(2).toList();
    final filteredTips = _filteredQuickTips;
    final filteredPopular = _filteredPopular;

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
              padding: EdgeInsets.zero,
              child: ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  SirkuitSpacing.s16,
                  SirkuitSpacing.s16,
                  SirkuitSpacing.s16,
                  isCompact ? 32 : 48,
                ),
                children: [
                  _buildSectionHeader(
                    tokens,
                    title: 'Kategori',
                    actionLabel: 'Semua ›',
                    onAction: () => setState(() => _selectedCategoryId = null),
                  ),
                  const SizedBox(height: 12),
                  _buildCategoryGrid(tokens, isDark, screenWidth),
                  const SizedBox(height: 20),
                  _buildSectionHeader(
                    tokens,
                    title: _selectedCategoryId == null
                        ? 'Terbaru'
                        : 'Terbaru · ${_categories.firstWhere((c) => c.id == _selectedCategoryId).label}',
                    actionLabel: _showAllCourses
                        ? 'Ringkas ›'
                        : 'Lihat semua ›',
                    onAction: () =>
                        setState(() => _showAllCourses = !_showAllCourses),
                  ),
                  const SizedBox(height: 12),
                  if (visibleCourses.isEmpty)
                    _buildEmptyFilterNotice(tokens)
                  else
                    _buildCourseGrid(
                      tokens,
                      isDark,
                      visibleCourses,
                      screenWidth,
                    ),
                  if (filteredTips.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _buildSectionHeader(
                      tokens,
                      title: 'Tips cepat · 1 menit',
                      actionLabel: 'Semua ›',
                      onAction: () =>
                          setState(() => _selectedCategoryId = 'tips'),
                    ),
                    const SizedBox(height: 12),
                    _buildQuickTipsList(tokens, filteredTips, largeText),
                  ],
                  const SizedBox(height: 20),
                  _buildQuickQuizBanner(tokens, isDark),
                  if (filteredPopular.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'Paling banyak ditonton',
                      style: SirkuitTypography.titleSm(tokens.textPrimary)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    _buildPopularList(tokens, isDark, filteredPopular),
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
    final bool isDark = ThemeManager.isDark(context);
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: isDark
            ? Border(bottom: BorderSide(color: tokens.borderDefault))
            : null,
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          context.go('/main');
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 24,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'Free Course',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleLg(tokens.textPrimary)
                          .copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                constraints: const BoxConstraints(minHeight: 46),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  border: Border.all(color: tokens.borderInput),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    const SirkuitIcon(SirkuitIconName.search, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        onChanged: (value) => setState(() => _query = value),
                        style: SirkuitTypography.bodyMd(tokens.textPrimary),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          hintText: 'Cari di Free Course',
                          hintStyle: SirkuitTypography.bodyMd(
                            tokens.textTertiary,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 11,
                          ),
                        ),
                      ),
                    ),
                    if (_query.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchController.clear();
                          setState(() => _query = '');
                        },
                        child: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: tokens.textTertiary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(
    SirkuitColors tokens, {
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SirkuitTypography.titleSm(tokens.textPrimary).copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onAction,
          child: Text(
            actionLabel,
            style: SirkuitTypography.labelMd(tokens.textBrand).copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryGrid(
    SirkuitColors tokens,
    bool isDark,
    double screenWidth,
  ) {
    final int cols = screenWidth >= SirkuitBreakpoints.mediumMax ? 8 : 4;
    final rows = <List<_FreeCategoryItem>>[];
    for (int i = 0; i < _categories.length; i += cols) {
      rows.add(
        _categories.sublist(i, (i + cols).clamp(0, _categories.length)),
      );
    }

    return Column(
      children: [
        for (int r = 0; r < rows.length; r++) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int c = 0; c < cols; c++)
                Expanded(
                  child: c < rows[r].length
                      ? _buildCategoryTile(tokens, isDark, rows[r][c])
                      : const SizedBox.shrink(),
                ),
            ],
          ),
          if (r < rows.length - 1) const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _buildCategoryTile(
    SirkuitColors tokens,
    bool isDark,
    _FreeCategoryItem cat,
  ) {
    final bool isSelected = _selectedCategoryId == cat.id;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() {
          _selectedCategoryId = isSelected ? null : cat.id;
        }),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: isSelected ? tokens.bgBrandSubtle : tokens.bgSurface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? tokens.actionPrimary
                        : (isDark
                              ? tokens.borderDefault
                              : Colors.transparent),
                    width: isSelected ? 1.5 : 1,
                  ),
                ),
                alignment: Alignment.center,
                child: SirkuitIcon(cat.icon, size: 28),
              ),
              const SizedBox(height: 6),
              Text(
                cat.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.labelSm(tokens.textPrimary).copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                cat.countLabel,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.bodySm(tokens.textTertiary).copyWith(
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCourseGrid(
    SirkuitColors tokens,
    bool isDark,
    List<_FreeCourseItem> courses,
    double screenWidth,
  ) {
    final int cols = SirkuitBreakpoints.courseColumns(screenWidth);
    final rows = <List<_FreeCourseItem>>[];
    for (int i = 0; i < courses.length; i += cols) {
      rows.add(courses.sublist(i, (i + cols).clamp(0, courses.length)));
    }

    return Column(
      children: [
        for (int r = 0; r < rows.length; r++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int c = 0; c < cols; c++) ...[
                  if (c > 0) const SizedBox(width: 12),
                  Expanded(
                    child: c < rows[r].length
                        ? _buildFreeCourseCard(tokens, isDark, rows[r][c])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
          if (r < rows.length - 1) const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _buildFreeCourseCard(
    SirkuitColors tokens,
    bool isDark,
    _FreeCourseItem course,
  ) {
    return Material(
      color: tokens.bgSurface,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: InkWell(
        onTap: () => _openVideoPreview(
          title: course.title,
          courseName: course.categoryLabel,
        ),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: isDark ? Border.all(color: tokens.borderDefault) : null,
            boxShadow: SirkuitShadows.card(isDark),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 185 / 116,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      course.image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Container(color: tokens.bgMuted),
                    ),
                    Container(color: const Color(0x2E000000)),
                    Center(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Color(0xFF0F141C),
                          size: 22,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(5, 3, 7, 3),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SirkuitIcon(SirkuitIconName.course, size: 14),
                            const SizedBox(width: 4),
                            Text(
                              'Kelas · Gratis',
                              style: SirkuitTypography.labelSm(
                                tokens.textSuccess,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xC714161A),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          course.duration,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 36),
                        child: Text(
                          course.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.bodySm(tokens.textPrimary)
                              .copyWith(fontSize: 13, height: 18 / 13),
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Spacer(),
                      Text(
                        '${course.categoryLabel} · ${course.materialCount} materi',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.bodySm(
                          tokens.textSecondary,
                        ).copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuickTipsList(
    SirkuitColors tokens,
    List<_QuickTipItem> tips,
    bool largeText,
  ) {
    return SizedBox(
      height: largeText ? 250 : 226,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: tips.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final tip = tips[index];
          return GestureDetector(
            onTap: () => _openVideoPreview(
              title: tip.title,
              courseName: 'Tips cepat · 1 menit',
            ),
            child: SizedBox(
              width: 116,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 116,
                    height: 180,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            tip.image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                Container(color: tokens.bgMuted),
                          ),
                          Positioned(
                            left: 0,
                            right: 0,
                            bottom: 0,
                            height: 70,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0x00000000),
                                    Color(0xB3000000),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            left: 8,
                            bottom: 8,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x8C000000),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.play_arrow_rounded,
                                    color: Colors.white,
                                    size: 11,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    tip.duration,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Expanded(
                    child: Text(
                      tip.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.labelMd(
                        tokens.textPrimary,
                      ).copyWith(fontSize: 12, height: 1.25),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildQuickQuizBanner(SirkuitColors tokens, bool isDark) {
    return Container(
      constraints: const BoxConstraints(minHeight: 80),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.bgBrandSubtle,
        borderRadius: BorderRadius.circular(14),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: const SirkuitIcon(SirkuitIconName.quiz, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Kuis kilat hari ini',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.labelLg(tokens.textPrimary).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '5 soal · 2 menit · skema power',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.bodySm(tokens.textSecondary)
                      .copyWith(fontSize: 11),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Material(
            color: tokens.actionPrimary,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              onTap: () => context.push('/quiz'),
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 8,
                ),
                child: Text(
                  'Mulai',
                  style: SirkuitTypography.labelMd(tokens.actionOnPrimary)
                      .copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularList(
    SirkuitColors tokens,
    bool isDark,
    List<_FreeCourseItem> items,
  ) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
        boxShadow: SirkuitShadows.card(isDark),
      ),
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _openVideoPreview(
                title: items[i].title,
                courseName: items[i].categoryLabel,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 22,
                      child: Text(
                        '${i + 1}',
                        textAlign: TextAlign.center,
                        style: SirkuitTypography.titleLg(tokens.textBrand)
                            .copyWith(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.asset(
                        items[i].image,
                        width: 80,
                        height: 50,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 80,
                          height: 50,
                          color: tokens.bgMuted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            items[i].title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SirkuitTypography.labelLg(tokens.textPrimary)
                                .copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${items[i].categoryLabel} · ${items[i].viewsLabel} ditonton',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ).copyWith(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (i < items.length - 1) const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildEmptyFilterNotice(SirkuitColors tokens) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        children: [
          Text(
            'Tidak ada materi gratis yang cocok dengan filter saat ini.',
            textAlign: TextAlign.center,
            style: SirkuitTypography.bodyMd(tokens.textSecondary),
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _resetFilters,
            child: const Text('Reset filter'),
          ),
        ],
      ),
    );
  }
}
