import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 1800), _navigateNext);
  }

  Future<void> _navigateNext() async {
    // A slow server restores the session later, while the app is already open.
    await SessionManager.started.timeout(
      const Duration(seconds: 3),
      onTimeout: () {},
    );
    if (!mounted) return;
    final prefs = await SharedPreferences.getInstance();
    final bool hasSeenOnboarding = prefs.getBool('has_seen_onboarding') ?? false;
    if (!mounted) return;
    context.go(hasSeenOnboarding ? '/main' : '/onboarding');
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: tokens.bgBrand,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: SirkuitSpacing.s24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/vbat_logo_shadow.png',
                    width: 220,
                    height: 80,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) => Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: tokens.textOnBrand.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      ),
                      alignment: Alignment.center,
                      child: const SirkuitIcon(
                        SirkuitIconName.tools,
                        size: 44,
                      ),
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Text(
                    'Belajar & belanja untuk teknisi HP',
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.bodyMd(tokens.textOnBrand),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
