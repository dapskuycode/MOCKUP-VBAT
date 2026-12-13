import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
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
    setState(() => _scope = nextScope);
    _cubit.fetchCourses(scope: _scope);
  }

  @override
  Widget build(BuildContext context) {
    final SirkuitColors tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: widget.showAppBar ? AppBar(title: const Text('Kelas Saya')) : null,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header putih/surface sesuai Figma 02 Kelas Saya (4:151 & 7:653)
            Container(
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                border: Border(
                  bottom: BorderSide(color: tokens.borderDefault),
                ),
              ),
              padding: const EdgeInsets.fromLTRB(
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
                SirkuitSpacing.s12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Belajar',
                          style: SirkuitTypography.titleLg(tokens.textPrimary),
                        ),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => context.push('/learning-dashboard'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tokens.textPrimary,
                          backgroundColor: tokens.bgSurface,
                          side: BorderSide(color: tokens.borderDefault),
                          padding: const EdgeInsets.symmetric(
                            horizontal: SirkuitSpacing.s12,
                            vertical: SirkuitSpacing.s8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.rFull,
                            ),
                          ),
                        ),
                        icon: const SirkuitIcon(
                          SirkuitIconName.dashboard,
                          size: 16,
                        ),
                        label: Text(
                          'Progres',
                          style: SirkuitTypography.labelMd(tokens.textPrimary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  InkWell(
                    onTap: () => context.push('/global-search'),
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: SirkuitSpacing.minTouchTarget,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: SirkuitSpacing.s12,
                        vertical: SirkuitSpacing.s12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark ? tokens.bgSurfaceRaised : tokens.bgSurface,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                        border: Border.all(color: tokens.borderStrong),
                      ),
                      child: Row(
                        children: [
                          const SirkuitIcon(
                            SirkuitIconName.search,
                            size: 20,
                          ),
                          const SizedBox(width: SirkuitSpacing.s8),
                          Expanded(
                            child: Text(
                              'Cari materi di semua kelas',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SirkuitTypography.bodyMd(
                                tokens.textTertiary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Wrap(
                    spacing: SirkuitSpacing.s8,
                    runSpacing: SirkuitSpacing.s8,
                    children: [
                      ChoiceChip(
                        label: const Text('Kelas Saya'),
                        selected: _scope == 'mine',
                        selectedColor: tokens.bgBrandSubtle,
                        backgroundColor: tokens.bgMuted,
                        side: BorderSide(
                          color: _scope == 'mine'
                              ? tokens.actionPrimary
                              : tokens.borderDefault,
                        ),
                        labelStyle: SirkuitTypography.labelMd(
                          _scope == 'mine'
                              ? tokens.textBrand
                              : tokens.textSecondary,
                        ),
                        onSelected: (_) => _selectScope('mine'),
                      ),
                      ChoiceChip(
                        label: const Text('Katalog'),
                        selected: _scope == 'catalog',
                        selectedColor: tokens.bgBrandSubtle,
                        backgroundColor: tokens.bgMuted,
                        side: BorderSide(
                          color: _scope == 'catalog'
                              ? tokens.actionPrimary
                              : tokens.borderDefault,
                        ),
                        labelStyle: SirkuitTypography.labelMd(
                          _scope == 'catalog'
                              ? tokens.textBrand
                              : tokens.textSecondary,
                        ),
                        onSelected: (_) => _selectScope('catalog'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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
                    return CourseNotice(
                      message: _scope == 'mine'
                          ? 'Belum ada kelas pada akun ini. Lihat Katalog untuk kelas yang tersedia.'
                          : 'Belum ada kelas yang diterbitkan.',
                      button: 'Muat ulang',
                      onPressed: _cubit.retry,
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: _cubit.retry,
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final int columns = SirkuitBreakpoints.courseColumns(
                          constraints.maxWidth,
                        );
                        final rows = <List<CourseEntity>>[];
                        for (int i = 0; i < result.courses.length; i += columns) {
                          rows.add(
                            result.courses.sublist(
                              i,
                              (i + columns).clamp(0, result.courses.length),
                            ),
                          );
                        }

                        return ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(SirkuitSpacing.s16),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(
                                bottom: SirkuitSpacing.s12,
                              ),
                              child: Text(
                                _scope == 'mine' ? 'Kelas Saya' : 'Semua Kelas',
                                style: SirkuitTypography.titleSm(
                                  tokens.textPrimary,
                                ),
                              ),
                            ),
                            for (final row in rows) ...[
                              IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    for (int c = 0; c < columns; c++) ...[
                                      if (c > 0)
                                        const SizedBox(width: SirkuitSpacing.s12),
                                      Expanded(
                                        child: c < row.length
                                            ? _SirkuitCourseCard(
                                                course: row[c],
                                                tokens: tokens,
                                                isDark: isDark,
                                                onTap: () => context.push(
                                                  '/courses/${row[c].id}',
                                                ),
                                              )
                                            : const SizedBox.shrink(),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(height: SirkuitSpacing.s12),
                            ],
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
    );
  }
}

class _SirkuitCourseCard extends StatelessWidget {
  final CourseEntity course;
  final SirkuitColors tokens;
  final bool isDark;
  final VoidCallback onTap;

  const _SirkuitCourseCard({
    required this.course,
    required this.tokens,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool hasAccess = course.access.hasAccess;
    final Color tileBg = hasAccess
        ? (isDark ? const Color(0xFF132A4A) : const Color(0xFFE0F2FE))
        : (isDark ? const Color(0xFF2B2214) : const Color(0xFFFEF5DC));
    final Color circleAccent = hasAccess
        ? (isDark ? const Color(0xFF1E4476) : const Color(0xFFBAE6FD))
        : (isDark ? const Color(0xFF47371B) : const Color(0xFFFDE68A));
    final Color iconFg = hasAccess
        ? tokens.textBrand
        : tokens.textWarning;

    final double? progressPct = course.progressAvailable
        ? (course.progressPercent ?? 0).clamp(0, 100).toDouble()
        : null;

    return Material(
      color: tokens.bgSurface,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: isDark ? tokens.borderDefault : Colors.transparent,
            ),
            boxShadow: isDark
                ? null
                : [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          padding: const EdgeInsets.fromLTRB(
            SirkuitSpacing.s8,
            SirkuitSpacing.s8,
            SirkuitSpacing.s8,
            SirkuitSpacing.s12,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Ilustrasi banner atas kartu
              Container(
                height: 96,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: tileBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned(
                      right: -18,
                      bottom: -24,
                      child: Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: circleAccent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: hasAccess
                            ? const SirkuitIcon(
                                SirkuitIconName.course,
                                size: 26,
                              )
                            : Icon(
                                Icons.lock_outline_rounded,
                                color: iconFg,
                                size: 24,
                              ),
                      ),
                    ),
                    Positioned(
                      top: SirkuitSpacing.s8,
                      left: SirkuitSpacing.s8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SirkuitSpacing.s8,
                          vertical: SirkuitSpacing.s2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.rFull,
                          ),
                        ),
                        child: Text(
                          hasAccess ? 'Aktif' : 'Terkunci',
                          style: SirkuitTypography.labelSm(
                            hasAccess ? tokens.textBrand : tokens.textWarning,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      course.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleSm(
                        tokens.textPrimary,
                      ).copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: SirkuitSpacing.s4),
                    Text(
                      '${course.totalModules} modul · ${course.totalMaterials} materi',
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s4),
                    if (progressPct != null) ...[
                      Text(
                        '${progressPct.round()}% selesai',
                        style: SirkuitTypography.labelSm(tokens.textBrand),
                      ),
                      const SizedBox(height: SirkuitSpacing.s4),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(3),
                        child: LinearProgressIndicator(
                          value: progressPct / 100,
                          minHeight: 6,
                          backgroundColor: tokens.progressTrack,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            progressPct >= 100
                                ? tokens.progressDone
                                : tokens.progressFill,
                          ),
                        ),
                      ),
                    ] else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: SirkuitSpacing.s8,
                          vertical: SirkuitSpacing.s4,
                        ),
                        decoration: BoxDecoration(
                          color: hasAccess
                              ? tokens.bgBrandSubtle
                              : tokens.bgPromoSubtle,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r8,
                          ),
                        ),
                        child: Text(
                          accessMessage(course.access.state),
                          style: SirkuitTypography.labelSm(
                            hasAccess ? tokens.textBrand : tokens.textWarning,
                          ),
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
}
