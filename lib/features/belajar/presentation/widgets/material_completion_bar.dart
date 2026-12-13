import 'package:flutter/material.dart';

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
    final scheme = Theme.of(context).colorScheme;
    return Material(
      elevation: 8,
      color: scheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (error != null) ...[
              Text(error!, style: TextStyle(color: scheme.error)),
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
                  Icon(Icons.check_circle, color: scheme.primary),
                  const SizedBox(width: 8),
                  const Expanded(child: Text('Materi selesai')),
                ],
              )
            else ...[
              if (onConfirm == null && error == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(hint),
                ),
              FilledButton(onPressed: onConfirm, child: Text(label)),
            ],
          ],
        ),
      ),
    );
  }
}
