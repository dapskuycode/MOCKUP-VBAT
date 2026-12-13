import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class OtpVerificationPage extends StatefulWidget {
  final String email;
  const OtpVerificationPage({super.key, required this.email});

  @override
  State<OtpVerificationPage> createState() => _OtpVerificationPageState();
}

class _OtpVerificationPageState extends State<OtpVerificationPage> {
  static const int _length = 6;
  final List<TextEditingController> _controllers = List.generate(
    _length,
    (_) => TextEditingController(),
  );
  bool _resending = false;

  String get _code => _controllers.map((c) => c.text.trim()).join();
  bool get _isComplete => RegExp(r'^\d{6}$').hasMatch(_code);

  // The server checks the code only at reset; this page just collects it.
  void _continue() => context.push(
    '/reset-password',
    extra: (email: widget.email, code: _code),
  );

  Future<void> _resend() async {
    if (_resending) return;
    setState(() => _resending = true);
    final res = await SessionManager.forgotPasswordWithApi(widget.email);
    if (!mounted) return;
    setState(() => _resending = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          (res['message'] as String?) ?? 'Kode verifikasi dikirim ulang.',
        ),
      ),
    );
  }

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
                  'Masukkan kode 6 digit yang dikirim ke ${widget.email}.',
                  style: SirkuitTypography.bodyMd(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(_length, (index) {
                    return Padding(
                      padding: EdgeInsets.only(
                        right: index < _length - 1 ? 8 : 0,
                      ),
                      child: _buildOtpInput(context, index, tokens),
                    );
                  }),
                ),
                const SizedBox(height: SirkuitSpacing.s20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Belum menerima kode?',
                      style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    ),
                    const SizedBox(width: SirkuitSpacing.s8),
                    TextButton(
                      onPressed: _resending ? null : _resend,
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
                  label: 'Lanjutkan',
                  onPressed: _isComplete ? _continue : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtpInput(BuildContext context, int index, SirkuitColors tokens) {
    return SizedBox(
      width: 44,
      height: 56,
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
          if (value.length == 1 && index < _length - 1) {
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
