import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/theme_manager.dart';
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
    return BlocBuilder<CourseCubit, CourseState>(
      bloc: _cubit,
      builder: (context, state) {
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
            body = RefreshIndicator(
              onRefresh: _cubit.retry,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    data.course.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  if (data.course.description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(data.course.description),
                    ),
                  const SizedBox(height: 12),
                  CourseAccessBanner(course: data.course),
                  const SizedBox(height: 16),
                  Text(
                    data.course.progressAvailable
                        ? 'Progres kelas: ${data.course.progressPercent!.toStringAsFixed(0)}% aktivitas wajib selesai.'
                        : 'Progres terverifikasi belum tersedia.',
                  ),
                  if (data.nextUnit?.canOpen == true)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                        onPressed: () => _open(_path(data.nextUnit!)),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Lanjutkan belajar'),
                      ),
                    ),
                  const SizedBox(height: 16),
                  if (modules.isEmpty)
                    const Text('Belum ada modul yang diterbitkan.'),
                  for (final module in modules) ...[
                    if (widget.moduleId == null)
                      Card(
                        child: ListTile(
                          title: Text(module.title),
                          subtitle: Text(
                            '${module.activities.length} aktivitas${module.progressPercent == null ? '' : ' · selesai ${module.progressPercent!.toStringAsFixed(0)}%'}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _open(
                            '/courses/${data.course.id}/modules/${module.id}',
                          ),
                        ),
                      )
                    else ...[
                      Text(
                        module.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      if (module.progressPercent != null)
                        Text(
                          'Progres modul: ${module.progressPercent!.toStringAsFixed(0)}%',
                        ),
                      if (module.description.isNotEmpty)
                        Text(module.description),
                      if (module.activities.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text('Belum ada materi yang diterbitkan.'),
                        ),
                      for (final activity in module.activities)
                        Card(
                          child: ListTile(
                            title: Text(activity.title),
                            subtitle: Text(_activityMessage(activity)),
                            leading: Icon(
                              activity.canOpen
                                  ? (activity.kind == 'quiz'
                                        ? Icons.quiz_outlined
                                        : activity.kind == 'assignment'
                                        ? Icons.assignment_outlined
                                        : Icons.play_circle_outline)
                                  : Icons.lock_outline,
                            ),
                            onTap: activity.canOpen
                                ? () => _open(_path(activity))
                                : null,
                          ),
                        ),
                    ],
                  ],
                ],
              ),
            );
          }
        }
        return Scaffold(
          backgroundColor: ThemeManager.isDark(context)
              ? ThemeManager.darkBg
              : const Color(0xFFF5F7FA),
          appBar: AppBar(title: Text(title)),
          body: SafeArea(child: body ?? const SizedBox.shrink()),
        );
      },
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
