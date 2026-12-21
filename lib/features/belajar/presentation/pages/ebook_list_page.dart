import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../../../core/widgets/sirkuit_state_view.dart';
import '../../domain/entities/course_entity.dart';
import '../../domain/repositories/course_repository.dart';
import '../widgets/course_widgets.dart';

typedef _Ebook = ({CourseEntity course, CourseActivity material});

/// The PDF modules of every class this user has access to.
class EbookListPage extends StatefulWidget {
  final CourseRepository? repository;
  const EbookListPage({super.key, this.repository});

  @override
  State<EbookListPage> createState() => _EbookListPageState();
}

class _EbookListPageState extends State<EbookListPage> {
  late final CourseRepository _repository =
      widget.repository ?? defaultCourseRepository();
  List<_Ebook>? _ebooks;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _ebooks = null;
      _error = null;
    });
    try {
      final ebooks = await _fetch();
      if (mounted) setState(() => _ebooks = ebooks);
    } on String catch (message) {
      if (mounted) setState(() => _error = message);
    }
  }

  Future<List<_Ebook>> _fetch() async {
    final courses = <CourseEntity>[];
    for (var page = 1, last = 1; page <= last; page++) {
      final result = await _repository.getCourses(page: page);
      result.fold((failure) => throw failure.message, (data) {
        last = data.lastPage;
        courses.addAll(data.courses.where((c) => c.access.hasAccess));
      });
    }
    final syllabi = await Future.wait(
      courses.map((c) => _repository.getSyllabus(c.id)),
    );
    return [
      for (final result in syllabi)
        ...result.fold(
          (failure) => throw failure.message,
          (syllabus) => [
            for (final module in syllabus.modules)
              for (final activity in module.activities)
                if (activity.materialType == 'pdf_document')
                  (course: syllabus.course, material: activity),
          ],
        ),
    ];
  }

  Future<void> _open(_Ebook ebook) async {
    await context.push(
      '/ebooks?id=${ebook.material.id}',
      extra: {
        'title': ebook.material.title,
        'isFreeClass': ebook.course.type == 'free_class',
      },
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final ebooks = _ebooks;
    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
        title: Text(
          'E-book',
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
      ),
      body: SafeArea(
        child: _error != null
            ? SirkuitStatePresets.serverError(message: _error, onRetry: _load)
            : ebooks == null
            ? const Center(child: CircularProgressIndicator())
            : ebooks.isEmpty
            ? SirkuitStateView(
                icon: SirkuitIconName.ebook,
                title: 'Belum ada e-book',
                description:
                    'Modul PDF dari kelas yang kamu miliki akan muncul di sini.',
                actionLabel: 'Lihat paket kelas',
                onAction: () => context.push('/pricelist'),
              )
            : SirkuitAdaptiveBody(
                maxWidth: 820,
                padding: EdgeInsets.zero,
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    itemCount: ebooks.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: SirkuitSpacing.s8),
                    itemBuilder: (_, i) => _buildRow(ebooks[i]),
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildRow(_Ebook ebook) {
    final material = ebook.material;
    final note = material.canOpen
        ? (material.completed ? 'Selesai dibaca' : null)
        : material.reason == 'document_not_ready'
        ? 'Dokumen sedang disiapkan'
        : 'Selesaikan materi sebelumnya dulu';
    return SirkuitLessonRow(
      title: material.title,
      subtitle: [ebook.course.title, ?note].join(' · '),
      state: !material.canOpen
          ? SirkuitLessonState.locked
          : material.completed
          ? SirkuitLessonState.done
          : SirkuitLessonState.available,
      onTap: () => _open(ebook),
    );
  }
}
