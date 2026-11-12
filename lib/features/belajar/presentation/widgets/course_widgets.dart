import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../data/repositories/course_repository_impl.dart';
import '../../domain/entities/course_entity.dart';
import '../../domain/repositories/course_repository.dart';
import '../bloc/course_cubit.dart';
import '../bloc/course_state.dart';

CourseRepository defaultCourseRepository() =>
    CourseRepositoryImpl(apiClient: ApiClient(dio: Dio()));

String accessMessage(String state) => switch (state) {
  'accessible' => 'Akses aktif',
  'expired' => 'Masa akses berakhir',
  'revoked' => 'Akses dicabut',
  'not_started' => 'Masa akses belum dimulai',
  'locked_prerequisite' ||
  'prerequisite_unavailable' => 'Prasyarat belum dapat diverifikasi',
  _ => 'Paket kelas belum dimiliki',
};

class CourseNotice extends StatelessWidget {
  final String message;
  final String? button;
  final VoidCallback? onPressed;
  const CourseNotice({
    super.key,
    required this.message,
    this.button,
    this.onPressed,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message, style: Theme.of(context).textTheme.bodyLarge),
        if (button != null) ...[
          const SizedBox(height: 16),
          FilledButton(onPressed: onPressed, child: Text(button!)),
        ],
      ],
    ),
  );
}

Widget? courseRequestState(
  BuildContext context,
  CourseState state,
  CourseCubit cubit,
) {
  if (state is CourseSignedOut) {
    return CourseNotice(
      message: 'Masuk untuk melihat kelas dan akses akunmu.',
      button: 'Masuk',
      onPressed: () => context.push('/login'),
    );
  }
  if (state is CourseError) {
    return CourseNotice(
      message: state.message,
      button: 'Coba lagi',
      onPressed: cubit.retry,
    );
  }
  if (state is CourseInitial || state is CourseLoading) {
    return const Center(
      child: CircularProgressIndicator(semanticsLabel: 'Memuat kelas'),
    );
  }
  return null;
}

class CourseAccessBanner extends StatelessWidget {
  final CourseEntity course;
  const CourseAccessBanner({super.key, required this.course});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: ThemeManager.isDark(context)
          ? ThemeManager.darkCard
          : Colors.white,
      border: Border.all(color: const Color(0xFF737373)),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          accessMessage(course.access.state),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (course.access.expiresAt != null)
          Text(
            'Batas masa akses: ${course.access.expiresAt!.toLocal().toString().substring(0, 16)}',
          ),
        if (!course.access.hasAccess)
          const Text(
            'Silabus tetap dapat dilihat. Materi memerlukan akses yang sesuai.',
          ),
      ],
    ),
  );
}
