import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';

/// Bottom bar for text/link materials: confirm button, done state, error + reload.
class MaterialCompletionBar extends StatelessWidget {
  final String label, hint;
  final bool completed;
  final VoidCallback? onConfirm;
  final String? error;
  final VoidCallback onReload;
  const MaterialCompletionBar({
    super.key,
    required this.label,
    required this.hint,
    required this.completed,
    required this.onConfirm,
    required this.onReload,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(top: BorderSide(color: tokens.borderDefault)),
      ),
      child: Material(
        elevation: 0,
        color: tokens.bgSurface,
        child: Padding(
          padding: const EdgeInsets.all(SirkuitSpacing.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (error != null) ...[
                Text(error!, style: SirkuitTypography.bodySm(tokens.textDanger)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: onReload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Muat ulang'),
                  ),
                ),
              ],
              if (completed)
                Row(
                  children: [
                    Icon(Icons.check_circle, color: tokens.statusSuccess),
                    const SizedBox(width: SirkuitSpacing.s8),
                    Expanded(
                      child: Text(
                        'Materi selesai',
                        style: SirkuitTypography.labelLg(tokens.textSuccess),
                      ),
                    ),
                  ],
                )
              else ...[
                if (onConfirm == null && error == null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: SirkuitSpacing.s8),
                    child: Text(
                      hint,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ),
                FilledButton(
                  onPressed: onConfirm,
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.actionPrimary,
                    disabledBackgroundColor: tokens.actionDisabled,
                    foregroundColor: tokens.actionOnPrimary,
                    minimumSize: const Size(0, SirkuitSpacing.minTouchTarget),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    ),
                  ),
                  child: Text(label),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
