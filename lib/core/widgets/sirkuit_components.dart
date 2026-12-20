import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';

/// Variasi hue latar untuk `SirkuitIconTile` (Figma `25:316`).
enum SirkuitIconHue { blue, orange, green, amber, sky }

enum SirkuitIconTileSize { s36, s40, s48 }

/// Ubin ikon standar Figma `IconTile` (`25:316`) dengan adaptasi Light & Dark.
class SirkuitIconTile extends StatelessWidget {
  final SirkuitIconName icon;
  final SirkuitIconHue hue;
  final SirkuitIconTileSize size;

  const SirkuitIconTile({
    super.key,
    required this.icon,
    this.hue = SirkuitIconHue.blue,
    this.size = SirkuitIconTileSize.s48,
  });

  /// Warna latar ubin ikon resmi Figma (`25:316` Light & Dark).
  static Color tileBackground(SirkuitIconHue hue, bool isDark) {
    return switch (hue) {
      SirkuitIconHue.blue =>
        isDark ? const Color(0x2E4A84D4) : const Color(0xFFEEF4FC),
      SirkuitIconHue.orange =>
        isDark ? const Color(0x29FD761A) : const Color(0xFFFFF3EA),
      SirkuitIconHue.green =>
        isDark ? const Color(0x2910B981) : const Color(0xFFE8F8F1),
      SirkuitIconHue.amber =>
        isDark ? const Color(0x29F59E0B) : const Color(0xFFFEF5DC),
      SirkuitIconHue.sky =>
        isDark ? const Color(0x290EA5E9) : const Color(0xFFE7F6FE),
    };
  }

  @override
  Widget build(BuildContext context) {
    final bool isDark = ThemeManager.isDark(context);
    final double boxSize = switch (size) {
      SirkuitIconTileSize.s36 => 36,
      SirkuitIconTileSize.s40 => 40,
      SirkuitIconTileSize.s48 => 48,
    };
    final double iconSize = switch (size) {
      SirkuitIconTileSize.s36 => 20,
      SirkuitIconTileSize.s40 => 22,
      SirkuitIconTileSize.s48 => 28,
    };
    final double radius = switch (size) {
      SirkuitIconTileSize.s36 => 11,
      SirkuitIconTileSize.s40 => 12,
      SirkuitIconTileSize.s48 => 14,
    };

    return Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        color: tileBackground(hue, isDark),
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: SirkuitIcon(icon, size: iconSize),
    );
  }
}

enum SirkuitButtonVariant { primary, secondary, tertiary }

/// Tombol CTA standar Design System Sirkuit (Figma `Button` `2:14`, tinggi 48 dp).
class SirkuitButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final SirkuitButtonVariant variant;
  final Widget? leading;
  final bool expand;
  final bool isLoading;

  const SirkuitButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = SirkuitButtonVariant.primary,
    this.leading,
    this.expand = true,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool disabled = onPressed == null || isLoading;
    final VoidCallback? effectiveTap = isLoading ? null : onPressed;

    final Widget content = isLoading
        ? SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(
                variant == SirkuitButtonVariant.primary
                    ? tokens.actionOnPrimary
                    : tokens.textBrand,
              ),
            ),
          )
        : Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: SirkuitSpacing.s8),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
    );
    const padding = EdgeInsets.symmetric(horizontal: SirkuitSpacing.s20);

    final Widget button = switch (variant) {
      SirkuitButtonVariant.primary => ElevatedButton(
          onPressed: effectiveTap,
          style: ElevatedButton.styleFrom(
            backgroundColor:
                disabled ? tokens.actionDisabled : tokens.actionPrimary,
            disabledBackgroundColor: tokens.actionDisabled,
            foregroundColor:
                disabled ? tokens.textDisabled : tokens.actionOnPrimary,
            disabledForegroundColor: tokens.textDisabled,
            elevation: 0,
            shadowColor: Colors.transparent,
            minimumSize: const Size(0, SirkuitSpacing.minTouchTarget),
            fixedSize: const Size.fromHeight(SirkuitSpacing.minTouchTarget),
            padding: padding,
            shape: shape,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: SirkuitTypography.labelLg(tokens.actionOnPrimary),
          ),
          child: content,
        ),
      SirkuitButtonVariant.secondary => OutlinedButton(
          onPressed: effectiveTap,
          style: OutlinedButton.styleFrom(
            foregroundColor: disabled ? tokens.textDisabled : tokens.textBrand,
            disabledForegroundColor: tokens.textDisabled,
            side: BorderSide(
              color: disabled ? tokens.borderDefault : tokens.actionPrimary,
              width: 1.5,
            ),
            elevation: 0,
            minimumSize: const Size(0, SirkuitSpacing.minTouchTarget),
            fixedSize: const Size.fromHeight(SirkuitSpacing.minTouchTarget),
            padding: padding,
            shape: shape,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: SirkuitTypography.labelLg(tokens.textBrand),
          ),
          child: content,
        ),
      SirkuitButtonVariant.tertiary => TextButton(
          onPressed: effectiveTap,
          style: TextButton.styleFrom(
            foregroundColor: disabled ? tokens.textDisabled : tokens.textBrand,
            disabledForegroundColor: tokens.textDisabled,
            minimumSize: const Size(0, SirkuitSpacing.minTouchTarget),
            fixedSize: const Size.fromHeight(SirkuitSpacing.minTouchTarget),
            padding: padding,
            shape: shape,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            textStyle: SirkuitTypography.labelLg(tokens.textBrand),
          ),
          child: content,
        ),
    };

    return expand
        ? SizedBox(width: double.infinity, height: 48, child: button)
        : button;
  }
}

