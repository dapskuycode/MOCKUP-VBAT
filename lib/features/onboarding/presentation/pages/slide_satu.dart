import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class SlideSatu extends StatelessWidget {
  const SlideSatu({super.key});

  @override
  Widget build(BuildContext context) {
    return const _OnboardingSlideView(
      imagePath: 'assets/images/onboarding1.png',
      title: 'Belajar servis HP dari ahlinya',
      subtitle: 'Video materi wajib, kuis, dan e-sertifikat resmi VBAT.',
    );
  }
}

class _OnboardingSlideView extends StatelessWidget {
  final String imagePath;
  final String title;
  final String subtitle;

  const _OnboardingSlideView({
    required this.imagePath,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);

    final illustration = Center(
      child: Container(
        width: 240,
        height: 240,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.bgBrandSubtle,
          border: Border.all(
            color: tokens.borderDefault,
            width: 2,
          ),
        ),
        child: ClipOval(
          child: Image.asset(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.school_rounded,
              size: 72,
              color: tokens.textBrand,
            ),
          ),
        ),
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool wide = constraints.maxWidth >= SirkuitBreakpoints.compactMax;
        if (wide) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s24),
            child: Center(
              child: SirkuitSplitLayout(
                breakpoint: SirkuitBreakpoints.compactMax,
                primaryFlex: 5,
                secondaryFlex: 5,
                primary: illustration,
                secondary: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: SirkuitTypography.titleLg(tokens.textPrimary)),
                    const SizedBox(height: SirkuitSpacing.s12),
                    Text(
                      subtitle,
                      style: SirkuitTypography.bodyLg(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              illustration,
              const SizedBox(height: SirkuitSpacing.s32),
              Text(
                title,
                textAlign: TextAlign.center,
                style: SirkuitTypography.titleLg(tokens.textPrimary),
              ),
              const SizedBox(height: SirkuitSpacing.s12),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
            ],
          ),
        );
      },
    );
  }
}
