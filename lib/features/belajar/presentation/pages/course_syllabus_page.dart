import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../domain/entities/course_entity.dart';
import '../../domain/repositories/course_repository.dart';
import '../bloc/course_cubit.dart';
import '../bloc/course_state.dart';
import '../widgets/course_widgets.dart';
import 'assignment_page.dart';
import 'video_player_page.dart';
import 'quiz_page.dart';
import 'ebook_page.dart';
import 'material_text_page.dart';

class CourseSyllabusPage extends StatefulWidget {
  final int? courseId;
  final int? moduleId;
  final int? materialId;
  final int? quizId;
  final int? assignmentId;
  final CourseRepository? repository;
  const CourseSyllabusPage({
    super.key,
    this.courseId,
    this.moduleId,
    this.materialId,
    this.quizId,
    this.assignmentId,
    this.repository,
  });
  @override
  State<CourseSyllabusPage> createState() => _CourseSyllabusPageState();
}

class _CourseSyllabusPageState extends State<CourseSyllabusPage> {
  late final CourseCubit _cubit;
  @override
  void initState() {
    super.initState();
    _cubit = CourseCubit(
      repository: widget.repository ?? defaultCourseRepository(),
    );
    if (widget.courseId != null && widget.courseId! > 0) {
      _cubit.loadSyllabus(widget.courseId!);
    }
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

  Future<void> _open(String path) async {
    await context.push(path);
    if (mounted) await _cubit.loadSyllabus(widget.courseId!);
  }

  @override
  Widget build(BuildContext context) {
    if (widget.courseId == null || widget.courseId! < 1) {
      return Scaffold(
        appBar: AppBar(title: const Text('Silabus')),
        body: const CourseNotice(
          message:
              'Tautan kelas belum memiliki ID yang valid. Pilih kelas dari Katalog atau Kelas Saya.',
        ),
      );
    }
    CourseActivity? stickyNextUnit;
    DateTime? stickyExpiresAt;
    return BlocBuilder<CourseCubit, CourseState>(
      bloc: _cubit,
      builder: (context, state) {
        final tokens = ThemeManager.tokens(context);
        final isDark = ThemeManager.isDark(context);
        Widget? body = courseRequestState(context, state, _cubit);
        String title = 'Silabus kelas';
        if (state is CourseSyllabusLoaded) {
          final data = state.syllabus;
          title = data.course.title;
          final modules = data.modules
              .where((m) => widget.moduleId == null || m.id == widget.moduleId)
              .toList();
          if (widget.moduleId != null && modules.isEmpty) {
            body = const CourseNotice(
              message: 'Modul tidak tersedia dalam kelas ini.',
            );
          } else if (widget.quizId != null) {
            final matches = modules
                .expand((m) => m.activities)
                .where((a) => a.kind == 'quiz' && a.id == widget.quizId)
                .toList();
            if (widget.moduleId == null ||
                widget.materialId != null ||
                matches.length != 1) {
              body = const CourseNotice(
                message: 'Kuis tidak tersedia dalam modul ini.',
              );
            } else if (!matches.single.canOpen) {
              body = CourseNotice(message: _activityMessage(matches.single));
            } else {
              return QuizPage(
                key: ValueKey('quiz:${matches.single.id}'),
                quizId: matches.single.id,
              );
            }
          } else if (widget.assignmentId != null) {
            final matches = modules
                .expand((m) => m.activities)
                .where(
                  (a) =>
                      a.kind == 'assignment' && a.id == widget.assignmentId,
                )
                .toList();
            if (widget.moduleId == null ||
                widget.materialId != null ||
                widget.quizId != null ||
                matches.length != 1) {
              body = const CourseNotice(
                message: 'Tugas tidak tersedia dalam modul ini.',
              );
            } else if (!matches.single.canOpen) {
              body = CourseNotice(message: _activityMessage(matches.single));
            } else {
              return AssignmentPage(
                key: ValueKey('assignment:${matches.single.id}'),
                assignmentId: matches.single.id,
                courseId: data.course.id,
              );
            }
          } else if (widget.materialId != null) {
            final activities = modules
                .expand((m) => m.activities)
                .where((a) => a.kind == 'material' && a.id == widget.materialId)
                .toList();
            if (widget.moduleId == null || activities.length != 1) {
              body = const CourseNotice(
                message: 'Materi tidak tersedia dalam modul ini.',
              );
            } else if (!activities.single.canOpen) {
              body = CourseNotice(message: _activityMessage(activities.single));
            } else {
              if (activities.single.materialType == 'pdf_document') {
                return EbookPage(
                  key: ValueKey('pdf:${activities.single.id}'),
                  materialId: activities.single.id,
                  title: activities.single.title,
                  isFreeClass: data.course.type == 'free_class',
                );
              }
              if ([
                'text_content',
                'external_link',
              ].contains(activities.single.materialType)) {
                return MaterialTextPage(
                  key: ValueKey('text:${activities.single.id}'),
                  courseId: data.course.id,
                  materialId: activities.single.id,
                );
              }
              return VideoPlayerPage(
                key: ValueKey('${data.course.id}:${activities.single.id}'),
                title: activities.single.title,
                materialId: activities.single.id,
                isFreeClass: data.course.type == 'free_class',
              );
            }
          } else {
            stickyNextUnit = data.nextUnit?.canOpen == true
                ? data.nextUnit
                : null;
            stickyExpiresAt = data.course.access.expiresAt;

            final double progressPct = data.course.progressAvailable
                ? (data.course.progressPercent ?? 0).clamp(0.0, 100.0)
                : 0.0;
            final bool isFreeClass = data.course.type == 'free_class';
            final bool hasQuiz = modules.any(
              (m) => m.activities.any((a) => a.kind == 'quiz'),
            );
            final bool hasAssignment = modules.any(
              (m) => m.activities.any((a) => a.kind == 'assignment'),
            );
            final bool quizDone =
                hasQuiz &&
                modules
                    .expand((m) => m.activities)
                    .where((a) => a.kind == 'quiz')
                    .every((a) => a.completed);
            final bool assignmentDone =
                hasAssignment &&
                modules
                    .expand((m) => m.activities)
                    .where((a) => a.kind == 'assignment')
                    .every((a) => a.completed);

            body = RefreshIndicator(
              onRefresh: _cubit.retry,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  if (widget.moduleId == null)
                    _buildHeroTrailer(data.course, tokens),
                  SirkuitAdaptiveBody(
                    maxWidth: 960,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Intro badges + Title + Description (Figma 5:174)
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: tokens.bgBrand,
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                isFreeClass ? 'GRATIS' : 'PREMIUM',
                                style: SirkuitTypography.labelSm(
                                  tokens.textOnBrand,
                                ),
                              ),
                            ),
                            Text(
                              data.course.type.isNotEmpty
                                  ? 'Kelas ${data.course.type.replaceAll('_', ' ')}'
                                  : 'E-sertifikat VBAT',
                              style: SirkuitTypography.labelMd(tokens.textBrand),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          data.course.title,
                          style: SirkuitTypography.titleLg(tokens.textPrimary)
                              .copyWith(fontSize: 22, height: 28 / 22),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          data.course.description.isNotEmpty
                              ? data.course.description
                              : '${modules.length} modul · ${data.course.totalMaterials} materi pokok',
                          style: SirkuitTypography.bodyMd(tokens.textSecondary),
                        ),
                        const SizedBox(height: 16),

                        // Progres Bar + Persentase (Figma 2:52)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Progres',
                              style: SirkuitTypography.labelMd(
                                tokens.textSecondary,
                              ),
                            ),
                            if (data.course.progressAvailable)
                              Text(
                                '${progressPct.toStringAsFixed(0)}%',
                                style: SirkuitTypography.labelMd(
                                  tokens.textBrand,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (data.course.progressAvailable) ...[
                          SirkuitProgressBar(
                            progress: (progressPct / 100).clamp(0.0, 1.0),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Text(
                          data.course.progressAvailable
                              ? 'Progres kelas: ${data.course.progressPercent!.toStringAsFixed(0)}% aktivitas wajib selesai.'
                              : 'Progres terverifikasi belum tersedia.',
                          style: SirkuitTypography.bodySm(tokens.textSecondary),
                        ),
                        const SizedBox(height: 16),

                        // Syarat e-sertifikat Card (Figma 5:187)
                        if (widget.moduleId == null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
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
                                Row(
                                  children: [
                                    const SirkuitIcon(
                                      SirkuitIconName.certificate,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Syarat e-sertifikat',
                                        style: SirkuitTypography.titleSm(
                                          tokens.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                _buildRequirementRow(
                                  tokens,
                                  done:
                                      data.course.progressAvailable &&
                                      progressPct >= 70,
                                  title:
                                      'Selesaikan ${data.course.totalMaterials} materi pokok',
                                  subtitle: data.course.progressAvailable
                                      ? '${progressPct.toStringAsFixed(0)}% selesai'
                                      : '${modules.length} modul tersedia',
                                ),
                                if (hasQuiz) ...[
                                  const SizedBox(height: 10),
                                  _buildRequirementRow(
                                    tokens,
                                    done: quizDone,
                                    title: 'Lulus ujian pilihan ganda',
                                    subtitle: quizDone
                                        ? 'Sudah lulus'
                                        : 'Tersedia di dalam silabus',
                                  ),
                                ],
                                if (hasAssignment) ...[
                                  const SizedBox(height: 10),
                                  _buildRequirementRow(
                                    tokens,
                                    done: assignmentDone,
                                    title: 'Lulus tugas / studi kasus',
                                    subtitle: assignmentDone
                                        ? 'Sudah dinilai'
                                        : 'Dinilai instruktur',
                                  ),
                                ],
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.bgMuted,
                                    borderRadius: BorderRadius.circular(
                                      SirkuitSpacing.r12,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const SirkuitIcon(
                                        SirkuitIconName.info,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Pastikan seluruh aktivitas wajib diselesaikan agar syarat e-sertifikat terpenuhi.',
                                          style: SirkuitTypography.bodySm(
                                            tokens.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],

                        // Access / Hardware Lock Banner (Figma 5:214)
                        CourseAccessBanner(course: data.course),
                        const SizedBox(height: 20),

                        // Silabus Heading (Figma 5:219)
                        Text(
                          'Silabus',
                          style: SirkuitTypography.titleMd(
                            tokens.textPrimary,
                          ).copyWith(fontSize: 18, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 12),

                        if (modules.isEmpty)
                          Text(
                            'Belum ada modul yang diterbitkan.',
                            style: SirkuitTypography.bodyMd(
                              tokens.textSecondary,
                            ),
                          ),
                        for (final module in modules) ...[
                          if (widget.moduleId == null)
                            Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.r12,
                                ),
                                border: isDark
                                    ? Border.all(color: tokens.borderDefault)
                                    : null,
                                boxShadow: SirkuitShadows.card(isDark),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Material(
                                color: tokens.bgSurface,
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                  leading: Icon(
                                    (module.progressPercent ?? 0) >= 100
                                        ? Icons.check_circle_rounded
                                        : Icons.play_circle_filled_rounded,
                                    color: (module.progressPercent ?? 0) >= 100
                                        ? tokens.textSuccess
                                        : tokens.textBrand,
                                    size: 24,
                                  ),
                                  title: Text(
                                    module.title,
                                    style: SirkuitTypography.titleSm(
                                      tokens.textPrimary,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${module.activities.length} aktivitas${module.progressPercent == null ? '' : ' · selesai ${module.progressPercent!.toStringAsFixed(0)}%'}',
                                    style: SirkuitTypography.bodySm(
                                      tokens.textSecondary,
                                    ),
                                  ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    color: tokens.textTertiary,
                                  ),
                                  onTap: () => _open(
                                    '/courses/${data.course.id}/modules/${module.id}',
                                  ),
                                ),
                              ),
                            )
                          else ...[
                            Text(
                              module.title,
                              style: SirkuitTypography.titleMd(
                                tokens.textPrimary,
                              ),
                            ),
                            if (module.progressPercent != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Progres modul: ${module.progressPercent!.toStringAsFixed(0)}%',
                                  style: SirkuitTypography.labelMd(
                                    tokens.textBrand,
                                  ),
                                ),
                              ),
                            if (module.description.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: SirkuitSpacing.s4,
                                  bottom: SirkuitSpacing.s12,
                                ),
                                child: Text(
                                  module.description,
                                  style: SirkuitTypography.bodyMd(
                                    tokens.textSecondary,
                                  ),
                                ),
                              )
                            else
                              const SizedBox(height: SirkuitSpacing.s12),
                            if (module.activities.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 16),
                                child: Text('Belum ada materi yang diterbitkan.'),
                              ),
                            for (final activity in module.activities)
                              Builder(
                                builder: (context) {
                                  final bool isCurrent =
                                      data.nextUnit?.kind == activity.kind &&
                                      data.nextUnit?.id == activity.id;
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(
                                        SirkuitSpacing.r12,
                                      ),
                                      border: isDark
                                          ? Border.all(
                                              color: activity.completed
                                                  ? tokens.statusSuccess
                                                        .withValues(alpha: 0.45)
                                                  : tokens.borderDefault,
                                            )
                                          : null,
                                      boxShadow: isCurrent
                                          ? null
                                          : SirkuitShadows.card(isDark),
                                    ),
                                    clipBehavior: Clip.antiAlias,
                                    child: Material(
                                      color: isCurrent
                                          ? tokens.bgBrandSubtle
                                          : tokens.bgSurface,
                                      child: ListTile(
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 4,
                                            ),
                                        title: Text(
                                          activity.title,
                                          style: SirkuitTypography.titleSm(
                                            activity.canOpen
                                                ? tokens.textPrimary
                                                : tokens.textDisabled,
                                          ),
                                        ),
                                        subtitle: Text(
                                          _activityMessage(activity),
                                          style: SirkuitTypography.bodySm(
                                            activity.completed
                                                ? tokens.textSuccess
                                                : tokens.textSecondary,
                                          ),
                                        ),
                                        leading: Icon(
                                          !activity.canOpen
                                              ? Icons.lock_outline
                                              : activity.completed
                                              ? Icons.check_circle_rounded
                                              : isCurrent
                                              ? Icons.play_circle_filled_rounded
                                              : activity.kind == 'quiz'
                                              ? Icons.quiz_outlined
                                              : activity.kind == 'assignment'
                                              ? Icons.assignment_outlined
                                              : activity.materialType ==
                                                    'text_content'
                                              ? Icons.article_outlined
                                              : activity.materialType ==
                                                    'external_link'
                                              ? Icons.link_rounded
                                              : activity.materialType ==
                                                    'pdf_document'
                                              ? Icons.picture_as_pdf_outlined
                                              : Icons.play_circle_outline,
                                          color: !activity.canOpen
                                              ? tokens.textDisabled
                                              : activity.completed
                                              ? tokens.textSuccess
                                              : tokens.textBrand,
                                        ),
                                        onTap: activity.canOpen
                                            ? () => _open(_path(activity))
                                            : null,
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            );
          }
        } else {
          stickyNextUnit = null;
          stickyExpiresAt = null;
        }
        return Scaffold(
          backgroundColor: tokens.bgCanvas,
          appBar: AppBar(
            backgroundColor: tokens.bgSurface,
            foregroundColor: tokens.textPrimary,
            elevation: 0,
            scrolledUnderElevation: 0,
            title: Text(
              title,
              style: SirkuitTypography.titleSm(tokens.textPrimary),
            ),
          ),
          body: SafeArea(child: body ?? const SizedBox.shrink()),
          bottomNavigationBar: stickyNextUnit == null
              ? null
              : SafeArea(
                  top: false,
                  child: Container(
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      border: Border(
                        top: BorderSide(color: tokens.borderDefault),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: SirkuitAdaptiveBody(
                      maxWidth: 960,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (stickyExpiresAt != null) ...[
                            Text(
                              'Akses aktif sampai ${stickyExpiresAt!.toLocal().toString().substring(0, 10)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SirkuitTypography.bodySm(
                                tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                          SirkuitButton(
                            label: 'Lanjutkan belajar',
                            onPressed: () => _open(_path(stickyNextUnit!)),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }

  Widget _buildHeroTrailer(CourseEntity course, SirkuitColors tokens) {
    final String img = (course.imageUrl ?? '').trim();
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (img.startsWith('http'))
            Image.network(
              img,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Image.asset(
                'assets/images/course_soldering.png',
                fit: BoxFit.cover,
              ),
            )
          else
            Image.asset(
              'assets/images/course_soldering.png',
              fit: BoxFit.cover,
            ),
          Container(color: const Color(0x45000000)),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.play_circle_filled_rounded,
                color: Colors.white,
                size: 56,
              ),
              const SizedBox(height: 4),
              Text(
                course.access.hasAccess ? 'Ringkasan kelas' : 'Preview 10 detik',
                style: SirkuitTypography.labelMd(Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRequirementRow(
    SirkuitColors tokens, {
    required bool done,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          size: 22,
          color: done ? tokens.textSuccess : tokens.textTertiary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: SirkuitTypography.bodyMd(tokens.textPrimary)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _path(CourseActivity activity) {
    final segment = switch (activity.kind) {
      'quiz' => 'quizzes',
      'assignment' => 'assignments',
      _ => 'materials',
    };
    return '/courses/${activity.courseId}/modules/${activity.moduleId}/$segment/${activity.id}';
  }

  String _activityMessage(CourseActivity activity) {
    if (activity.kind == 'assignment' && activity.canOpen) {
      if (activity.completed) {
        return 'Tugas lulus · lihat hasil penilaian';
      }
      if (activity.returned) {
        return 'Tugas dikembalikan · perlu revisi dan kirim ulang';
      }
      if (activity.pendingReview) {
        return 'Tugas terkirim · menunggu review instruktur';
      }
      return activity.required
          ? 'Tugas praktik · wajib'
          : 'Tugas praktik · opsional';
    }
    if (activity.kind == 'quiz' && activity.canOpen) {
      return activity.completed
          ? 'Kuis lulus · lihat hasil'
          : 'Kuis · mulai atau lanjutkan percobaan';
    }
    if (activity.canOpen && activity.materialType == 'pdf_document') {
      return activity.completed
          ? 'Bacaan selesai · buka kembali'
          : 'Bacaan PDF · mulai atau lanjutkan';
    }
    if (activity.canOpen &&
        ['text_content', 'external_link'].contains(activity.materialType)) {
      if (activity.completed) return 'Materi selesai · buka kembali';
      final label = activity.materialType == 'text_content'
          ? 'Bacaan teks'
          : 'Tautan eksternal';
      return '$label · ${activity.required ? 'wajib' : 'opsional'}';
    }
    if (activity.canOpen) {
      if (activity.completed) return 'Video selesai · dapat ditonton kembali';
      if (activity.progressPercent != null && activity.progressPercent! > 0) {
        return 'Lanjutkan video · tersimpan ${activity.progressPercent!.toStringAsFixed(1)}%';
      }
      return activity.required ? 'Video · wajib' : 'Video · opsional';
    }
    return switch (activity.reason) {
      'prerequisite_incomplete' => 'Selesaikan aktivitas wajib sebelumnya.',
      'document_not_ready' =>
        'Dokumen belum siap; pengelola perlu memeriksa berkas.',
      'reader_unavailable' => 'Pembaca materi ini belum tersedia di aplikasi.',
      'quiz_attempt_unavailable' =>
        'Kuis belum tersedia sampai integrasi percobaan server selesai.',
      _ => accessMessage(activity.reason),
    };
  }
}