/// Chip filter standar Sirkuit (Figma `Chip` `2:19`).
class SirkuitChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const SirkuitChip({
    super.key,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final Color fillColor = selected
        ? (isDark ? tokens.bgBrandSubtle : tokens.actionPrimary)
        : tokens.bgSurface;
    final Color labelColor = selected
        ? (isDark ? tokens.textBrand : tokens.actionOnPrimary)
        : tokens.textSecondary;
    final Border? chipBorder = selected
        ? (isDark
            ? Border.all(color: tokens.textBrand.withValues(alpha: 0.35))
            : null)
        : Border.all(color: isDark ? tokens.borderDefault : tokens.borderStrong);

    return Material(
      color: fillColor,
      borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
            border: chipBorder,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SirkuitTypography.labelMd(labelColor),
          ),
        ),
      ),
    );
  }
}

enum SirkuitBadgeVariant { promo, premium, locked, newItem }

/// Badge kecil standar Figma `Badge` (`2:32`):
/// - `promo` (`BEST DEAL`): latar `#FD761A`, teks `#1A0B00`.
/// - `premium` (`PREMIUM`): latar `#1B4F9B`, teks `#FFFFFF`.
/// - `locked` (`TERKUNCI`): latar `bgMuted`, border `1px borderStrong`, teks `textSecondary`.
/// - `newItem` (`BARU`): latar `#10B981`, teks `#1A0B00`.
class SirkuitBadge extends StatelessWidget {
  final String label;
  final SirkuitBadgeVariant variant;

  const SirkuitBadge({
    super.key,
    required this.label,
    this.variant = SirkuitBadgeVariant.promo,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final (Color bg, Color fg, Border? border) = switch (variant) {
      SirkuitBadgeVariant.promo => (
        tokens.badgePromo,
        tokens.badgeOnPromo,
        null,
      ),
      SirkuitBadgeVariant.premium => (
        tokens.bgBrand,
        tokens.textOnBrand,
        null,
      ),
      SirkuitBadgeVariant.locked => (
        tokens.bgMuted,
        tokens.textSecondary,
        Border.all(color: tokens.borderStrong),
      ),
      SirkuitBadgeVariant.newItem => (
        tokens.statusSuccess,
        tokens.badgeOnPromo,
        null,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
        border: border,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: SirkuitTypography.labelSm(fg),
      ),
    );
  }
}

enum SirkuitStatusKind { success, pending, review, failed }

/// Pill status standar Sirkuit (Figma `StatusPill` `2:45`).
class SirkuitStatusPill extends StatelessWidget {
  final SirkuitStatusKind status;
  final String? customLabel;

  const SirkuitStatusPill({
    super.key,
    required this.status,
    this.customLabel,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final (Color border, Color fg, IconData icon, String defaultLabel) =
        switch (status) {
      SirkuitStatusKind.success => (
        tokens.statusSuccess,
        tokens.textSuccess,
        Icons.check_circle_rounded,
        'Lulus',
      ),
      SirkuitStatusKind.pending => (
        tokens.statusWarning,
        tokens.textWarning,
        Icons.schedule_rounded,
        'Menunggu pembayaran',
      ),
      SirkuitStatusKind.review => (
        tokens.actionPrimary,
        tokens.textBrand,
        Icons.rate_review_rounded,
        'Menunggu penilaian',
      ),
      SirkuitStatusKind.failed => (
        tokens.statusDanger,
        tokens.textDanger,
        Icons.cancel_rounded,
        'Belum lulus',
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: fg),
          const SizedBox(width: 6),
          Text(
            customLabel ?? defaultLabel,
            style: SirkuitTypography.labelMd(fg),
          ),
        ],
      ),
    );
  }
}

