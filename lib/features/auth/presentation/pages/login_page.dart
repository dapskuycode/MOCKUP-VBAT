import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isObscure = true;
  bool _isButtonEnabled = false;
  bool _isLoading = false;

  Future<void> _handleLogin() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    final result = await SessionManager.loginWithApi(
      _emailController.text.trim(),
      _passwordController.text,
    );
    if (!mounted) return;
    setState(() => _isLoading = false);
    if (result['success'] == true) {
      context.go('/main');
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message']?.toString() ?? 'Login gagal. Coba kembali.',
          ),
        ),
      );
    }
  }

  @override
  void initState() {
    super.initState();
    void checkInput() {
      setState(() {
        _isButtonEnabled =
            _emailController.text.isNotEmpty &&
            _passwordController.text.isNotEmpty;
      });
    }

    _emailController.addListener(checkInput);
    _passwordController.addListener(checkInput);
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _handleSSOLogin(String provider) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Masuk melalui $provider belum tersedia. Gunakan email dan kata sandi.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);

    return Scaffold(
      backgroundColor: tokens.bgSurface,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
                onPressed: () => context.pop(),
              )
            : null,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            SirkuitSpacing.s16,
            0,
            SirkuitSpacing.s16,
            SirkuitSpacing.s24,
          ),
          child: SirkuitAdaptiveBody(
            maxWidth: 460,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: SirkuitSpacing.s8),
                Center(
                  child: Image.asset(
                    'assets/images/vbat_logo_shadow.png',
                    height: 56,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: tokens.bgBrandSubtle,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      ),
                      child: Icon(
                        Icons.handyman_rounded,
                        color: tokens.textBrand,
                        size: 28,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  'Masuk ke VBAT Ponsel',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.titleLg(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s20),
                SirkuitTextField(
                  controller: _emailController,
                  label: 'Email',
                  hintText: 'andi@example.com',
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                SirkuitTextField(
                  controller: _passwordController,
                  label: 'Kata sandi',
                  hintText: '••••••••',
                  obscureText: _isObscure,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (_isButtonEnabled && !_isLoading) {
                      _handleLogin();
                    }
                  },
                  suffixIcon: IconButton(
                    icon: Icon(
                      _isObscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: tokens.textSecondary,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _isObscure = !_isObscure),
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => context.push('/forgot-password'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      'Lupa kata sandi?',
                      style: SirkuitTypography.labelMd(tokens.textBrand),
                    ),
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                SirkuitButton(
                  label: 'Masuk',
                  isLoading: _isLoading,
                  onPressed: (_isButtonEnabled && !_isLoading)
                      ? _handleLogin
                      : null,
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                Row(
                  children: [
                    Expanded(
                      child: Divider(color: tokens.borderDefault, height: 1),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SirkuitSpacing.s12,
                      ),
                      child: Text(
                        'atau',
                        style: SirkuitTypography.bodySm(tokens.textTertiary),
                      ),
                    ),
                    Expanded(
                      child: Divider(color: tokens.borderDefault, height: 1),
                    ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                _buildSSOButton(
                  tokens,
                  label: 'Lanjutkan dengan Google',
                  fallbackIcon: Icons.g_mobiledata_rounded,
                  fallbackColor: const Color(0xFFEA4335),
                  imagePath: 'assets/images/google_logo.png',
                  onPressed: () => _handleSSOLogin('Google'),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                _buildSSOButton(
                  tokens,
                  label: 'Lanjutkan dengan Apple',
                  fallbackIcon: Icons.apple_rounded,
                  fallbackColor: tokens.textPrimary,
                  imagePath: 'assets/images/apple_logo.png',
                  onPressed: () => _handleSSOLogin('Apple'),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                _buildSSOButton(
                  tokens,
                  label: 'Lanjutkan dengan Facebook',
                  fallbackIcon: Icons.facebook_rounded,
                  fallbackColor: const Color(0xFF1877F2),
                  imagePath: 'assets/images/facebook_logo.png',
                  onPressed: () => _handleSSOLogin('Facebook'),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                _buildSSOButton(
                  tokens,
                  label: 'Lanjutkan dengan WhatsApp',
                  fallbackIcon: Icons.chat_rounded,
                  fallbackColor: const Color(0xFF25D366),
                  imagePath: 'assets/images/whatsapp_logo.png',
                  onPressed: () => _handleSSOLogin('WhatsApp'),
                ),
                const SizedBox(height: SirkuitSpacing.s20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Belum punya akun? ',
                      style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    ),
                    GestureDetector(
                      onTap: () => context.push('/register'),
                      child: Text(
                        'Daftar',
                        style: SirkuitTypography.labelLg(tokens.textBrand),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                SirkuitButton(
                  label: 'Masuk sebagai tamu',
                  variant: SirkuitButtonVariant.tertiary,
                  onPressed: () {
                    SessionManager.logout();
                    context.go('/main');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSSOButton(
    SirkuitColors tokens, {
    required String label,
    required IconData fallbackIcon,
    required Color fallbackColor,
    String? imagePath,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          backgroundColor: tokens.bgSurface,
          side: BorderSide(color: tokens.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (imagePath != null)
              Image.asset(
                imagePath,
                width: 20,
                height: 20,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    Icon(fallbackIcon, color: fallbackColor, size: 20),
              )
            else
              Icon(fallbackIcon, color: fallbackColor, size: 20),
            const SizedBox(width: SirkuitSpacing.s12),
            Text(
              label,
              style: SirkuitTypography.labelLg(tokens.textPrimary),
            ),
          ],
        ),
      ),
    );
  }
}
