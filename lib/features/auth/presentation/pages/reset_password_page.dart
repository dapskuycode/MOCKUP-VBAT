import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class ResetPasswordPage extends StatefulWidget {
  final String email;
  final String code;
  const ResetPasswordPage({super.key, required this.email, required this.code});

  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final TextEditingController _newController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _confirmError;
  bool _loading = false;

  @override
  void dispose() {
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    if (_newController.text.isEmpty) {
      setState(() => _confirmError = 'Kata sandi baru wajib diisi');
      return;
    }
    if (_newController.text != _confirmController.text) {
      setState(() => _confirmError = 'Konfirmasi kata sandi tidak cocok');
      return;
    }
    setState(() {
      _confirmError = null;
      _loading = true;
    });
    final res = await SessionManager.resetPasswordWithApi(
      email: widget.email,
      code: widget.code,
      password: _newController.text,
      passwordConfirmation: _confirmController.text,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    final ok = res['success'] == true;
    final message = res['message'] as String?;
    // App-level messenger: the snackbar stays visible after going to /login.
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message?.isNotEmpty == true
              ? message!
              : (ok
                    ? 'Kata sandi berhasil diubah. Silakan masuk.'
                    : 'Kata sandi belum dapat diubah.'),
        ),
      ),
    );
    if (ok) context.go('/login');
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
                        'Buat kata sandi baru',
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      Text(
                        'Pastikan kuat dan mudah kamu ingat.',
                        style: SirkuitTypography.bodyMd(tokens.textSecondary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      SirkuitTextField(
                        controller: _newController,
                        label: 'Kata sandi baru',
                        hintText: '••••••••••',
                        helperText: 'Kuat: huruf, angka & simbol',
                        obscureText: _obscureNew,
                        textInputAction: TextInputAction.next,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureNew
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: tokens.textSecondary,
                            size: 20,
                          ),
                          onPressed: () =>
                              setState(() => _obscureNew = !_obscureNew),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      SirkuitTextField(
                        controller: _confirmController,
                        label: 'Konfirmasi kata sandi baru',
                        hintText: '••••••••••',
                        errorText: _confirmError,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _submit(),
                        onChanged: (_) {
                          if (_confirmError != null) {
                            setState(() => _confirmError = null);
                          }
                        },
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: tokens.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => setState(
                            () => _obscureConfirm = !_obscureConfirm,
                          ),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      SirkuitButton(
                        label: 'Simpan kata sandi baru',
                        isLoading: _loading,
                        onPressed: _submit,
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
}