/// Progress bar standar Sirkuit (Figma `ProgressBar` `2:64`).
class SirkuitProgressBar extends StatelessWidget {
  final double progress;
  final double height;

  const SirkuitProgressBar({
    super.key,
    required this.progress,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final clamped = progress.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: LinearProgressIndicator(
        value: clamped,
        minHeight: height,
        backgroundColor: tokens.progressTrack,
        valueColor: AlwaysStoppedAnimation<Color>(
          clamped >= 1.0 ? tokens.progressDone : tokens.progressFill,
        ),
      ),
    );
  }
}

/// Kartu produk tunggal standar Figma `ProductCard` (`49:1302`).
class SirkuitProductCard extends StatelessWidget {
  /// Rasio aspek grid seragam di seluruh layar (Beranda, Belanja, Best Deal,
  /// Event Diskon, Detail Produk, Kunjungi Toko, Pencarian) agar tinggi kartu
  /// tidak kepanjangan atau menyisakan ruang kosong berlebih.
  static double gridAspectRatio(BuildContext context) {
    final bool largeText = MediaQuery.textScalerOf(context).scale(14) > 16;
    return largeText ? 0.48 : 0.56;
  }

  /// Satu placeholder gambar seragam di seluruh kartu produk (`K2`).
  static Widget placeholder(BuildContext context, {double iconSize = 32}) {
    final tokens = ThemeManager.tokens(context);
    return Container(
      color: tokens.bgMuted,
      alignment: Alignment.center,
      child: SirkuitIcon(SirkuitIconName.box, size: iconSize),
    );
  }

  final String title;
  final String price;
  final String? originalPrice;
  final String? discountLabel;
  final String? ratingInfo;
  final String? storeName;
  final String? storeTier;
  final TierIconSource? storeTierIcon;
  final Widget image;
  final Widget? topRightOverlay;
  final VoidCallback? onTap;
  final bool compact;

