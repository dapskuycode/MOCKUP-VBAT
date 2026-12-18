import 'dart:async';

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
  static const int _resendCooldownSeconds = 45;

  final List<TextEditingController> _controllers = List.generate(
    _length,
    (_) => TextEditingController(),
  );
  final List<FocusNode> _focusNodes = List.generate(_length, (_) => FocusNode());

  bool _resending = false;
  int _secondsRemaining = _resendCooldownSeconds;
  Timer? _countdownTimer;

  String get _code => _controllers.map((c) => c.text.trim()).join();
  bool get _isComplete => RegExp(r'^\d{6}$').hasMatch(_code);

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() => _secondsRemaining = _resendCooldownSeconds);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining--);
      }
    });
  }

  String _formatCountdown(int seconds) {
    final int mins = seconds ~/ 60;
    final int secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  bool _verifying = false;

  Future<void> _continue() async {
    if (_verifying || _code.length != 6) return;
    setState(() => _verifying = true);
    final res = await SessionManager.verifyResetCodeWithApi(
      email: widget.email,
      code: _code,
    );
    if (!mounted) return;
    setState(() => _verifying = false);
    if (res['success'] != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            (res['message'] as String?) ??
                'Kode verifikasi tidak valid atau sudah kedaluwarsa.',
          ),
        ),
      );
      return;
    }
    context.push(
      '/reset-password',
      extra: (email: widget.email, code: _code),
    );
  }

  Future<void> _resend() async {
    if (_resending || _secondsRemaining > 0) return;
    setState(() => _resending = true);
    final res = await SessionManager.forgotPasswordWithApi(widget.email);
    if (!mounted) return;
    setState(() => _resending = false);
    _startCountdown();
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
    _countdownTimer?.cancel();
    for (final c in _controllers) {
      c.dispose();
    }
    for (final node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, themeMode, child) {
        final tokens = ThemeManager.tokens(context);
        final bool isDark = Theme.of(context).brightness == Brightness.dark;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: tokens.bgSurface,
            body: SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                child: SirkuitAdaptiveBody(
                  maxWidth: 460,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SizedBox(
                          width: 48,
                          height: 48,
                          child: IconButton(
                            onPressed: () {
                              if (context.canPop()) {
                                context.pop();
                              } else {
                                context.go('/login');
                              }
                            },
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              color: tokens.textPrimary,
                            ),
                            tooltip: 'Kembali',
                          ),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      Text(
                        'Verifikasi kode',
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      Text(
                        'Kode 6 digit telah dikirim ke ${widget.email}',
                        style: SirkuitTypography.bodyMd(tokens.textSecondary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          const double gap = 8;
                          final double boxSize =
                              ((constraints.maxWidth - gap * (_length - 1)) /
                                      _length)
                                  .clamp(42.0, 56.0);
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: List.generate(_length, (index) {
                              return Padding(
                                padding: EdgeInsets.only(
                                  right: index < _length - 1 ? gap : 0,
                                ),
                                child: _buildOtpInput(
                                  context,
                                  index,
                                  tokens,
                                  boxSize,
                                ),
                              );
                            }),
                          );
                        },
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      if (_secondsRemaining > 0)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Kirim ulang kode dalam',
                              style: SirkuitTypography.bodyMd(
                                tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(width: SirkuitSpacing.s4),
                            Text(
                              _formatCountdown(_secondsRemaining),
                              style: SirkuitTypography.labelLg(
                                tokens.textBrand,
                              ),
                            ),
                          ],
                        )
                      else
                        Center(
                          child: TextButton(
                            onPressed: _resending ? null : _resend,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: SirkuitSpacing.s8,
                                vertical: SirkuitSpacing.s4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              _resending
                                  ? 'Mengirim ulang...'
                                  : 'Kirim ulang kode',
                              style: SirkuitTypography.labelLg(
                                tokens.textBrand,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      SirkuitButton(
                        label: 'Verifikasi',
                        onPressed: _isComplete ? _continue : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOtpInput(
    BuildContext context,
    int index,
    SirkuitColors tokens,
    double size,
  ) {
    return SizedBox(
      width: size,
      height: size + 4,
      child: TextField(
        controller: _controllers[index],
        focusNode: _focusNodes[index],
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
            _focusNodes[index + 1].requestFocus();
          } else if (value.isEmpty && index > 0) {
            _focusNodes[index - 1].requestFocus();
          }
        },
        decoration: InputDecoration(
          filled: true,
          fillColor: tokens.bgSurface,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            borderSide: BorderSide(color: tokens.borderInput),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            borderSide: BorderSide(color: tokens.borderInput),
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
