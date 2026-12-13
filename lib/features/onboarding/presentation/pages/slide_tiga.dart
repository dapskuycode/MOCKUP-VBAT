import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class SlideTiga extends StatelessWidget {
  const SlideTiga({super.key});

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
            'assets/images/onboarding3.png',
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Icon(
              Icons.forum_rounded,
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
                    Text(
                      'Gabung komunitas teknisi VBAT',
                      style: SirkuitTypography.titleLg(tokens.textPrimary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    Text(
                      'Diskusi kasus kerusakan, berbagi tips, dan bangun jaringan profesional di forum teknisi terbesar.',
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
                'Gabung komunitas teknisi VBAT',
                textAlign: TextAlign.center,
                style: SirkuitTypography.titleLg(tokens.textPrimary),
              ),
              const SizedBox(height: SirkuitSpacing.s12),
              Text(
                'Diskusi kasus kerusakan, berbagi tips, dan bangun jaringan profesional di forum teknisi terbesar.',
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