  const SirkuitProductCard({
    super.key,
    required this.title,
    required this.price,
    required this.image,
    this.originalPrice,
    this.discountLabel,
    this.ratingInfo,
    this.storeName,
    this.storeTier,
    this.storeTierIcon,
    this.topRightOverlay,
    this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);

    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
        boxShadow: SirkuitShadows.card(isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    image,
                    if (discountLabel != null && discountLabel!.isNotEmpty)
                      Positioned(
                        top: SirkuitSpacing.s8,
                        left: SirkuitSpacing.s8,
                        child: SirkuitBadge(
                          label: discountLabel!,
                          variant: SirkuitBadgeVariant.promo,
                        ),
                      ),
                    if (topRightOverlay != null)
                      Positioned(
                        top: SirkuitSpacing.s8,
                        right: SirkuitSpacing.s8,
                        child: topRightOverlay!,
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    compact ? SirkuitSpacing.s8 : 10,
                    SirkuitSpacing.s8,
                    compact ? SirkuitSpacing.s8 : 10,
                    10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: compact ? 0 : 36,
                        ),
                        child: Text(
                          title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.bodySm(tokens.textPrimary)
                              .copyWith(
                                fontSize: compact ? 12 : 13,
                                height: compact ? 16 / 12 : 18 / 13,
                              ),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s4),
                      Wrap(
                        spacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            price,
                            style: SirkuitTypography.priceMd(tokens.textPrice)
                                .copyWith(fontSize: compact ? 14 : 15),
                          ),
                          if (originalPrice != null &&
                              originalPrice!.isNotEmpty)
                            Text(
                              originalPrice!,
                              style: SirkuitTypography.bodySm(
                                tokens.textTertiary,
                              ).copyWith(
                                fontSize: 11,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                      if (ratingInfo != null && ratingInfo!.isNotEmpty) ...[
                        const SizedBox(height: SirkuitSpacing.s4),
                        Row(
                          children: [
                            const SirkuitIcon(SirkuitIconName.star, size: 12),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                ratingInfo!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SirkuitTypography.bodySm(
                                  tokens.textSecondary,
                                ).copyWith(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (storeName != null && storeName!.isNotEmpty) ...[
                        const Spacer(),
                        Row(
                          children: [
                            if (storeTier != null && storeTier!.isNotEmpty) ...[
                              SponsorTierBadge(
                                rawTier: storeTier!,
                                size: TierBadgeSize.s,
                                iconOnly: true,
                                iconSource: storeTierIcon,
                              ),
                              const SizedBox(width: 4),
                            ],
                            Expanded(
                              child: Text(
                                storeName!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: SirkuitTypography.bodySm(
                                  tokens.textSecondary,
                                ).copyWith(fontSize: 11),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Input form standar Design System Sirkuit (Figma `TextField` `9:26`, tinggi 48 dp).
class SirkuitTextField extends StatelessWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hintText;
  final String? helperText;
  final String? errorText;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onFieldSubmitted;
  final bool enabled;
  final int maxLines;

  const SirkuitTextField({
    super.key,
    this.controller,
    this.label,
    this.hintText,
    this.helperText,
    this.errorText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.validator,
    this.onChanged,
    this.onFieldSubmitted,
    this.enabled = true,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: SirkuitTypography.labelMd(tokens.textSecondary),
          ),
          const SizedBox(height: 6),
        ],
        TextFormField(
          controller: controller,
          obscureText: obscureText,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          validator: validator,
          onChanged: onChanged,
          onFieldSubmitted: onFieldSubmitted,
          enabled: enabled,
          maxLines: maxLines,
          style: SirkuitTypography.bodyMd(tokens.textPrimary),
          decoration: InputDecoration(
            hintText: hintText,
            hintStyle: SirkuitTypography.bodyMd(tokens.textTertiary),
            helperText: helperText,
            helperStyle: SirkuitTypography.bodySm(tokens.textTertiary),
            errorText: errorText,
            errorStyle: SirkuitTypography.bodySm(tokens.textDanger),
            prefixIcon: prefixIcon,
            suffixIcon: suffixIcon,
            filled: true,
            fillColor: tokens.bgSurface,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.borderInput),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.borderInput),
            ),
            disabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.borderDefault),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.actionPrimary, width: 2),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.statusDanger, width: 2),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.statusDanger, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

enum SirkuitLessonState { done, current, available, locked }

/// Baris silabus standar Figma `LessonRow` (`2:85`).
class SirkuitLessonRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final SirkuitLessonState state;
  final VoidCallback? onTap;
  final Widget? trailing;

  const SirkuitLessonRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.state = SirkuitLessonState.available,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final (IconData icon, Color iconColor, Color bgColor, Color titleColor) =
        switch (state) {
      SirkuitLessonState.done => (
        Icons.check_circle_rounded,
        tokens.textSuccess,
        tokens.bgSurface,
        tokens.textPrimary,
      ),
      SirkuitLessonState.current => (
        Icons.play_circle_filled_rounded,
        tokens.textBrand,
        tokens.bgBrandSubtle,
        tokens.textPrimary,
      ),
      SirkuitLessonState.available => (
        Icons.radio_button_unchecked_rounded,
        tokens.textTertiary,
        tokens.bgSurface,
        tokens.textPrimary,
      ),
      SirkuitLessonState.locked => (
        Icons.lock_rounded,
        tokens.textDisabled,
        tokens.bgSurface,
        tokens.textDisabled,
      ),
    };

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: InkWell(
        onTap: state == SirkuitLessonState.locked ? null : onTap,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: SirkuitSpacing.s16,
            vertical: SirkuitSpacing.s12,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: Border.all(
              color: state == SirkuitLessonState.current
                  ? tokens.actionPrimary.withValues(alpha: 0.4)
                  : tokens.borderDefault,
            ),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: SirkuitSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: SirkuitTypography.titleSm(titleColor),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: SirkuitSpacing.s8),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum SirkuitQuizOptionState { normal, selected, correct, wrong }

/// Opsi pilihan ganda kuis standar Figma `QuizOption` (`2:98`).
class SirkuitQuizOption extends StatelessWidget {
  final String label;
  final SirkuitQuizOptionState state;
  final VoidCallback? onTap;

  const SirkuitQuizOption({
    super.key,
    required this.label,
    this.state = SirkuitQuizOptionState.normal,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final (
      Color bg,
      Color border,
      double borderWidth,
      IconData icon,
      Color iconColor,
    ) = switch (state) {
      SirkuitQuizOptionState.normal => (
        tokens.bgSurface,
        tokens.borderDefault,
        1.0,
        Icons.radio_button_unchecked_rounded,
        tokens.textTertiary,
      ),
      SirkuitQuizOptionState.selected => (
        tokens.bgBrandSubtle,
        tokens.actionPrimary,
        2.0,
        Icons.radio_button_checked_rounded,
        tokens.textBrand,
      ),
      SirkuitQuizOptionState.correct => (
        tokens.bgSurface,
        tokens.statusSuccess,
        2.0,
        Icons.check_circle_rounded,
        tokens.textSuccess,
      ),
      SirkuitQuizOptionState.wrong => (
        tokens.bgSurface,
        tokens.statusDanger,
        2.0,
        Icons.cancel_rounded,
        tokens.textDanger,
      ),
    };

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: Border.all(color: border, width: borderWidth),
          ),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 24),
              const SizedBox(width: SirkuitSpacing.s12),
              Expanded(
                child: Text(
                  label,
                  style: SirkuitTypography.bodyMd(tokens.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tampilan state kosong / offline / error standar Sirkuit (`E1–E8`).
class SirkuitStateView extends StatelessWidget {
  final SirkuitIconName icon;
  final SirkuitIconHue hue;
  final String title;
  final String description;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryActionLabel;
  final VoidCallback? onSecondaryAction;
  final bool largeIllustration;
  final EdgeInsetsGeometry? padding;

  const SirkuitStateView({
    super.key,
    required this.icon,
    this.hue = SirkuitIconHue.blue,
    required this.title,
    required this.description,
    this.actionLabel,
    this.onAction,
    this.secondaryActionLabel,
    this.onSecondaryAction,
    this.largeIllustration = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final Widget content = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: largeIllustration ? 320 : 360),
        child: Padding(
          padding: padding ??
              (largeIllustration
                  ? const EdgeInsets.fromLTRB(48, 88, 48, 48)
                  : const EdgeInsets.all(SirkuitSpacing.s24)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (largeIllustration)
                SirkuitEmptyIllustration(icon: icon, hue: hue)
              else
                SirkuitIconTile(
                  icon: icon,
                  hue: hue,
                  size: SirkuitIconTileSize.s48,
                ),
              SizedBox(height: largeIllustration ? 28 : SirkuitSpacing.s16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: SirkuitTypography.titleMd(tokens.textPrimary).copyWith(
                  fontWeight: largeIllustration ? FontWeight.w700 : null,
                ),
              ),
              SizedBox(
                height: largeIllustration ? SirkuitSpacing.s12 : SirkuitSpacing.s8,
              ),
              Text(
                description,
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodyMd(tokens.textSecondary).copyWith(
                  fontSize: largeIllustration ? 13 : null,
                  height: largeIllustration ? 18 / 13 : null,
                ),
              ),
              if (actionLabel != null && onAction != null) ...[
                SizedBox(height: largeIllustration ? 28 : SirkuitSpacing.s20),
                SirkuitButton(
                  label: actionLabel!,
                  onPressed: onAction,
                  expand: largeIllustration,
                ),
              ],
              if (secondaryActionLabel != null &&
                  onSecondaryAction != null) ...[
                const SizedBox(height: SirkuitSpacing.s12),
                SirkuitButton(
                  label: secondaryActionLabel!,
                  variant: SirkuitButtonVariant.tertiary,
                  onPressed: onSecondaryAction,
                  expand: largeIllustration,
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (!largeIllustration) return content;

    return SizedBox(
      width: double.infinity,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: content,
      ),
    );
  }
}

/// Pembungkus responsif agar konten di Tablet/Large tetap terpusat rapi (maks 1200 dp).
class SirkuitAdaptiveBody extends StatelessWidget {
  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry? padding;

  const SirkuitAdaptiveBody({
    super.key,
    required this.child,
    this.maxWidth = SirkuitBreakpoints.contentMaxWidth,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    Widget body = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    );
    if (padding != null) {
      body = Padding(padding: padding!, child: body);
    }
    return Align(
      alignment: Alignment.topCenter,
      heightFactor: 1.0,
      child: body,
    );
  }
}

/// Tata letak split 2 panel otomatis pada breakpoint Expanded/Large (>= 840 dp).
class SirkuitSplitLayout extends StatelessWidget {
  final Widget primary;
  final Widget secondary;
  final double breakpoint;
  final int primaryFlex;
  final int secondaryFlex;
  final double spacing;

  const SirkuitSplitLayout({
    super.key,
    required this.primary,
    required this.secondary,
    this.breakpoint = SirkuitBreakpoints.mediumMax,
    this.primaryFlex = 6,
    this.secondaryFlex = 4,
    this.spacing = SirkuitSpacing.s20,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= breakpoint) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: primaryFlex, child: primary),
              SizedBox(width: spacing),
              Expanded(flex: secondaryFlex, child: secondary),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            primary,
            SizedBox(height: spacing),
            secondary,
          ],
        );
      },
    );
  }
}

enum SirkuitFeedFooterState { loading, end, error }

/// Ujung feed tanpa batas (Figma `FeedFooter` `50:313` / `state_memua` 361×58).
class SirkuitFeedFooter extends StatelessWidget {
  final SirkuitFeedFooterState state;
  final VoidCallback? onScrollTop;
  final VoidCallback? onRetry;

  const SirkuitFeedFooter({
    super.key,
    this.state = SirkuitFeedFooterState.loading,
    this.onScrollTop,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return switch (state) {
      SirkuitFeedFooterState.loading => ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 58),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              SirkuitSpacing.s16,
              SirkuitSpacing.s16,
              SirkuitSpacing.s16,
              SirkuitSpacing.s24,
            ),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: tokens.actionPrimary,
                      backgroundColor: tokens.progressTrack,
                    ),
                  ),
                  const SizedBox(width: SirkuitSpacing.s8),
                  Flexible(
                    child: Text(
                      'Memuat lainnya…',
                      style: SirkuitTypography.bodySm(tokens.textSecondary)
                          .copyWith(fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      SirkuitFeedFooterState.end => Padding(
          padding: const EdgeInsets.fromLTRB(
            SirkuitSpacing.s16,
            SirkuitSpacing.s16,
            SirkuitSpacing.s16,
            SirkuitSpacing.s24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 48, height: 1, color: tokens.borderDefault),
                  const SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Kamu sudah lihat semuanya',
                      style: SirkuitTypography.bodySm(tokens.textTertiary)
                          .copyWith(fontWeight: FontWeight.w500),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(width: 48, height: 1, color: tokens.borderDefault),
                ],
              ),
              if (onScrollTop != null) ...[
                const SizedBox(height: SirkuitSpacing.s8),
                SirkuitButton(
                  label: 'Kembali ke atas',
                  variant: SirkuitButtonVariant.tertiary,
                  expand: false,
                  onPressed: onScrollTop,
                ),
              ],
            ],
          ),
        ),
      SirkuitFeedFooterState.error => Padding(
          padding: const EdgeInsets.fromLTRB(
            SirkuitSpacing.s16,
            SirkuitSpacing.s16,
            SirkuitSpacing.s16,
            SirkuitSpacing.s24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Gagal memuat. Periksa koneksi kamu.',
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodySm(tokens.textSecondary)
                    .copyWith(fontWeight: FontWeight.w500),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: SirkuitSpacing.s8),
                SirkuitButton(
                  label: 'Coba lagi',
                  variant: SirkuitButtonVariant.secondary,
                  expand: false,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
    };
  }
}

/// Ilustrasi lingkaran `132×132` + cincin putus-putus `104×104` standar empty state Sirkuit (`E1–E8`).
class SirkuitEmptyIllustration extends StatelessWidget {
  final SirkuitIconName icon;
  final SirkuitIconHue hue;

  const SirkuitEmptyIllustration({
    super.key,
    required this.icon,
    this.hue = SirkuitIconHue.blue,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);

    return Container(
      width: 132,
      height: 132,
      decoration: BoxDecoration(
        color: SirkuitIconTile.tileBackground(hue, isDark),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: SizedBox(
        width: 104,
        height: 104,
        child: CustomPaint(
          painter: _DashedRingPainter(
            color: tokens.textPrimary.withValues(alpha: 0.35),
          ),
          child: Center(
            child: SirkuitIcon(icon, size: 64),
          ),
        ),
      ),
    );
  }
}

class _DashedRingPainter extends CustomPainter {
  final Color color;

  const _DashedRingPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final double radius = math.min(size.width, size.height) / 2;
    final Offset center = Offset(size.width / 2, size.height / 2);
    const int dashCount = 36;
    const double sweep = (2 * math.pi) / dashCount;
    const double dashAngle = sweep * 0.48;

    for (int i = 0; i < dashCount; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * sweep,
        dashAngle,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_DashedRingPainter oldDelegate) {
    return color != oldDelegate.color;
  }
}
