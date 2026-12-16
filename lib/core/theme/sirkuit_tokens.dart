import 'package:flutter/material.dart';

/// Token warna resmi Design System "Sirkuit" v1 (Figma Foundations 7:834 & 7:949).
class SirkuitColors {
  final Color bgCanvas;
  final Color bgSurface;
  final Color bgSurfaceRaised;
  final Color bgBrand;
  final Color bgBrandSubtle;
  final Color bgPromoSubtle;
  final Color bgMuted;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color textOnBrand;
  final Color textBrand;
  final Color textPrice;
  final Color textSuccess;
  final Color textWarning;
  final Color textDanger;
  final Color textDisabled;

  final Color borderDefault;
  final Color borderStrong;
  final Color borderInput;

  final Color actionPrimary;
  final Color actionOnPrimary;
  final Color actionPrimaryPressed;
  final Color actionDisabled;

  final Color progressTrack;
  final Color progressFill;
  final Color progressDone;

  final Color badgePromo;
  final Color badgeOnPromo;

  final Color statusSuccess;
  final Color statusWarning;
  final Color statusDanger;

  const SirkuitColors({
    required this.bgCanvas,
    required this.bgSurface,
    required this.bgSurfaceRaised,
    required this.bgBrand,
    required this.bgBrandSubtle,
    required this.bgPromoSubtle,
    required this.bgMuted,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.textOnBrand,
    required this.textBrand,
    required this.textPrice,
    required this.textSuccess,
    required this.textWarning,
    required this.textDanger,
    required this.textDisabled,
    required this.borderDefault,
    required this.borderStrong,
    required this.borderInput,
    required this.actionPrimary,
    required this.actionOnPrimary,
    required this.actionPrimaryPressed,
    required this.actionDisabled,
    required this.progressTrack,
    required this.progressFill,
    required this.progressDone,
    required this.badgePromo,
    required this.badgeOnPromo,
    required this.statusSuccess,
    required this.statusWarning,
    required this.statusDanger,
  });

  static const SirkuitColors light = SirkuitColors(
    bgCanvas: Color(0xFFF5F7FA),
    bgSurface: Color(0xFFFFFFFF),
    bgSurfaceRaised: Color(0xFFFFFFFF),
    bgBrand: Color(0xFF1B4F9B),
    bgBrandSubtle: Color(0xFFEEF4FC),
    bgPromoSubtle: Color(0xFFFFE8D6),
    bgMuted: Color(0xFFF1F5F9),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF475569),
    textTertiary: Color(0xFF5E6C82),
    textOnBrand: Color(0xFFFFFFFF),
    textBrand: Color(0xFF1B4F9B),
    textPrice: Color(0xFFC2510A),
    textSuccess: Color(0xFF047857),
    textWarning: Color(0xFFB45309),
    textDanger: Color(0xFFB91C1C),
    textDisabled: Color(0xFF94A3B8),
    borderDefault: Color(0xFFE2E8F0),
    borderStrong: Color(0xFFCBD5E1),
    borderInput: Color(0xFF7C8AA0),
    actionPrimary: Color(0xFF1B4F9B),
    actionOnPrimary: Color(0xFFFFFFFF),
    actionPrimaryPressed: Color(0xFF163F7C),
    actionDisabled: Color(0xFFE2E8F0),
    progressTrack: Color(0xFFE2E8F0),
    progressFill: Color(0xFF1B4F9B),
    progressDone: Color(0xFF10B981),
    badgePromo: Color(0xFFFD761A),
    badgeOnPromo: Color(0xFF1A0B00),
    statusSuccess: Color(0xFF10B981),
    statusWarning: Color(0xFFF59E0B),
    statusDanger: Color(0xFFEF4444),
  );

  static const SirkuitColors dark = SirkuitColors(
    bgCanvas: Color(0xFF0F141C),
    bgSurface: Color(0xFF171D28),
    bgSurfaceRaised: Color(0xFF1E2430),
    bgBrand: Color(0xFF0A1F40),
    bgBrandSubtle: Color(0xFF10305E),
    bgPromoSubtle: Color(0xFF3A1F0A),
    bgMuted: Color(0xFF1E2430),
    textPrimary: Color(0xFFF1F5F9),
    textSecondary: Color(0xFF94A3B8),
    textTertiary: Color(0xFF94A3B8),
    textOnBrand: Color(0xFFFFFFFF),
    textBrand: Color(0xFF7BA6E2),
    textPrice: Color(0xFFFF9A52),
    textSuccess: Color(0xFF34D399),
    textWarning: Color(0xFFFBBF24),
    textDanger: Color(0xFFF87171),
    textDisabled: Color(0xFF64748B),
    borderDefault: Color(0xFF2D3748),
    borderStrong: Color(0xFF475569),
    borderInput: Color(0xFF64748B),
    actionPrimary: Color(0xFF7BA6E2),
    actionOnPrimary: Color(0xFF0F141C),
    actionPrimaryPressed: Color(0xFFADC8EE),
    actionDisabled: Color(0xFF2D3748),
    progressTrack: Color(0xFF2D3748),
    progressFill: Color(0xFF7BA6E2),
    progressDone: Color(0xFF34D399),
    badgePromo: Color(0xFFFD761A),
    badgeOnPromo: Color(0xFF1A0B00),
    statusSuccess: Color(0xFF34D399),
    statusWarning: Color(0xFFFBBF24),
    statusDanger: Color(0xFFF87171),
  );

  // Warna tier mitra (konstan pada Light & Dark)
  static const Color tierDiamond = Color(0xFF38BDF8);
  static const Color tierGold = Color(0xFFF5B301);
  static const Color tierSilver = Color(0xFFA8B3C2);
  static const Color tierBronze = Color(0xFFC07A3E);

  static SirkuitColors of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

