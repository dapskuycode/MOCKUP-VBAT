import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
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
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.all(SirkuitSpacing.s16),
          padding: const EdgeInsets.all(SirkuitSpacing.s24),
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
            border: Border.all(color: tokens.borderDefault),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message,
                style: SirkuitTypography.bodyLg(tokens.textPrimary),
              ),
              if (button != null) ...[
                const SizedBox(height: SirkuitSpacing.s16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.actionPrimary,
                    foregroundColor: tokens.actionOnPrimary,
                    minimumSize: const Size(0, SirkuitSpacing.minTouchTarget),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    ),
                  ),
                  onPressed: onPressed,
                  child: Text(button!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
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
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool hasAccess = course.access.hasAccess;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      decoration: BoxDecoration(
        color: hasAccess ? tokens.bgBrandSubtle : tokens.bgPromoSubtle,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            hasAccess ? Icons.verified_user_rounded : Icons.lock_rounded,
            color: hasAccess ? tokens.textBrand : tokens.textWarning,
            size: 28,
          ),
          const SizedBox(width: SirkuitSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  accessMessage(course.access.state),
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                if (course.access.expiresAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Batas masa akses: ${course.access.expiresAt!.toLocal().toString().substring(0, 16)}',
                    style: SirkuitTypography.bodySm(tokens.textSecondary),
                  ),
                ],
                if (!hasAccess) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Silabus tetap dapat dilihat. Materi memerlukan akses yang sesuai.',
                    style: SirkuitTypography.bodySm(tokens.textSecondary),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
