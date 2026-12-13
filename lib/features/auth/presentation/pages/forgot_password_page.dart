import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final TextEditingController _emailController = TextEditingController();
  String? _errorText;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading) return;
    final email = _emailController.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      setState(() => _errorText = 'Format email belum benar');
      return;
    }
    setState(() {
      _errorText = null;
      _loading = true;
    });
    final res = await SessionManager.forgotPasswordWithApi(email);
    if (!mounted) return;
    setState(() => _loading = false);
    final message = res['message'] as String?;
    if (message != null && message.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
    if (res['success'] == true) {
      context.push('/otp-verification', extra: email);
    }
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
                  'Lupa kata sandi',
                  style: SirkuitTypography.display(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                Text(
                  'Masukkan email akunmu. Kami kirim kode verifikasi untuk membuat kata sandi baru.',
                  style: SirkuitTypography.bodyMd(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s20),
                SirkuitTextField(
                  controller: _emailController,
                  label: 'Email',
                  hintText: 'teknisi@vbat.com',
                  errorText: _errorText,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (_) {
                    if (_errorText != null) {
                      setState(() => _errorText = null);
                    }
                  },
                ),
                const SizedBox(height: SirkuitSpacing.s20),
                SirkuitButton(
                  label: 'Kirim kode verifikasi',
                  isLoading: _loading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
