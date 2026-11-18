import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/theme_manager.dart';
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

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: ThemeManager.isDark(context)
        ? ThemeManager.darkBg
        : const Color(0xFFF5F7FA),
    appBar: widget.showAppBar ? AppBar(title: const Text('Kelas Saya')) : null,
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Belajar di VBAT',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ActionChip(
                      label: const Text('Bacaan offline'),
                      onPressed: () => context.push('/offline-library'),
                    ),
                    ChoiceChip(
                      label: const Text('Kelas Saya'),
                      selected: _scope == 'mine',
                      onSelected: (_) {
                        setState(() => _scope = 'mine');
                        _cubit.fetchCourses(scope: _scope);
                      },
                    ),
                    ChoiceChip(
                      label: const Text('Katalog'),
                      selected: _scope == 'catalog',
                      onSelected: (_) {
                        setState(() => _scope = 'catalog');
                        _cubit.fetchCourses(scope: _scope);
                      },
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
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(16),
                    children: [
                      for (final course in result.courses)
                        Card(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            leading: Icon(
                              course.access.hasAccess
                                  ? Icons.school_outlined
                                  : Icons.lock_outline,
                            ),
                            title: Text(course.title),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                '${course.totalModules} modul · ${course.totalMaterials} materi\n${accessMessage(course.access.state)}',
                              ),
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => context.push('/courses/${course.id}'),
                          ),
                        ),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        alignment: WrapAlignment.spaceBetween,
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
                          Text('${result.page} / ${result.lastPage}'),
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
