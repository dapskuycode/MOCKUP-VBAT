import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/auth/presentation/widgets/auth_or_divider.dart';
import 'package:vbat_ponsel/features/auth/presentation/widgets/auth_tablet_hero.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isButtonEnabled = false;
  bool _isObscurePassword = true;
  bool _isObscureConfirmPassword = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    void checkInput() {
      setState(() {
        _isButtonEnabled =
            _nameController.text.isNotEmpty &&
            _emailController.text.isNotEmpty &&
            _passwordController.text.isNotEmpty &&
            _confirmPasswordController.text.isNotEmpty &&
            _passwordController.text == _confirmPasswordController.text;
      });
    }

    _nameController.addListener(checkInput);
    _emailController.addListener(checkInput);
    _passwordController.addListener(checkInput);
    _confirmPasswordController.addListener(checkInput);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_isButtonEnabled || _isLoading) return;

    setState(() => _isLoading = true);

    final res = await SessionManager.registerWithApi(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text,
      passwordConfirmation: _confirmPasswordController.text,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Registrasi berhasil! Selamat datang, ${res['name']}"),
          backgroundColor: ThemeManager.tokens(context).statusSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
      // Opened from the login page, which then returns to whoever opened it.
      context.canPop() ? context.pop() : context.go('/main');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? "Registrasi gagal"),
          backgroundColor: ThemeManager.tokens(context).statusDanger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// A Google account is created on first sign-in, so this is the same call
  /// as on the login page.
  Future<void> _handleGoogle() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    final res = await SessionManager.loginWithGoogle();
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (res['cancelled'] == true) return;
    if (res['success'] == true) {
      context.canPop() ? context.pop() : context.go('/main');
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          res['message']?.toString() ?? 'Masuk dengan Google gagal.',
        ),
        backgroundColor: ThemeManager.tokens(context).statusDanger,
        behavior: SnackBarBehavior.floating,
      ),
    );
    if (res['code'] == 'ACCOUNT_LINK_REQUIRED') {
      // The login page fills in the address and asks for the password.
      final email = res['email'] as String?;
      context.canPop()
          ? context.pop(email)
          : context.go('/login', extra: email);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, themeMode, child) {
        final tokens = ThemeManager.tokens(context);
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final bool isSplit =
            MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax;

        final Widget registerForm = SingleChildScrollView(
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
                      const SizedBox(height: SirkuitSpacing.s12),
                      Text(
                        'Buat akun',
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      SirkuitTextField(
                        controller: _nameController,
                        label: 'Nama lengkap (untuk sertifikat)',
                        hintText: 'Nama lengkap',
                        helperText: 'Dicetak permanen di sertifikat & KTA',
                        keyboardType: TextInputType.name,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      SirkuitTextField(
                        controller: _emailController,
                        label: 'Email',
                        hintText: 'nama@email.com',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      SirkuitTextField(
                        controller: _passwordController,
                        label: 'Kata sandi',
                        hintText: '••••••••',
                        helperText: 'Min. 8 karakter',
                        obscureText: _isObscurePassword,
                        textInputAction: TextInputAction.next,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isObscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: tokens.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => setState(
                            () => _isObscurePassword = !_isObscurePassword,
                          ),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      SirkuitTextField(
                        controller: _confirmPasswordController,
                        label: 'Konfirmasi kata sandi',
                        hintText: '••••••••',
                        obscureText: _isObscureConfirmPassword,
                        textInputAction: TextInputAction.done,
                        onFieldSubmitted: (_) => _handleRegister(),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _isObscureConfirmPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: tokens.textSecondary,
                            size: 20,
                          ),
                          onPressed: () => setState(
                            () => _isObscureConfirmPassword =
                                !_isObscureConfirmPassword,
                          ),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      SirkuitButton(
                        label: 'Daftar',
                        isLoading: _isLoading,
                        onPressed: (_isButtonEnabled && !_isLoading)
                            ? _handleRegister
                            : null,
                      ),
                      // Only the methods the server accepts (T39).
                      ValueListenableBuilder<int>(
                        valueListenable: AppConfigStore.revision,
                        builder: (context, _, _) {
                          if (!AppConfigStore.googleSignInEnabled) {
                            return const SizedBox.shrink();
                          }
                          return Column(
                            children: [
                              const SizedBox(height: SirkuitSpacing.s12),
                              AuthOrDivider(tokens: tokens),
                              const SizedBox(height: SirkuitSpacing.s12),
                              _buildCompactSSOBox(
                                tokens,
                                tooltip: 'Google',
                                imagePath: 'assets/images/google_logo.png',
                                fallbackIcon: Icons.g_mobiledata_rounded,
                                fallbackColor: const Color(0xFFEA4335),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor:
                (isDark && isSplit) ? tokens.bgCanvas : tokens.bgSurface,
            body: SafeArea(
              child: isSplit
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Expanded(
                          flex: 5,
                          child: AuthTabletHeroPanel(),
                        ),
                        Expanded(
                          flex: 6,
                          child: Center(child: registerForm),
                        ),
                      ],
                    )
                  : registerForm,
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompactSSOBox(
    SirkuitColors tokens, {
    required String tooltip,
    required String imagePath,
    required IconData fallbackIcon,
    required Color fallbackColor,
  }) {
    return Tooltip(
      message: 'Lanjutkan dengan $tooltip',
      child: InkWell(
        onTap: _isLoading ? null : _handleGoogle,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Container(
          width: 64,
          height: 48,
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: Border.all(color: tokens.borderStrong),
          ),
          alignment: Alignment.center,
          child: Image.asset(
            imagePath,
            width: 22,
            height: 22,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
                Icon(fallbackIcon, color: fallbackColor, size: 22),
          ),
        ),
      ),
    );
  }
}
