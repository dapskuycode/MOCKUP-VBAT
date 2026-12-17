import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class SlideSatu extends StatelessWidget {
  const SlideSatu({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingSlideView(
      imagePath: 'assets/images/onboarding1.png',
      fallbackIcon: SirkuitIconName.gradcap,
      title: 'Belajar servis HP dari ahlinya',
      subtitle: 'Video materi wajib, kuis, dan e-sertifikat resmi VBAT.',
    );
  }
}

/// Shared responsive layout for S2 Onboarding slides aligned with Figma 16:1200.
class OnboardingSlideView extends StatelessWidget {
  final String imagePath;
  final SirkuitIconName fallbackIcon;
  final String title;
  final String subtitle;

  const OnboardingSlideView({
    super.key,
    required this.imagePath,
    required this.fallbackIcon,
    required this.title,
    required this.subtitle,
  });

  Widget _buildIllustration(SirkuitColors tokens, double size) {
    return Center(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.bgBrandSubtle,
        ),
        child: ClipOval(
          child: Image.asset(
            imagePath,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Center(
              child: SirkuitIcon(fallbackIcon, size: size * 0.28),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool wide = constraints.maxWidth >= SirkuitBreakpoints.compactMax;
        if (wide) {
          final double size = math
              .min(
                300.0,
                math.min(
                  constraints.maxWidth * 0.38,
                  constraints.maxHeight * 0.74,
                ),
              )
              .clamp(140.0, 300.0);

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s24),
            child: Center(
              child: SingleChildScrollView(
                child: SirkuitSplitLayout(
                  breakpoint: SirkuitBreakpoints.compactMax,
                  primaryFlex: 5,
                  secondaryFlex: 5,
                  primary: _buildIllustration(tokens, size),
                  secondary: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      Text(
                        subtitle,
                        style: SirkuitTypography.bodyLg(tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }

        final double maxCompactHeight =
            (constraints.maxHeight - 170).clamp(160.0, 300.0);
        final double compactSize = math
            .min(300.0, math.min(constraints.maxWidth - 48, maxCompactHeight))
            .clamp(160.0, 300.0);

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s24),
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildIllustration(tokens, compactSize),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.titleLg(tokens.textPrimary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.bodyLg(tokens.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
