import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  int _percentage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startLoading();
  }

  void _startLoading() {
    // 25ms per percent will take 2.5 seconds to reach 100%
    _timer = Timer.periodic(const Duration(milliseconds: 25), (timer) async {
      if (!mounted) return;
      if (_percentage < 100) {
        setState(() {
          _percentage += 1;
        });
      } else {
        _timer?.cancel();
        final prefs = await SharedPreferences.getInstance();
        final bool hasSeenOnboarding =
            prefs.getBool('has_seen_onboarding') ?? false;
        if (!mounted) return;
        if (hasSeenOnboarding) {
          context.go('/main');
        } else {
          context.go('/onboarding');
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);

    return Scaffold(
      backgroundColor: tokens.bgBrand,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s24),
          child: Column(
            children: [
              const Spacer(),
              Image.asset(
                'assets/images/vbat_logo_shadow.png',
                height: 88,
                errorBuilder: (context, error, stackTrace) => Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    color: tokens.textOnBrand.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  ),
                  child: Icon(
                    Icons.build_rounded,
                    color: tokens.textOnBrand,
                    size: 44,
                  ),
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text(
                'Belajar & belanja untuk teknisi HP',
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodyMd(
                  tokens.textOnBrand.withValues(alpha: 0.9),
                ),
              ),
              const Spacer(),
              Text(
                'Memuat $_percentage%',
                style: SirkuitTypography.bodySm(
                  tokens.textOnBrand.withValues(alpha: 0.8),
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Container(
                width: 180,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.textOnBrand.withValues(alpha: 0.24),
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 50),
                    width: 180 * (_percentage / 100),
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.textOnBrand,
                      borderRadius: BorderRadius.circular(
                        SirkuitSpacing.rFull,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s32),
            ],
          ),
        ),
      ),
    );
  }
}
