import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/session_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../domain/entities/course_entity.dart';
import '../../domain/repositories/course_repository.dart';
import '../bloc/course_cubit.dart';
import '../bloc/course_state.dart';
import '../widgets/course_widgets.dart';

class LearningPage extends StatefulWidget {
  final CourseRepository? repository;
  final String initialScope;
  final bool showAppBar;
  const LearningPage({
    super.key,
    this.repository,
    this.initialScope = 'mine',
    this.showAppBar = false,
  });

  @override
  State<LearningPage> createState() => _LearningPageState();
}

class _LearningPageState extends State<LearningPage> {
  late final CourseCubit _cubit;
  String _scope = 'mine';
  String _catalogFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _scope = widget.initialScope;
    _cubit = CourseCubit(
      repository: widget.repository ?? defaultCourseRepository(),
    );
    _cubit.fetchCourses(scope: _scope);
    ThemeManager.themeModeNotifier.addListener(_themeChanged);
  }

  void _themeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_themeChanged);
    _cubit.close();
    super.dispose();
  }

  void _selectScope(String nextScope) {
    setState(() {
      _scope = nextScope;
      _catalogFilter = 'Semua';
    });
    _cubit.fetchCourses(scope: _scope);
  }

  List<CourseEntity> _applyCatalogFilter(List<CourseEntity> courses) {
    if (_scope != 'catalog' || _catalogFilter == 'Semua') return courses;
    return courses.where((c) {
      final type = c.type.toLowerCase();
      final title = c.title.toLowerCase();
      switch (_catalogFilter) {
        case 'Android':
          return type.contains('android') || title.contains('android');
        case 'iPhone':
          return type.contains('iphone') ||
              type.contains('ios') ||
              title.contains('iphone');
        case 'Bundling':
          return type.contains('bundl') ||
              type.contains('paket') ||
              title.contains('bundl');
        case 'E-book':
          return type.contains('ebook') ||
              type.contains('e-book') ||
              type.contains('pdf') ||
              title.contains('e-book');
        default:
          return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final SirkuitColors tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final bool isTabletWide =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax;
    final double topInset =
        widget.showAppBar ? 0.0 : MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: widget.showAppBar ? AppBar(title: const Text('Kelas Saya')) : null,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isTabletWide)
                _buildTabletHeader(context, tokens, isDark, topInset: topInset)
              else
                _buildPhoneHeader(context, tokens, isDark, topInset: topInset),
            Expanded(
              child: BlocBuilder<CourseCubit, CourseState>(
                bloc: _cubit,
                builder: (context, state) {
                  final request = courseRequestState(context, state, _cubit);
                  if (request != null) return request;
                  if (state is! CourseLoaded) return const SizedBox.shrink();
                  final result = state.result;
                  if (result.courses.isEmpty && result.page > 1) {
                    return CourseNotice(
                      message: 'Halaman ini tidak memiliki kelas.',
                      button: 'Kembali ke halaman pertama',
                      onPressed: () => _cubit.fetchCourses(scope: _scope),
                    );
                  }
                  if (result.courses.isEmpty) {
                    if (_scope != 'mine') {
                      return Column(
                        children: [
                          Padding(
                            padding: EdgeInsets.fromLTRB(
                              isTabletWide ? 32 : 16,
                              12,
                              isTabletWide ? 32 : 16,
                              0,
                            ),
                            child: _buildScopeRow(tokens),
                          ),
                          Expanded(
                            child: CourseNotice(
                              message: 'Belum ada kelas yang diterbitkan.',
                              button: 'Muat ulang',
                              onPressed: _cubit.retry,
                            ),
                          ),
                        ],
                      );
                    }
                    return _buildNewUserBelajarView(
                      context,
                      tokens,
                      isDark,
                      isTabletWide,
                    );
                  }

                  final filteredCourses = _applyCatalogFilter(result.courses);
                  final CourseEntity activeCourse = result.courses.firstWhere(
                    (c) => c.access.hasAccess,
                    orElse: () => result.courses.first,
                  );

                  return RefreshIndicator(
                    onRefresh: _cubit.retry,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final int columns = SirkuitBreakpoints.courseColumns(
                          constraints.maxWidth,
                        );
                        final double hPad = isTabletWide ? 32 : 16;
                        final double gap = isTabletWide ? 16 : 13;
                        final rows = <List<CourseEntity>>[];
                        for (int i = 0; i < filteredCourses.length; i += columns) {
                          rows.add(
                            filteredCourses.sublist(
                              i,
                              (i + columns).clamp(0, filteredCourses.length),
                            ),
                          );
                        }

                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 96),
                          children: [
                            if (_scope == 'mine') ...[
                              _buildProgressDashboardCard(
                                context,
                                tokens,
                                isDark,
                                isTabletWide,
                                activeCourse,
                                result.courses.length,
                              ),
                              const SizedBox(height: 18),
                            ],
                            _buildScopeRow(tokens),
                            if (_scope == 'catalog') ...[
                              const SizedBox(height: 12),
                              _buildCatalogFilterChips(tokens),
                              const SizedBox(height: 12),
                              _buildPackagePromoBanner(tokens, isDark),
                            ],
                            const SizedBox(height: 14),
                            if (filteredCourses.isEmpty && _scope == 'catalog')
                              _buildCatalogFilterEmptyCard(tokens, isDark)
                            else
                              for (int r = 0; r < rows.length; r++) ...[
                                IntrinsicHeight(
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (int c = 0; c < columns; c++) ...[
                                        if (c > 0) SizedBox(width: gap),
                                        Expanded(
                                          child: c < rows[r].length
                                              ? _SirkuitCourseCard(
                                                  course: rows[r][c],
                                                  tokens: tokens,
                                                  isDark: isDark,
                                                  isTablet: isTabletWide,
                                                  onTap: () => context.push(
                                                    '/courses/${rows[r][c].id}',
                                                  ),
                                                )
                                              : const SizedBox.shrink(),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (r < rows.length - 1) SizedBox(height: gap),
                              ],
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: SirkuitSpacing.s12,
                              runSpacing: SirkuitSpacing.s8,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                TextButton(
                                  onPressed: result.page > 1
                                      ? () => _cubit.fetchCourses(
                                          scope: _scope,
                                          page: result.page - 1,
                                        )
                                      : null,
                                  child: const Text('Sebelumnya'),
                                ),
                                Text(
                                  '${result.page} / ${result.lastPage}',
                                  style: SirkuitTypography.labelMd(
                                    tokens.textSecondary,
                                  ),
                                ),
                                TextButton(
                                  onPressed: result.page < result.lastPage
                                      ? () => _cubit.fetchCourses(
                                          scope: _scope,
                                          page: result.page + 1,
                                        )
                                      : null,
                                  child: const Text('Berikutnya'),
                                ),
                              ],
                            ),
                            if (_scope == 'mine') ...[
                              const SizedBox(height: 18),
                              _buildEbookShelfCard(tokens, isDark),
                              const SizedBox(height: 18),
                              _buildCategoryRail(tokens, isDark),
                            ],
                          ],
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  // 02f Belajar · pengguna baru (belum punya kelas) · Figma `114:6277`
  Widget _buildNewUserBelajarView(
    BuildContext context,
    SirkuitColors tokens,
    bool isDark,
    bool isTabletWide,
  ) {
    final String rawName = SessionManager.userName.trim();
    final String displayName = rawName.isNotEmpty ? rawName : 'Siswa VBAT';
    final double hPad = isTabletWide ? 32 : 16;
    final double gap = isTabletWide ? 16 : 13;

    final List<Widget> starterCards = [
      _NewUserCourseCard(
        title: 'Kelas Android',
        subtitle: '30 materi · mulai Rp800rb',
        tileBg: isDark ? const Color(0x290EA5E9) : const Color(0xFFE0F2FE),
        circleAccent: const Color(0xFFBAE6FD),
        iconWidget: const SirkuitIcon(SirkuitIconName.phone, size: 46),
        tokens: tokens,
        isDark: isDark,
        isTablet: isTabletWide,
        onTap: () => _selectScope('catalog'),
      ),
      _NewUserCourseCard(
        title: 'Kelas iPhone',
        subtitle: '24 materi · mulai Rp2jt',
        tileBg: isDark ? const Color(0x2E4A84D4) : const Color(0xFFEEF4FC),
        circleAccent:
            isDark ? const Color(0xFFADC8EE) : const Color(0xFFD6E4F8),
        iconWidget: Container(
          width: isTabletWide ? 64 : 58,
          height: isTabletWide ? 64 : 58,
          decoration: const BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x1F000000),
                blurRadius: 8,
                offset: Offset(0, 3),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Image.asset(
            'assets/images/apple_logo.png',
            width: isTabletWide ? 42 : 38,
            height: isTabletWide ? 42 : 38,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.phone_iphone_rounded,
              size: 32,
              color: Color(0xFF0F172A),
            ),
          ),
        ),
        tokens: tokens,
        isDark: isDark,
        isTablet: isTabletWide,
        onTap: () => _selectScope('catalog'),
      ),
      _NewUserCourseCard(
        title: 'Free Course',
        subtitle: 'Gratis · 8 kategori',
        tileBg: isDark ? const Color(0x2910B981) : const Color(0xFFE6F9F1),
        circleAccent: const Color(0xFFA7F3D0),
        iconWidget: const SirkuitIcon(SirkuitIconName.gradcap, size: 46),
        tokens: tokens,
        isDark: isDark,
        isTablet: isTabletWide,
        onTap: () => context.push('/free-course'),
      ),
      _NewUserCourseCard(
        title: 'Hardware Solution',
        lockedNotice: 'Selesaikan Kelas Android atau iPhone dulu',
        tileBg: isDark ? const Color(0x29F59E0B) : const Color(0xFFFEF5DC),
        circleAccent: const Color(0xFFFDE68A),
        iconWidget: const SirkuitIcon(SirkuitIconName.rocket, size: 48),
        isLocked: true,
        tokens: tokens,
        isDark: isDark,
        isTablet: isTabletWide,
        onTap: () => _showHardwareLockedSheet(tokens),
      ),
    ];

    final int cols =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax
            ? 4
            : 2;
    final rows = <List<Widget>>[];
    for (int i = 0; i < starterCards.length; i += cols) {
      rows.add(
        starterCards.sublist(i, (i + cols).clamp(0, starterCards.length)),
      );
    }

    return RefreshIndicator(
      onRefresh: _cubit.retry,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 96),
        children: [
          // Dashboard progres pengguna baru (Figma 133:6577)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(18),
              border: isDark ? Border.all(color: tokens.borderDefault) : null,
              boxShadow: SirkuitShadows.card(isDark),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: tokens.bgBrandSubtle,
                      child: const SirkuitIcon(
                        SirkuitIconName.gradcap,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, $displayName',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SirkuitTypography.titleSm(
                              tokens.textPrimary,
                            ).copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Belum ada materi yang ditonton · Belum ada kelas pada akun ini',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ).copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Material(
                  color: tokens.bgBrandSubtle,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  child: InkWell(
                    onTap: () => context.push('/free-course'),
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Mulai dari Free Course, gratis tanpa langganan',
                              style: SirkuitTypography.labelMd(
                                tokens.textBrand,
                              ).copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '›',
                            style: SirkuitTypography.titleSm(
                              tokens.textBrand,
                            ).copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _buildScopeRow(tokens),
          const SizedBox(height: 14),
          for (int r = 0; r < rows.length; r++) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int c = 0; c < cols; c++) ...[
                    if (c > 0) SizedBox(width: gap),
                    Expanded(
                      child: c < rows[r].length
                          ? rows[r][c]
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
            if (r < rows.length - 1) SizedBox(height: gap),
          ],
        ],
      ),
    );
  }

  Future<void> _showHardwareLockedSheet(SirkuitColors tokens) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Material(
        color: tokens.bgSurface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.borderDefault,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: tokens.bgPromoSubtle,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        Icons.lock_rounded,
                        size: 28,
                        color: tokens.textWarning,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hardware Solution Terkunci',
                            style: SirkuitTypography.titleSm(
                              tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Selesaikan Kelas Android atau iPhone dulu untuk membuka akses database kasus.',
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                SirkuitButton(
                  label: 'Lihat Katalog Kelas',
                  onPressed: () {
                    Navigator.of(ctx).pop();
                    _selectScope('catalog');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Phone Header (Figma 4:153 Light / 7:655 Dark)
  Widget _buildPhoneHeader(
    BuildContext context,
    SirkuitColors tokens,
    bool isDark, {
    double topInset = 0,
  }) {
    return Container(
      color: tokens.bgSurface,
      padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Belajar',
                  style: SirkuitTypography.titleLg(tokens.textPrimary).copyWith(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              _buildHeaderSearchButton(context, tokens),
            ],
          ),
          const SizedBox(height: 12),
          _buildSearchBox(context, tokens, isDark),
        ],
      ),
    );
  }

  // Tablet Header (Figma TB02 135:6228)
  Widget _buildTabletHeader(
    BuildContext context,
    SirkuitColors tokens,
    bool isDark, {
    double topInset = 0,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(32, topInset + 24, 32, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Belajar',
              style: SirkuitTypography.titleLg(tokens.textPrimary).copyWith(
                fontSize: 26,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Flexible(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: _buildSearchBox(context, tokens, isDark),
            ),
          ),
          const SizedBox(width: 14),
          _buildHeaderSearchButton(context, tokens, isTablet: true),
        ],
      ),
    );
  }

  Widget _buildHeaderSearchButton(
    BuildContext context,
    SirkuitColors tokens, {
    bool isTablet = false,
  }) {
    return Semantics(
      button: true,
      label: 'Cari materi',
      child: Material(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(isTablet ? 22 : 20),
        child: InkWell(
          onTap: () => context.push('/global-search'),
          borderRadius: BorderRadius.circular(isTablet ? 22 : 20),
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isTablet ? 14 : 12,
              vertical: isTablet ? 10 : 7,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(isTablet ? 22 : 20),
              border: Border.all(color: tokens.borderDefault),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SirkuitIcon(SirkuitIconName.search, size: 16),
                const SizedBox(width: 6),
                Text(
                  'Cari',
                  style: SirkuitTypography.labelSm(tokens.textPrimary).copyWith(
                    fontSize: isTablet ? 13 : 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBox(
    BuildContext context,
    SirkuitColors tokens,
    bool isDark,
  ) {
    return Material(
      color: tokens.bgSurface,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: InkWell(
        onTap: () => context.push('/global-search'),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Container(
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: Border.all(color: tokens.borderInput),
          ),
          child: Row(
            children: [
              const SirkuitIcon(SirkuitIconName.search, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Cari materi di semua kelas',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.bodyMd(tokens.textTertiary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // 4 tab Belajar v1.7 (Figma 114:6608): Kelas Saya · Jelajahi · Gratis · Unduhan
  Widget _buildScopeRow(SirkuitColors tokens) {
    return Wrap(
      spacing: 6,
      runSpacing: 8,
      children: [
        ChoiceChip(
          label: const Text('Kelas Saya'),
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          selected: _scope == 'mine',
          selectedColor: tokens.bgBrandSubtle,
          backgroundColor: tokens.bgSurface,
          side: BorderSide(
            color: _scope == 'mine'
                ? tokens.actionPrimary
                : tokens.borderDefault,
          ),
          labelStyle: SirkuitTypography.labelMd(
            _scope == 'mine' ? tokens.textBrand : tokens.textSecondary,
          ).copyWith(fontSize: 12),
          onSelected: (_) => _selectScope('mine'),
        ),
        ChoiceChip(
          label: const Text('Jelajahi'),
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          selected: _scope == 'catalog',
          selectedColor: tokens.bgBrandSubtle,
          backgroundColor: tokens.bgSurface,
          side: BorderSide(
            color: _scope == 'catalog'
                ? tokens.actionPrimary
                : tokens.borderDefault,
          ),
          labelStyle: SirkuitTypography.labelMd(
            _scope == 'catalog' ? tokens.textBrand : tokens.textSecondary,
          ).copyWith(fontSize: 12),
          onSelected: (_) => _selectScope('catalog'),
        ),
        ActionChip(
          label: const Text('Gratis'),
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          backgroundColor: tokens.bgSurface,
          side: BorderSide(color: tokens.borderDefault),
          labelStyle: SirkuitTypography.labelMd(
            tokens.textSuccess,
          ).copyWith(fontSize: 12),
          onPressed: () => context.push('/free-course'),
        ),
        ActionChip(
          label: const Text('Unduhan'),
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          backgroundColor: tokens.bgSurface,
          side: BorderSide(color: tokens.borderDefault),
          labelStyle: SirkuitTypography.labelMd(
            tokens.textSecondary,
          ).copyWith(fontSize: 12),
          onPressed: () => context.push('/offline-downloads'),
        ),
      ],
    );
  }

  // Filter jalur pada tab Jelajahi (Figma 114:6621): Semua · Android · iPhone · Bundling · E-book
  Widget _buildCatalogFilterChips(SirkuitColors tokens) {
    const filters = ['Semua', 'Android', 'iPhone', 'Bundling', 'E-book'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final label in filters)
          ChoiceChip(
            label: Text(label),
            selected: _catalogFilter == label,
            selectedColor: tokens.bgBrandSubtle,
            backgroundColor: tokens.bgSurface,
            side: BorderSide(
              color: _catalogFilter == label
                  ? tokens.actionPrimary
                  : tokens.borderDefault,
            ),
            labelStyle: SirkuitTypography.labelSm(
              _catalogFilter == label ? tokens.textBrand : tokens.textSecondary,
            ).copyWith(fontSize: 12),
            onSelected: (_) => setState(() => _catalogFilter = label),
          ),
      ],
    );
  }

  Widget _buildPackagePromoBanner(SirkuitColors tokens, bool isDark) {
    return Material(
      color: tokens.bgBrandSubtle,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: () => context.push('/pricelist'),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: isDark ? Border.all(color: tokens.borderDefault) : null,
          ),
          child: Row(
            children: [
              const SirkuitIcon(SirkuitIconName.crown, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Paket kelas Rp800rb / Rp2jt / Rp2,5jt',
                  style: SirkuitTypography.labelMd(tokens.textBrand).copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Lihat ›',
                style: SirkuitTypography.labelMd(tokens.textBrand).copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCatalogFilterEmptyCard(SirkuitColors tokens, bool isDark) {
    final bool isEbook = _catalogFilter == 'E-book';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              SirkuitIcon(
                isEbook ? SirkuitIconName.ebook : SirkuitIconName.course,
                size: 28,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isEbook
                          ? 'E-book Resmi VBAT Ponsel'
                          : 'Belum ada kelas jalur $_catalogFilter',
                      style: SirkuitTypography.labelLg(tokens.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isEbook
                          ? 'Jelajahi koleksi E-book di Toko Resmi atau baca rak E-book kamu.'
                          : 'Lihat jalur kelas lain atau cek paket berlangganan.',
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (isEbook)
                SirkuitButton(
                  label: 'Buka E-book',
                  onPressed: () => context.push('/ebooks'),
                ),
              TextButton(
                onPressed: () => setState(() => _catalogFilter = 'Semua'),
                child: const Text('Tampilkan Semua'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // Jalur kategori ringkas ala Arah A + C (Figma 127:6322)
  Widget _buildCategoryRail(SirkuitColors tokens, bool isDark) {
    const items = [
      (label: 'Skema', icon: SirkuitIconName.chip),
      (label: 'LCD', icon: SirkuitIconName.lcd),
      (label: 'Baterai', icon: SirkuitIconName.battery),
      (label: 'Konektor', icon: SirkuitIconName.connector),
      (label: 'Alat', icon: SirkuitIconName.tools),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Kategori',
          style: SirkuitTypography.titleSm(tokens.textPrimary).copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 82,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
            itemBuilder: (context, index) {
              final item = items[index];
              return GestureDetector(
                onTap: () => context.push('/free-course'),
                child: SizedBox(
                  width: 64,
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(16),
                          border: isDark
                              ? Border.all(color: tokens.borderDefault)
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: SirkuitIcon(item.icon, size: 28),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: SirkuitTypography.labelSm(tokens.textSecondary)
                            .copyWith(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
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
    );
  }

  // Rak E-book saya di tab Kelas Saya (Figma 114:6616)
  Widget _buildEbookShelfCard(SirkuitColors tokens, bool isDark) {
    return Material(
      color: tokens.bgSurface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: () => context.push('/ebooks'),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: isDark ? Border.all(color: tokens.borderDefault) : null,
            boxShadow: SirkuitShadows.card(isDark),
          ),
          child: Row(
            children: [
              SirkuitIconTile(
                icon: SirkuitIconName.ebook,
                hue: SirkuitIconHue.sky,
                size: SirkuitIconTileSize.s48,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rak E-book saya',
                      style: SirkuitTypography.labelLg(tokens.textPrimary)
                          .copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'E-book yang dibeli dari Toko Resmi',
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Buka ›',
                style: SirkuitTypography.labelMd(tokens.textBrand).copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _formatExpiryDate(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final local = date.toLocal();
    return '${local.day} ${months[local.month - 1]} ${local.year}';
  }

  // Arah A · Galeri "Lanjutkan belajar" Hero Card + 1 baris statistik ringan (Figma 127:6268 & 127:6281)
  Widget _buildProgressDashboardCard(
    BuildContext context,
    SirkuitColors tokens,
    bool isDark,
    bool isTabletWide,
    CourseEntity activeCourse,
    int totalCount,
  ) {
    final bool hasAccess = activeCourse.access.hasAccess;
    final bool isExpired = activeCourse.access.state == 'expired';
    final bool isShortViewport = MediaQuery.sizeOf(context).height < 700;
    final double? pct = activeCourse.progressAvailable
        ? (activeCourse.progressPercent ?? 0).clamp(0, 100).toDouble()
        : null;
    final double progressRatio = ((pct ?? (hasAccess ? 45 : 0)) / 100).clamp(
      0.0,
      1.0,
    );
    final String typeLabel = activeCourse.type.toLowerCase().contains('iphone')
        ? 'KELAS IPHONE'
        : activeCourse.type.toLowerCase().contains('hardware')
        ? 'HARDWARE SOLUTION'
        : 'KELAS ANDROID';
    final String continueEyebrow = hasAccess
        ? '$typeLabel · ${activeCourse.totalModules} MODUL'
        : isExpired
        ? (activeCourse.access.expiresAt != null
              ? 'AKSES BERAKHIR ${_formatExpiryDate(activeCourse.access.expiresAt!).toUpperCase()}'
              : 'MASA AKSES BERAKHIR')
        : accessMessage(activeCourse.access.state).toUpperCase();
    final String heroTitle = hasAccess
        ? 'Lanjutkan · ${activeCourse.title}'
        : 'Perpanjang · ${activeCourse.title}';
    final String statusText = pct != null
        ? '${pct.round()}% selesai · ${activeCourse.totalMaterials} materi'
        : '${activeCourse.totalModules} modul · ${activeCourse.totalMaterials} materi';
    final String ctaLabel = hasAccess ? 'Lanjutkan' : 'Buka';

    final Widget heroThumbnail = ClipRRect(
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: SizedBox(
        height: isShortViewport ? 96 : (isTabletWide ? 200 : 170),
        width: isShortViewport ? 148 : double.infinity,
        child: Stack(
          fit: StackFit.expand,
          children: [
            (activeCourse.imageUrl ?? '').startsWith('http')
                ? Image.network(
                    activeCourse.imageUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Image.asset(
                      'assets/images/course_1.png',
                      fit: BoxFit.cover,
                    ),
                  )
                : Image.asset(
                    'assets/images/course_1.png',
                    fit: BoxFit.cover,
                  ),
            if (!hasAccess)
              Container(color: const Color(0x8C050812))
            else
              Container(color: const Color(0x1F000000)),
            Center(
              child: Container(
                width: isShortViewport ? 38 : 52,
                height: isShortViewport ? 38 : 52,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: hasAccess ? 0.94 : 1.0),
                  shape: BoxShape.circle,
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x2E000000),
                      blurRadius: 8,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: Icon(
                  hasAccess ? Icons.play_arrow_rounded : Icons.lock_rounded,
                  color: hasAccess ? tokens.textBrand : const Color(0xFF0F172A),
                  size: isShortViewport ? 22 : 28,
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 5,
              child: Container(
                color: const Color(0x59000000),
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: progressRatio,
                  heightFactor: 1.0,
                  child: Container(color: tokens.badgePromo),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final Widget heroDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          continueEyebrow,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SirkuitTypography.labelSm(
            hasAccess ? tokens.textBrand : tokens.textWarning,
          ).copyWith(fontSize: 11, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          heroTitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: SirkuitTypography.titleMd(tokens.textPrimary).copyWith(
            fontSize: isShortViewport ? 15 : 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: isShortViewport ? 8 : 12),
        Row(
          children: [
            Expanded(
              child: Text(
                statusText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.bodySm(tokens.textSecondary).copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Material(
              color: tokens.actionPrimary,
              borderRadius: BorderRadius.circular(24),
              child: InkWell(
                onTap: () => context.push('/courses/${activeCourse.id}'),
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isShortViewport ? 14 : 18,
                    vertical: isShortViewport ? 7 : 10,
                  ),
                  child: Text(
                    ctaLabel,
                    style: SirkuitTypography.labelLg(tokens.actionOnPrimary)
                        .copyWith(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: () => context.push('/courses/${activeCourse.id}'),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: EdgeInsets.fromLTRB(
                12,
                12,
                12,
                isShortViewport ? 12 : 16,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: isDark ? Border.all(color: tokens.borderDefault) : null,
                boxShadow: SirkuitShadows.card(isDark),
              ),
              child: isShortViewport
                  ? Row(
                      children: [
                        heroThumbnail,
                        const SizedBox(width: 12),
                        Expanded(child: heroDetails),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        heroThumbnail,
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: heroDetails,
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Satu baris statistik ringan (Figma 127:6281)
        Wrap(
          spacing: 16,
          runSpacing: 8,
          children: [
            GestureDetector(
              onTap: () => context.push('/learning-dashboard'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SirkuitIcon(SirkuitIconName.flame, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Progres',
                    style: SirkuitTypography.labelMd(tokens.textSecondary)
                        .copyWith(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SirkuitIcon(SirkuitIconName.course, size: 18),
                const SizedBox(width: 6),
                Text(
                  '$totalCount kelas aktif',
                  style: SirkuitTypography.labelMd(tokens.textSecondary)
                      .copyWith(fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ],
            ),
            GestureDetector(
              onTap: () => context.push('/certificate'),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SirkuitIcon(SirkuitIconName.certificate, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    'Sertifikat',
                    style: SirkuitTypography.labelMd(tokens.textSecondary)
                        .copyWith(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SirkuitCourseCard extends StatelessWidget {
  final CourseEntity course;
  final SirkuitColors tokens;
  final bool isDark;
  final bool isTablet;
  final VoidCallback onTap;

  const _SirkuitCourseCard({
    required this.course,
    required this.tokens,
    required this.isDark,
    required this.isTablet,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasAccess = course.access.hasAccess;
    final bool isExpired = course.access.state == 'expired';
    final String typeLower = course.type.toLowerCase();
    final String titleLower = course.title.toLowerCase();
    final bool isIphone =
        typeLower.contains('iphone') ||
        typeLower.contains('ios') ||
        titleLower.contains('iphone');
    final bool isFree =
        typeLower.contains('free') ||
        typeLower.contains('gratis') ||
        titleLower.contains('free');
    final bool isHardware =
        typeLower.contains('hardware') || titleLower.contains('hardware');
    final bool isHardLocked =
        !hasAccess &&
        !isExpired &&
        (isHardware ||
            course.access.state == 'locked_prerequisite' ||
            course.access.state == 'prerequisite_unavailable' ||
            course.access.state == 'revoked' ||
            course.access.state == 'not_started');

    final Color tileBg = isIphone
        ? (isDark ? const Color(0x2E4A84D4) : const Color(0xFFEEF4FC))
        : isFree
        ? (isDark ? const Color(0x2910B981) : const Color(0xFFE6F9F1))
        : isHardware
        ? (isDark ? const Color(0x29F59E0B) : const Color(0xFFFEF5DC))
        : (isDark ? const Color(0x290EA5E9) : const Color(0xFFE0F2FE));

    final Color circleAccent = isIphone
        ? (isDark ? const Color(0xFFADC8EE) : const Color(0xFFD6E4F8))
        : isFree
        ? const Color(0xFFA7F3D0)
        : isHardware
        ? const Color(0xFFFDE68A)
        : const Color(0xFFBAE6FD);

    final double? progressPct = course.progressAvailable
        ? (course.progressPercent ?? 0).clamp(0, 100).toDouble()
        : null;

    final Widget illustrationCenter = isIphone
        ? Container(
            width: isTablet ? 70 : 60,
            height: isTablet ? 70 : 60,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x1F000000),
                  blurRadius: 8,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Image.asset(
              'assets/images/apple_logo.png',
              width: isTablet ? 44 : 38,
              height: isTablet ? 44 : 38,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => const Icon(
                Icons.phone_iphone_rounded,
                size: 32,
                color: Color(0xFF0F172A),
              ),
            ),
          )
        : isFree
        ? SirkuitIcon(SirkuitIconName.gradcap, size: isTablet ? 52 : 46)
        : isHardware
        ? SirkuitIcon(SirkuitIconName.rocket, size: isTablet ? 54 : 48)
        : SirkuitIcon(SirkuitIconName.phone, size: isTablet ? 52 : 46);

    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(18),
        boxShadow: SirkuitShadows.card(isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isTablet ? 10 : 8,
              isTablet ? 10 : 8,
              isTablet ? 10 : 8,
              isTablet ? 16 : 14,
            ),
            child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ilustrasi kartu kelas (Figma 133:6642 / 133:6697)
              Container(
                height: isTablet ? 120 : 96,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: tileBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned(
                      right: -20,
                      bottom: -26,
                      child: Container(
                        width: isTablet ? 124 : 104,
                        height: isTablet ? 124 : 104,
                        decoration: BoxDecoration(
                          color: circleAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Center(child: illustrationCenter),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isFree
                              ? 'Kelas · Gratis'
                              : isIphone
                                  ? 'iPhone'
                                  : isHardware
                                      ? 'Hardware'
                                      : 'Android',
                          style: SirkuitTypography.labelSm(
                            isFree ? tokens.textSuccess : tokens.textBrand,
                          ).copyWith(fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (isHardLocked) ...[
                      // Lapisan terkunci 55% + Lencana Kunci 44dp (Figma 139:7960)
                      Container(color: const Color(0x8C050812)),
                      Center(
                        child: Container(
                          width: isTablet ? 48 : 44,
                          height: isTablet ? 48 : 44,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Color(0x40000000),
                                blurRadius: 6,
                                offset: Offset(0, 4),
                              ),
                            ],
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.lock_rounded,
                            color: Color(0xFF0F172A),
                            size: 22,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleSm(
                        isHardLocked ? tokens.textSecondary : tokens.textPrimary,
                      ).copyWith(
                        fontSize: isTablet ? 17 : 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (!isHardLocked) ...[
                      Text(
                        isExpired
                            ? (progressPct != null
                                  ? '${progressPct.round()}% · akses berakhir'
                                  : '${course.totalModules} modul · akses berakhir')
                            : progressPct != null
                            ? '${progressPct.round()}% · ${course.totalMaterials} materi'
                            : '${course.totalModules} modul · ${course.totalMaterials} materi',
                        style: SirkuitTypography.bodySm(tokens.textSecondary)
                            .copyWith(
                              fontSize: isTablet ? 13 : 12,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      if (progressPct != null || isExpired) ...[
                        const SizedBox(height: 6),
                        SirkuitProgressBar(
                          progress: (progressPct ?? 0) / 100,
                          height: 6,
                        ),
                      ] else if (!hasAccess) ...[
                        const SizedBox(height: 6),
                        _buildAccessBadge(),
                      ],
                    ] else
                      _buildAccessBadge(),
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

  Widget _buildAccessBadge() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: tokens.bgPromoSubtle,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
      ),
      child: Text(
        accessMessage(course.access.state),
        style: SirkuitTypography.labelSm(tokens.textWarning).copyWith(
          fontSize: isTablet ? 12 : 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _NewUserCourseCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? lockedNotice;
  final Color tileBg;
  final Color circleAccent;
  final Widget iconWidget;
  final bool isLocked;
  final SirkuitColors tokens;
  final bool isDark;
  final bool isTablet;
  final VoidCallback onTap;

  const _NewUserCourseCard({
    required this.title,
    this.subtitle,
    this.lockedNotice,
    required this.tileBg,
    required this.circleAccent,
    required this.iconWidget,
    this.isLocked = false,
    required this.tokens,
    required this.isDark,
    required this.isTablet,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(18),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
        boxShadow: SirkuitShadows.card(isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              isTablet ? 10 : 8,
              isTablet ? 10 : 8,
              isTablet ? 10 : 8,
              isTablet ? 16 : 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: isTablet ? 120 : 96,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: tileBg,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned(
                        right: -20,
                        bottom: -26,
                        child: Container(
                          width: isTablet ? 124 : 104,
                          height: isTablet ? 124 : 104,
                          decoration: BoxDecoration(
                            color: circleAccent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      Center(child: iconWidget),
                      if (isLocked) ...[
                        Container(color: const Color(0x8C050812)),
                        Center(
                          child: Container(
                            width: isTablet ? 48 : 44,
                            height: isTablet ? 48 : 44,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Color(0x40000000),
                                  blurRadius: 6,
                                  offset: Offset(0, 4),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.lock_rounded,
                              color: Color(0xFF0F172A),
                              size: 22,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.titleSm(
                          isLocked ? tokens.textSecondary : tokens.textPrimary,
                        ).copyWith(
                          fontSize: isTablet ? 17 : 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (lockedNotice != null)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.bgPromoSubtle,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r8,
                            ),
                          ),
                          child: Text(
                            lockedNotice!,
                            style: SirkuitTypography.labelSm(tokens.textWarning)
                                .copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  height: 1.25,
                                ),
                          ),
                        )
                      else if (subtitle != null)
                        Text(
                          subtitle!,
                          style: SirkuitTypography.bodySm(tokens.textSecondary)
                              .copyWith(
                                fontSize: isTablet ? 13 : 12,
                                fontWeight: FontWeight.w500,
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
    );
  }
}