/// Skala tipografi resmi "Sirkuit" v1 (Figma Foundations 7:1064).
class SirkuitTypography {
  static const String fontFamily = 'PlusJakartaSans';

  static TextStyle _base({
    required double size,
    required double lineHeight,
    required FontWeight weight,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: fontFamily,
      fontSize: size,
      height: lineHeight / size,
      fontWeight: weight,
      letterSpacing: 0,
      color: color,
    );
  }

  static TextStyle display([Color? color]) =>
      _base(size: 28, lineHeight: 36, weight: FontWeight.w700, color: color);

  static TextStyle titleLg([Color? color]) =>
      _base(size: 22, lineHeight: 28, weight: FontWeight.w700, color: color);

  static TextStyle titleMd([Color? color]) =>
      _base(size: 18, lineHeight: 24, weight: FontWeight.w600, color: color);

  static TextStyle titleSm([Color? color]) =>
      _base(size: 16, lineHeight: 22, weight: FontWeight.w600, color: color);

  static TextStyle bodyLg([Color? color]) =>
      _base(size: 16, lineHeight: 24, weight: FontWeight.w400, color: color);

  static TextStyle bodyMd([Color? color]) =>
      _base(size: 14, lineHeight: 20, weight: FontWeight.w400, color: color);

  static TextStyle bodySm([Color? color]) =>
      _base(size: 12, lineHeight: 16, weight: FontWeight.w400, color: color);

  static TextStyle labelLg([Color? color]) =>
      _base(size: 14, lineHeight: 20, weight: FontWeight.w600, color: color);

  static TextStyle labelMd([Color? color]) =>
      _base(size: 12, lineHeight: 16, weight: FontWeight.w600, color: color);

  static TextStyle labelSm([Color? color]) =>
      _base(size: 11, lineHeight: 14, weight: FontWeight.w600, color: color);

  static TextStyle priceMd([Color? color]) =>
      _base(size: 16, lineHeight: 20, weight: FontWeight.w700, color: color);

  static TextStyle priceLg([Color? color]) =>
      _base(size: 22, lineHeight: 28, weight: FontWeight.w700, color: color);

  static TextTheme textTheme(SirkuitColors c) {
    return TextTheme(
      displaySmall: display(c.textPrimary),
      headlineMedium: titleLg(c.textPrimary),
      headlineSmall: titleLg(c.textPrimary),
      titleLarge: titleMd(c.textPrimary),
      titleMedium: titleSm(c.textPrimary),
      titleSmall: labelLg(c.textPrimary),
      bodyLarge: bodyLg(c.textPrimary),
      bodyMedium: bodyMd(c.textPrimary),
      bodySmall: bodySm(c.textSecondary),
      labelLarge: labelLg(c.textPrimary),
      labelMedium: labelMd(c.textSecondary),
      labelSmall: labelSm(c.textTertiary),
    );
  }
}

/// Skala spacing 4-pt, radius, dan breakpoint responsif (Figma Foundations 7:1102).
class SirkuitSpacing {
  static const double s0 = 0;
  static const double s2 = 2;
  static const double s4 = 4;
  static const double s8 = 8;
  static const double s12 = 12;
  static const double s16 = 16;
  static const double s20 = 20;
  static const double s24 = 24;
  static const double s32 = 32;
  static const double s40 = 40;
  static const double s48 = 48;
  static const double s64 = 64;

  static const double r4 = 4;
  static const double r8 = 8;
  static const double r12 = 12;
  static const double r16 = 16;
  static const double r24 = 24;
  static const double rFull = 999;

  static const double minTouchTarget = 48;
}

enum SirkuitSizeClass { compact, medium, expanded, large }

class SirkuitBreakpoints {
  static const double compactMax = 600;
  static const double mediumMax = 840;
  static const double expandedMax = 1200;
  static const double contentMaxWidth = 1200;

  static SirkuitSizeClass ofWidth(double width) {
    if (width < compactMax) return SirkuitSizeClass.compact;
    if (width < mediumMax) return SirkuitSizeClass.medium;
    if (width < expandedMax) return SirkuitSizeClass.expanded;
    return SirkuitSizeClass.large;
  }

  static bool useNavRail(double width) => width >= compactMax;

  static int productColumns(double width) {
    if (width < compactMax) return 2;
    if (width < mediumMax) return 3;
    if (width < expandedMax) return 4;
    return 5;
  }

  static int courseColumns(double width) {
    if (width < compactMax) return 2;
    if (width < mediumMax) return 2;
    return 3;
  }
}

/// Shadow standar Design System "Sirkuit" v1 (Figma `shadow/1`).
class SirkuitShadows {
  static List<BoxShadow> card(bool isDark) {
    return const [
      BoxShadow(
        color: Color(0x1A0F172A),
        blurRadius: 3,
        offset: Offset(0, 1),
      ),
      BoxShadow(
        color: Color(0x0F0F172A),
        blurRadius: 2,
        offset: Offset(0, 1),
      ),
    ];
  }

  static List<BoxShadow> prominentNavCta(
    SirkuitColors tokens, {
    required bool isSelected,
    required bool isDark,
  }) {
    return [
      BoxShadow(
        color: tokens.actionPrimary.withValues(
          alpha: isSelected ? (isDark ? 0.42 : 0.34) : (isDark ? 0.24 : 0.16),
        ),
        blurRadius: isSelected ? 14 : 10,
        offset: const Offset(0, 4),
      ),
    ];
  }
}
