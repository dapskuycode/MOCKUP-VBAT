import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/core/widgets/vbat_navigation.dart';
import 'package:vbat_ponsel/features/belajar/presentation/widgets/course_widgets.dart';

/// Halaman `02d Free Course · kategori · Compact` (Figma `113:6174`).
class FreeCoursePage extends StatefulWidget {
  final ApiClient? api;

  const FreeCoursePage({super.key, this.api});

  @override
  State<FreeCoursePage> createState() => _FreeCoursePageState();
}

class _FreeCourseItem {
  final String id;
  final String title;
  final String category;
  final int materialCount;
  final String duration;
  final String image;
  final int? firstMaterialId;

  const _FreeCourseItem({
    required this.id,
    required this.title,
    required this.category,
    required this.materialCount,
    required this.duration,
    required this.image,
    required this.firstMaterialId,
  });

  factory _FreeCourseItem.fromJson(Map json) {
    final minutes = ((int.tryParse('${json['duration_seconds']}') ?? 0) / 60)
        .ceil();
    return _FreeCourseItem(
      id: '${json['id']}',
      title: '${json['title'] ?? ''}'.trim(),
      category: '${json['category'] ?? 'Umum'}',
      materialCount: int.tryParse('${json['materials_count']}') ?? 0,
      duration: minutes > 0 ? '$minutes mnt' : '',
      image: resolveMediaUrl(json['thumbnail_url']),
      firstMaterialId: int.tryParse('${json['first_material_id']}'),
    );
  }
}

class _FreeCoursePageState extends State<FreeCoursePage> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _selectedCategory;
  bool _showAllCourses = false;
  bool _loading = true;
  bool _failed = false;
  List<_FreeCourseItem> _courses = const [];

  @override
  void initState() {
    super.initState();
    _loadFreeCourses();
  }

  Future<void> _loadFreeCourses() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    List<_FreeCourseItem>? courses;
    try {
      final api = widget.api ?? ApiClient(dio: Dio());
      // shortcut: the first 100 free classes, add paging when there are more.
      final res = await api.get(
        '/courses/free-class',
        queryParameters: {'per_page': 100},
      );
      courses = [
        for (final row in (res.data['data'] as List).whereType<Map>())
          _FreeCourseItem.fromJson(row),
      ];
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _courses = courses ?? const [];
      _failed = courses == null;
      _loading = false;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_FreeCourseItem> get _filteredCourses {
    final String q = _query.trim().toLowerCase();
    return _courses.where((c) {
      final bool matchesCategory =
          _selectedCategory == null || c.category == _selectedCategory;
      return matchesCategory && c.title.toLowerCase().contains(q);
    }).toList();
  }

  /// The class page opens the first material whatever its type is.
  void _openCourse(_FreeCourseItem course) {
    final material = course.firstMaterialId;
    context.push(
      material == null
          ? '/courses/${course.id}'
          : '/courses/${course.id}?materialId=$material',
    );
  }

  void _resetFilters() {
    _searchController.clear();
    setState(() {
      _query = '';
      _selectedCategory = null;
      _showAllCourses = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isCompact = !SirkuitBreakpoints.useNavRail(screenWidth);

    final filteredCourses = _filteredCourses;
    final bool filtering = _selectedCategory != null || _query.isNotEmpty;
    final visibleCourses = _showAllCourses || filtering
        ? filteredCourses
        : filteredCourses.take(2).toList();
    final categories = {for (final c in _courses) c.category};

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
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 40),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_failed)
                    SirkuitStatePresets.serverError(onRetry: _loadFreeCourses)
                  else if (_courses.isEmpty)
                    const SirkuitStateView(
                      icon: SirkuitIconName.course,
                      title: 'Belum ada kelas gratis',
                      description: 'Kelas gratis baru akan muncul di sini.',
                    )
                  else ...[
                    if (categories.length > 1) ...[
                      _buildSectionHeader(
                        tokens,
                        title: 'Kategori',
                        actionLabel: 'Semua ›',
                        onAction: () =>
                            setState(() => _selectedCategory = null),
                      ),
                      const SizedBox(height: 12),
                      _buildCategoryGrid(
                        tokens,
                        isDark,
                        screenWidth,
                        categories.toList(),
                      ),
                      const SizedBox(height: 20),
                    ],
                    _buildSectionHeader(
                      tokens,
                      title: _selectedCategory == null
                          ? 'Terbaru'
                          : 'Terbaru · $_selectedCategory',
                      actionLabel: filtering || filteredCourses.length <= 2
                          ? ''
                          : _showAllCourses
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
    List<String> categories,
  ) {
    final int cols = screenWidth >= SirkuitBreakpoints.mediumMax ? 8 : 4;
    final rows = <List<String>>[];
    for (int i = 0; i < categories.length; i += cols) {
      rows.add(categories.sublist(i, (i + cols).clamp(0, categories.length)));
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
    String category,
  ) {
    final bool isSelected = _selectedCategory == category;
    final int count = _courses.where((c) => c.category == category).length;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() {
          _selectedCategory = isSelected ? null : category;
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
                child: SirkuitIcon(
                  switch (category) {
                    'Android' || 'iPhone' => SirkuitIconName.phone,
                    'Hardware Solution' => SirkuitIconName.chip,
                    _ => SirkuitIconName.course,
                  },
                  size: 28,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                category,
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
                '$count kelas',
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
        onTap: () => _openCourse(course),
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
                    CourseThumbnail(url: course.image),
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
                    if (course.duration.isNotEmpty) Positioned(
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
                        '${course.category} · ${course.materialCount} materi',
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
