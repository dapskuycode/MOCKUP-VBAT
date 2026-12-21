import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/auth/presentation/widgets/auth_tablet_hero.dart';

class LoginPage extends StatefulWidget {
  /// The server ended the session, so the user did not come here on purpose.
  final bool expired;
  const LoginPage({super.key, this.expired = false});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isObscure = true;
  bool _isButtonEnabled = false;
  bool _isLoading = false;
  bool _closing = false;

  /// Returns to the page that asked for the login, also when the session came
  /// back by itself or a new account was made on the page above.
  void _closeWhenSignedIn() {
    final isCurrent = ModalRoute.of(context)?.isCurrent == true;
    if (_closing || _isLoading || !isCurrent) return;
    if (!SessionManager.isLoggedIn.value) return;
    _closing = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.canPop() ? context.pop() : context.go('/main');
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _closeWhenSignedIn();
  }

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
      _closeWhenSignedIn();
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
    SessionManager.isLoggedIn.addListener(_closeWhenSignedIn);
  }

  @override
  void dispose() {
    SessionManager.isLoggedIn.removeListener(_closeWhenSignedIn);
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

  /// Going on as a guest ends the stored session, which deletes its downloads.
  Future<void> _continueAsGuest() async {
    if (OfflineMediaManager.activeLicensesForCurrentUser.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Hapus bacaan offline?'),
          content: const Text(
            'Masuk sebagai tamu menghapus semua PDF yang tersimpan di HP ini. Untuk menyimpannya, masuk dengan akun Anda.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: ThemeManager.tokens(ctx).statusDanger,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Hapus dan lanjut'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    SessionManager.logout();
    context.go('/main');
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, themeMode, child) {
        final tokens = ThemeManager.tokens(context);
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final bool canPop = Navigator.of(context).canPop();

        final bool isSplit =
            MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax;

        final Widget loginForm = SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            SirkuitSpacing.s16,
            canPop && !isSplit ? 0 : SirkuitSpacing.s16,
            SirkuitSpacing.s16,
            SirkuitSpacing.s24,
          ),
          child: SirkuitAdaptiveBody(
            maxWidth: 460,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isSplit && canPop) ...[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: tokens.textPrimary,
                      ),
                      onPressed: () => context.pop(),
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s8),
                ],
                Padding(
                  padding: EdgeInsets.only(
                    top: canPop || isSplit
                        ? SirkuitSpacing.s4
                        : SirkuitSpacing.s16,
                  ),
                  child: Column(
                    children: [
                      if (!isSplit) ...[
                        Image.asset(
                          'assets/images/vbat_logo_shadow.png',
                          width: 154,
                          height: 56,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: tokens.bgBrandSubtle,
                                  borderRadius: BorderRadius.circular(
                                    SirkuitSpacing.r16,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: const SirkuitIcon(
                                  SirkuitIconName.tools,
                                  size: 28,
                                ),
                              ),
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                      ],
                      Text(
                        'Masuk ke VBAT Ponsel',
                        textAlign: isSplit ? TextAlign.left : TextAlign.center,
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                      if (widget.expired) ...[
                        const SizedBox(height: SirkuitSpacing.s8),
                        Text(
                          'Sesi berakhir. Silakan masuk kembali.',
                          textAlign: isSplit
                              ? TextAlign.left
                              : TextAlign.center,
                          style: SirkuitTypography.bodyMd(tokens.textWarning),
                        ),
                      ],
                    ],
                  ),
                ),
                      const SizedBox(height: 14),
                      SirkuitTextField(
                        controller: _emailController,
                        label: 'Email',
                        hintText: 'nama@email.com',
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                      ),
                      const SizedBox(height: 14),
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
                          onPressed: () =>
                              setState(() => _isObscure = !_isObscure),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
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
                      const SizedBox(height: 14),
                      SirkuitButton(
                        label: 'Masuk',
                        isLoading: _isLoading,
                        onPressed: (_isButtonEnabled && !_isLoading)
                            ? _handleLogin
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: Divider(
                              color: tokens.borderDefault,
                              height: 1,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: SirkuitSpacing.s12,
                            ),
                            child: Text(
                              'atau',
                              style: SirkuitTypography.bodySm(
                                tokens.textTertiary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Divider(
                              color: tokens.borderDefault,
                              height: 1,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      _buildSSOButton(
                        tokens,
                        label: 'Lanjutkan dengan Google',
                        leading: _buildSSOAssetIcon(
                          'assets/images/google_logo.png',
                          fallbackIcon: Icons.g_mobiledata_rounded,
                          fallbackColor: const Color(0xFFEA4335),
                        ),
                        onPressed: () => _handleSSOLogin('Google'),
                      ),
                      const SizedBox(height: 14),
                      _buildSSOButton(
                        tokens,
                        label: 'Lanjutkan dengan Apple',
                        leading: _buildSSOAssetIcon(
                          'assets/images/apple_logo.png',
                          fallbackIcon: Icons.apple_rounded,
                          fallbackColor: tokens.textPrimary,
                          tintColor: isDark ? tokens.textPrimary : null,
                        ),
                        onPressed: () => _handleSSOLogin('Apple'),
                      ),
                      const SizedBox(height: 14),
                      _buildSSOButton(
                        tokens,
                        label: 'Lanjutkan dengan Facebook',
                        leading: _buildSSOAssetIcon(
                          'assets/images/facebook_logo.png',
                          fallbackIcon: Icons.facebook_rounded,
                          fallbackColor: const Color(0xFF1877F2),
                        ),
                        onPressed: () => _handleSSOLogin('Facebook'),
                      ),
                      const SizedBox(height: 14),
                      _buildSSOButton(
                        tokens,
                        label: 'Lanjutkan dengan WhatsApp',
                        leading: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(
                            color: Color(0xFF25D366),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.call_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                        onPressed: () => _handleSSOLogin('WhatsApp'),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            'Belum punya akun? ',
                            style: SirkuitTypography.bodyMd(
                              tokens.textSecondary,
                            ),
                          ),
                          GestureDetector(
                            onTap: () => context.push('/register'),
                            child: Text(
                              'Daftar',
                              style: SirkuitTypography.labelLg(
                                tokens.textBrand,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Saved PDFs stay readable while the server cannot verify the login.
                      if (OfflineMediaManager
                          .activeLicensesForCurrentUser
                          .isNotEmpty) ...[
                        SirkuitButton(
                          label: 'Buka bacaan offline',
                          variant: SirkuitButtonVariant.secondary,
                          onPressed: () => context.push('/offline-downloads'),
                        ),
                        const SizedBox(height: 8),
                      ],
                      SirkuitButton(
                        label: 'Masuk sebagai tamu',
                        variant: SirkuitButtonVariant.tertiary,
                        onPressed: _continueAsGuest,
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
            appBar: (canPop && !isSplit)
                ? AppBar(
                    backgroundColor: tokens.bgSurface,
                    surfaceTintColor: Colors.transparent,
                    elevation: 0,
                    shape: isDark
                        ? Border(bottom: BorderSide(color: tokens.borderDefault))
                        : null,
                    leading: IconButton(
                      icon: Icon(
                        Icons.arrow_back_rounded,
                        color: tokens.textPrimary,
                      ),
                      onPressed: () => context.pop(),
                    ),
                  )
                : null,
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
                          child: Center(child: loginForm),
                        ),
                      ],
                    )
                  : loginForm,
            ),
          ),
        );
      },
    );
  }

  Widget _buildSSOAssetIcon(
    String imagePath, {
    required IconData fallbackIcon,
    required Color fallbackColor,
    Color? tintColor,
  }) {
    return Image.asset(
      imagePath,
      width: 20,
      height: 20,
      fit: BoxFit.contain,
      color: tintColor,
      errorBuilder: (context, error, stackTrace) => Icon(
        fallbackIcon,
        color: fallbackColor,
        size: 20,
      ),
    );
  }

  Widget _buildSSOButton(
    SirkuitColors tokens, {
    required String label,
    required Widget leading,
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
            leading,
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.labelLg(tokens.textPrimary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
