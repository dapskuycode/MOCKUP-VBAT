import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class OtpVerificationPage extends StatefulWidget {
  const OtpVerificationPage({super.key});

  @override
  State<OtpVerificationPage> createState() => _OtpVerificationPageState();
}

class _OtpVerificationPageState extends State<OtpVerificationPage> {
  final List<TextEditingController> _controllers = List.generate(
    4,
    (_) => TextEditingController(),
  );

  bool get _isComplete =>
      _controllers.every((c) => c.text.trim().length == 1);

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);

    return Scaffold(
      backgroundColor: tokens.bgSurface,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            SirkuitSpacing.s16,
            SirkuitSpacing.s8,
            SirkuitSpacing.s16,
            SirkuitSpacing.s24,
          ),
          child: SirkuitAdaptiveBody(
            maxWidth: 460,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Verifikasi kode',
                  style: SirkuitTypography.display(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                Text(
                  'Kode 4 digit telah dikirim ke email Anda.',
                  style: SirkuitTypography.bodyMd(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    return Padding(
                      padding: EdgeInsets.only(right: index < 3 ? 12 : 0),
                      child: _buildOtpInput(context, index, tokens),
                    );
                  }),
                ),
                const SizedBox(height: SirkuitSpacing.s20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Kirim ulang kode dalam ',
                      style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    ),
                    Text(
                      '00:59',
                      style: SirkuitTypography.labelLg(tokens.textBrand),
                    ),
                    const SizedBox(width: SirkuitSpacing.s8),
                    TextButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Kode verifikasi dikirim ulang.'),
                          ),
                        );
                      },
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'Kirim Ulang',
                        style: SirkuitTypography.labelMd(tokens.textBrand),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s20),
                SirkuitButton(
                  label: 'Verifikasi',
                  onPressed: _isComplete
                      ? () => context.go('/reset-password')
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtpInput(
    BuildContext context,
    int index,
    SirkuitColors tokens,
  ) {
    return SizedBox(
      width: 60,
      height: 60,
      child: TextField(
        controller: _controllers[index],
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        style: SirkuitTypography.titleLg(tokens.textPrimary),
        inputFormatters: [
          LengthLimitingTextInputFormatter(1),
          FilteringTextInputFormatter.digitsOnly,
        ],
        onChanged: (value) {
          setState(() {});
          if (value.length == 1 && index < 3) {
            FocusScope.of(context).nextFocus();
          }
        },
        decoration: InputDecoration(
          filled: true,
          fillColor: tokens.bgSurface,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            borderSide: BorderSide(color: tokens.borderDefault),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            borderSide: BorderSide(color: tokens.borderDefault),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            borderSide: BorderSide(color: tokens.actionPrimary, width: 2),
          ),
        ),
      ),
    );
  }
}
