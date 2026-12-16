import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'slide_satu.dart';
import 'slide_dua.dart';
import 'slide_tiga.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
    });
  }

  void _goToNext() {
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _markSeenAndNavigate(String route) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_seen_onboarding', true);
      if (route == '/main' && !(prefs.getBool('has_seen_app_tour') ?? false)) {
        SessionManager.currentTabIndex.value = 0;
        SessionManager.showAppTour.value = true;
      }
    } catch (_) {}
    if (mounted) {
      context.go(route);
    }
  }

  void _skip() {
    _markSeenAndNavigate('/main');
  }

  @override
  void dispose() {
    _pageController.dispose();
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
              child: SirkuitAdaptiveBody(
                maxWidth: 760,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    // Header "Lewati"
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        SirkuitSpacing.s16,
                        SirkuitSpacing.s4,
                        SirkuitSpacing.s16,
                        0,
                      ),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: _currentPage == 2
                            ? const SizedBox(height: 40)
                            : TextButton(
                                onPressed: _skip,
                                style: TextButton.styleFrom(
                                  foregroundColor: tokens.textBrand,
                                  minimumSize: const Size(0, 40),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: SirkuitSpacing.s8,
                                  ),
                                ),
                                child: Text(
                                  'Lewati',
                                  style: SirkuitTypography.labelLg(
                                    tokens.textBrand,
                                  ),
                                ),
                              ),
                      ),
                    ),

                    // PageView Area
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        onPageChanged: _onPageChanged,
                        physics: const BouncingScrollPhysics(),
                        children: const [SlideSatu(), SlideDua(), SlideTiga()],
                      ),
                    ),

                    // Indikator Dots (h: 8, w: 52 — Figma 16:1214)
                    Padding(
                      padding: const EdgeInsets.only(top: SirkuitSpacing.s8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          3,
                          (index) => _buildDot(index, tokens),
                        ),
                      ),
                    ),

                    // Footer CTA (pt: 16, px: 16, pb: 40 — Figma 16:1218)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        SirkuitSpacing.s16,
                        SirkuitSpacing.s16,
                        SirkuitSpacing.s16,
                        SirkuitSpacing.s24,
                      ),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: _currentPage == 2
                            ? _buildFinalControls()
                            : _buildNextControls(),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildDot(int index, SirkuitColors tokens) {
    final bool isActive = _currentPage == index;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      margin: const EdgeInsets.symmetric(horizontal: 3),
      height: 8,
      width: isActive ? 24 : 8,
      decoration: BoxDecoration(
        color: isActive ? tokens.actionPrimary : tokens.borderStrong,
        borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
      ),
    );
  }

  Widget _buildNextControls() {
    return Column(
      key: const ValueKey('nextControls'),
      children: [
        SirkuitButton(
          label: 'Lanjut',
          onPressed: _goToNext,
        ),
        const SizedBox(height: SirkuitSpacing.s8),
        SirkuitButton(
          label: 'Lanjutkan sebagai tamu',
          variant: SirkuitButtonVariant.tertiary,
          onPressed: () => _markSeenAndNavigate('/main'),
        ),
      ],
    );
  }

  Widget _buildFinalControls() {
    return Column(
      key: const ValueKey('finalControls'),
      children: [
        SirkuitButton(
          label: 'Daftar Sekarang',
          onPressed: () => _markSeenAndNavigate('/register'),
        ),
        const SizedBox(height: SirkuitSpacing.s12),
        SirkuitButton(
          label: 'Sudah Punya Akun? Masuk',
          variant: SirkuitButtonVariant.secondary,
          onPressed: () => _markSeenAndNavigate('/login'),
        ),
        const SizedBox(height: SirkuitSpacing.s8),
        SirkuitButton(
          label: 'Lanjutkan sebagai tamu',
          variant: SirkuitButtonVariant.tertiary,
          onPressed: () => _markSeenAndNavigate('/main'),
        ),
      ],
    );
  }
}
