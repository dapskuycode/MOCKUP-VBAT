import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';

/// The "atau" line between the e-mail form and the other sign-in methods.
class AuthOrDivider extends StatelessWidget {
  final SirkuitColors tokens;
  const AuthOrDivider({super.key, required this.tokens});

  @override
  Widget build(BuildContext context) {
    final line = Expanded(
      child: Divider(color: tokens.borderDefault, height: 1),
    );
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s12),
          child: Text(
            'atau',
            style: SirkuitTypography.bodySm(tokens.textTertiary),
          ),
        ),
        line,
      ],
    );
  }
}
