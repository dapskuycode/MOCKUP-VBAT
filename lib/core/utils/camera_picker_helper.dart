import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class CameraPickerHelper {
  static void show(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              SirkuitSpacing.s24,
              SirkuitSpacing.s16,
              SirkuitSpacing.s24,
              SirkuitSpacing.s24,
            ),
            child: SirkuitAdaptiveBody(
              maxWidth: 460,
              padding: EdgeInsets.zero,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: SirkuitSpacing.s16),
                    decoration: BoxDecoration(
                      color: tokens.borderStrong,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                    ),
                  ),
                  Text(
                    'Ambil Foto Produk / QR',
                    style: SirkuitTypography.titleMd(tokens.textPrimary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s4),
                  Text(
                    'Pilih sumber media untuk mengambil gambar',
                    style: SirkuitTypography.bodySm(tokens.textSecondary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildOption(
                        tokens,
                        icon: Icons.camera_alt_rounded,
                        label: 'Kamera',
                        color: tokens.actionPrimary,
                        onTap: () {
                          Navigator.pop(context);
                          _showResultSnackBar(
                            context,
                            'Membuka Kamera (Simulasi)',
                          );
                        },
                      ),
                      _buildOption(
                        tokens,
                        icon: Icons.photo_library_rounded,
                        label: 'Galeri',
                        color: tokens.badgePromo,
                        onTap: () {
                          Navigator.pop(context);
                          _showResultSnackBar(
                            context,
                            'Membuka Galeri (Simulasi)',
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  static Widget _buildOption(
    SirkuitColors tokens, {
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
      child: Container(
        width: 124,
        padding: const EdgeInsets.symmetric(vertical: SirkuitSpacing.s20),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: SirkuitSpacing.s8),
            Text(label, style: SirkuitTypography.labelLg(color)),
          ],
        ),
      ),
    );
  }

  static void _showResultSnackBar(BuildContext context, String message) {
    final tokens = ThemeManager.tokens(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: tokens.actionPrimary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
