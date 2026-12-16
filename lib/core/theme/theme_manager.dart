import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';

/// Pengelola Tema Global Aplikasi (Light, Dark, System) berbasis Design System "Sirkuit" v1.
class ThemeManager {
  static const String _storageKey = 'app_theme_mode';
  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.light);

  static ThemeMode get themeMode => themeModeNotifier.value;

  /// Cek apakah saat ini mode gelap aktif berdasarkan notifier atau preferensi sistem.
  static bool isDark(BuildContext context) {
    if (themeModeNotifier.value == ThemeMode.dark) return true;
    if (themeModeNotifier.value == ThemeMode.light) return false;
    return Theme.of(context).brightness == Brightness.dark;
  }

  /// Ambil token warna semantik Sirkuit v1 sesuai mode aktif.
  static SirkuitColors tokens(BuildContext context) {
    return isDark(context) ? SirkuitColors.dark : SirkuitColors.light;
  }

  // Dark Mode Tokens (tetap dipertahankan untuk kompatibilitas pemanggil lama)
  static const Color darkBg = Color(0xFF0F141C);
  static const Color darkCard = Color(0xFF1E2430);
  static const Color darkBorder = Color(0xFF2D3748);
  static const Color darkText = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_storageKey);
      if (saved == 'dark') {
        themeModeNotifier.value = ThemeMode.dark;
      } else if (saved == 'system') {
        themeModeNotifier.value = ThemeMode.system;
      } else {
        themeModeNotifier.value = ThemeMode.light;
      }
    } catch (_) {}
  }

  static Future<void> setTheme(ThemeMode mode) async {
    themeModeNotifier.value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      String val = 'light';
      if (mode == ThemeMode.dark) val = 'dark';
      if (mode == ThemeMode.system) val = 'system';
      await prefs.setString(_storageKey, val);
    } catch (_) {}
  }

  // --- Theme Data Definition ---
  static ThemeData get lightTheme {
    const c = SirkuitColors.light;
    return ThemeData(
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: c.bgBrand,
        brightness: Brightness.light,
        primary: c.actionPrimary,
        onPrimary: c.actionOnPrimary,
        surface: c.bgSurface,
        onSurface: c.textPrimary,
        error: c.statusDanger,
      ),
      scaffoldBackgroundColor: c.bgCanvas,
      fontFamily: SirkuitTypography.fontFamily,
      textTheme: SirkuitTypography.textTheme(c),
      useMaterial3: true,
      cardColor: c.bgSurface,
      dividerColor: c.borderDefault,
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          borderSide: BorderSide(color: c.borderInput),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgBrand,
        foregroundColor: c.textOnBrand,
        elevation: 0,
        titleTextStyle: SirkuitTypography.titleMd(c.textOnBrand),
      ),
      snackBarTheme: _snackBarTheme(c: c, isDark: false),
    );
  }

  static ThemeData get darkTheme {
    const c = SirkuitColors.dark;
    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: SirkuitColors.light.bgBrand,
        brightness: Brightness.dark,
        primary: c.actionPrimary,
        onPrimary: c.actionOnPrimary,
        surface: c.bgSurfaceRaised,
        onSurface: c.textPrimary,
        error: c.statusDanger,
      ),
      scaffoldBackgroundColor: c.bgCanvas,
      fontFamily: SirkuitTypography.fontFamily,
      textTheme: SirkuitTypography.textTheme(c),
      useMaterial3: true,
      cardColor: c.bgSurfaceRaised,
      dividerColor: c.borderDefault,
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          borderSide: BorderSide(color: c.borderInput),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: c.bgBrand,
        foregroundColor: c.textOnBrand,
        elevation: 0,
        titleTextStyle: SirkuitTypography.titleMd(c.textOnBrand),
      ),
      snackBarTheme: _snackBarTheme(c: c, isDark: true),
    );
  }

  /// Tema Snackbar standar Sirkuit (`E7 Snackbar & banner offline`, Figma `41:3817`).
  static SnackBarThemeData _snackBarTheme({
    required SirkuitColors c,
    required bool isDark,
  }) {
    return SnackBarThemeData(
      backgroundColor: isDark ? c.bgSurfaceRaised : const Color(0xFF0F141C),
      contentTextStyle: const TextStyle(
        fontFamily: SirkuitTypography.fontFamily,
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: Colors.white,
      ),
      actionTextColor: const Color(0xFF7DD3FC),
      behavior: SnackBarBehavior.floating,
      elevation: 6,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: isDark ? BorderSide(color: c.borderDefault) : BorderSide.none,
      ),
    );
  }
}
