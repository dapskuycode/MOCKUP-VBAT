import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/safe_link.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../data/repositories/course_repository_impl.dart';
import '../../domain/entities/course_entity.dart';
import '../../domain/repositories/course_repository.dart';
import '../bloc/course_cubit.dart';
import '../bloc/course_state.dart';

CourseRepository defaultCourseRepository() =>
    CourseRepositoryImpl(apiClient: ApiClient(dio: Dio()));

/// Classes have no category of their own; the server derives it the same way.
String courseCategory(Object? type) => switch (type) {
  'android' => 'Android',
  'iphone' => 'iPhone',
  'hardware_solution' => 'Hardware Solution',
  _ => 'Umum',
};

String accessMessage(String state) => switch (state) {
  'accessible' => 'Akses aktif',
  'expired' => 'Masa akses berakhir',
  'revoked' => 'Akses dicabut',
  'not_started' => 'Masa akses belum dimulai',
  'locked_prerequisite' ||
  'prerequisite_unavailable' => 'Prasyarat belum dapat diverifikasi',
  'email_unverified' => 'Akun alumni Anda menunggu konfirmasi admin',
  _ => 'Paket kelas belum dimiliki',
};

String courseAccessMessage(CourseAccess access) =>
    accessMessage(access.awaitsConfirmation ? access.reason : access.state);

/// Picture of a class or material; an icon when the server has none.
class CourseThumbnail extends StatelessWidget {
  final String url;
  const CourseThumbnail({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: ThemeManager.tokens(context).bgMuted,
      child: const Center(child: SirkuitIcon(SirkuitIconName.course, size: 24)),
    );
    if (!url.startsWith('http')) return placeholder;
    return Image.network(
      url,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}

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
    final bool isDark = ThemeManager.isDark(context);
    final bool hasAccess = course.access.hasAccess;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      decoration: BoxDecoration(
        color: hasAccess ? tokens.bgBrandSubtle : tokens.bgPromoSubtle,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: isDark
            ? Border.all(
                color: hasAccess
                    ? tokens.textBrand.withValues(alpha: 0.25)
                    : tokens.statusWarning.withValues(alpha: 0.3),
              )
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (hasAccess)
            const SirkuitIcon(SirkuitIconName.shieldCheck, size: 28)
          else
            Icon(
              Icons.lock_rounded,
              color: tokens.textWarning,
              size: 28,
            ),
          const SizedBox(width: SirkuitSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  courseAccessMessage(course.access),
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
                if (course.access.awaitsConfirmation) ...[
                  const SizedBox(height: SirkuitSpacing.s12),
                  SirkuitButton(
                    label: 'Hubungi admin',
                    onPressed: () => SafeLink.openSupport(context),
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

/// Bottom sheet `02i Hardware Solution terkunci · sheet · overlay` (Figma `134:6485`).
class HardwareLockedSheet extends StatelessWidget {
  final String prerequisiteTitle;
  final String description;
  final String? progressLabel;
  final double? progressRatio;
  final String ctaLabel;
  final VoidCallback onCta;
  final bool isDialog;

  const HardwareLockedSheet({
    super.key,
    required this.prerequisiteTitle,
    required this.description,
    this.progressLabel,
    this.progressRatio,
    required this.ctaLabel,
    required this.onCta,
    this.isDialog = false,
  });

  static Future<void> show(
    BuildContext context, {
    required String prerequisiteTitle,
    required String description,
    String? progressLabel,
    double? progressRatio,
    required String ctaLabel,
    required VoidCallback onCta,
  }) {
    final bool isTablet =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.compactMax;
    if (isTablet) {
      return showDialog<void>(
        context: context,
        barrierColor: const Color(0x9E0F141C),
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: HardwareLockedSheet(
              prerequisiteTitle: prerequisiteTitle,
              description: description,
              progressLabel: progressLabel,
              progressRatio: progressRatio,
              ctaLabel: ctaLabel,
              onCta: onCta,
              isDialog: true,
            ),
          ),
        ),
      );
    }
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x9E0F141C),
      builder: (_) => HardwareLockedSheet(
        prerequisiteTitle: prerequisiteTitle,
        description: description,
        progressLabel: progressLabel,
        progressRatio: progressRatio,
        ctaLabel: ctaLabel,
        onCta: onCta,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final bool stackActions =
        !isDialog || MediaQuery.textScalerOf(context).scale(1) > 1.35;
    final Widget primaryCta = SizedBox(
      width: stackActions ? double.infinity : null,
      height: 48,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: tokens.actionPrimary,
          foregroundColor: tokens.actionOnPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          ),
        ),
        onPressed: () {
          Navigator.of(context).pop();
          onCta();
        },
        child: Text(
          ctaLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: SirkuitTypography.labelLg(tokens.actionOnPrimary)
              .copyWith(fontWeight: FontWeight.w700),
        ),
      ),
    );
    final Widget dismissBtn = SizedBox(
      width: stackActions ? double.infinity : null,
      height: 48,
      child: isDialog
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.textBrand,
                side: BorderSide(color: tokens.borderDefault),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Nanti saja',
                style: SirkuitTypography.labelLg(tokens.textBrand)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            )
          : TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Nanti saja',
                style: SirkuitTypography.labelLg(tokens.textBrand)
                    .copyWith(fontWeight: FontWeight.w700),
              ),
            ),
    );

    return Material(
      color: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: isDialog
            ? BorderRadius.circular(SirkuitSpacing.r24)
            : const BorderRadius.vertical(
                top: Radius.circular(SirkuitSpacing.r24),
              ),
        side: (isDialog && isDark)
            ? BorderSide(color: tokens.borderDefault)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isDialog ? 24 : 20,
            isDialog ? 24 : 14,
            isDialog ? 24 : 20,
            24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (!isDialog) ...[
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.borderDefault,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              Container(
                width: 80,
                height: 80,
                decoration: const BoxDecoration(
                  color: Color(0xFF0F1729),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: const [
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
                    size: 28,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Hardware Solution masih terkunci',
                textAlign: TextAlign.center,
                style: SirkuitTypography.titleMd(tokens.textPrimary).copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.bgCanvas,
                  borderRadius: BorderRadius.circular(14),
                  border: isDark ? Border.all(color: tokens.borderDefault) : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            prerequisiteTitle,
                            style: SirkuitTypography.labelLg(tokens.textPrimary)
                                .copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        if (progressLabel != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            progressLabel!,
                            style: SirkuitTypography.labelMd(
                              tokens.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (progressRatio ?? 0.0).clamp(0.0, 1.0),
                        minHeight: 8,
                        color: tokens.actionPrimary,
                        backgroundColor: tokens.bgMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (stackActions) ...[
                primaryCta,
                const SizedBox(height: 6),
                dismissBtn,
              ] else
                Row(
                  children: [
                    Expanded(child: dismissBtn),
                    const SizedBox(width: 12),
                    Expanded(child: primaryCta),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
