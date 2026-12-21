import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/vbat_navigation.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_page.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/home_page.dart';
import 'package:vbat_ponsel/features/main_navigation/presentation/widgets/app_tour_overlay.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/guest_profile_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/profile_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/shop_page.dart';

class MainScaffold extends StatefulWidget {
  const MainScaffold({super.key});

  @override
  State<MainScaffold> createState() => _MainScaffoldState();
}

class _MainScaffoldState extends State<MainScaffold> {
  int _currentIndex = 0;
  int _tourStep = 0;
  final Map<int, GlobalKey> _navKeys = {
    0: GlobalKey(),
    1: GlobalKey(),
    2: GlobalKey(),
    3: GlobalKey(),
    4: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    _currentIndex = SessionManager.currentTabIndex.value;
    SessionManager.currentTabIndex.addListener(_onTabChangedExternally);
    SessionManager.showAppTour.addListener(_onTourToggled);
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    SessionManager.currentTabIndex.removeListener(_onTabChangedExternally);
    SessionManager.showAppTour.removeListener(_onTourToggled);
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onTourToggled() {
    if (!mounted) return;
    if (SessionManager.showAppTour.value) {
      setState(() {
        _tourStep = 0;
      });
    } else {
      setState(() {});
    }
  }

  Future<void> _finishTour() async {
    SessionManager.showAppTour.value = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('has_seen_app_tour', true);
    } catch (_) {}
  }

  void _nextTourStep() {
    if (_tourStep + 1 >= kVbatAppTourSteps.length) {
      _finishTour();
      return;
    }
    setState(() {
      _tourStep += 1;
    });
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  void _onTabChangedExternally() {
    if (!mounted) return;
    final target = SessionManager.currentTabIndex.value;
    if (target == 4 && !SessionManager.isLoggedIn.value) {
      context.push('/login');
      return;
    }
    setState(() {
      _currentIndex = target;
    });
  }

  void _handleSelectTab(int logicalIndex) {
    final bool requiresLogin =
        logicalIndex == 2 || logicalIndex == 3 || logicalIndex == 4;
    if (requiresLogin && !SessionManager.isLoggedIn.value) {
      context.push('/login');
      return;
    }
    SessionManager.currentTabIndex.value = logicalIndex;
  }

  // Indeks logis dipertahankan agar pemanggil SessionManager.currentTabIndex tetap kompatibel:
  // 0: Beranda, 1: Belanja (Shop), 2: Belajar, 3: Informasi (Forum), 4: Akun (Profile)
  List<Widget> get _pages => [
    const HomePage(),
    const ShopPage(),
    const LearningPage(),
    const ForumPage(),
    ValueListenableBuilder<bool>(
      valueListenable: SessionManager.isLoggedIn,
      builder: (context, isLoggedIn, child) {
        if (!isLoggedIn) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            // Not when another page, such as the login itself, has taken over.
            if (!SessionManager.isLoggedIn.value &&
                mounted &&
                ModalRoute.of(this.context)?.isCurrent != false) {
              context.push('/login');
            }
          });
          return const GuestProfilePage();
        }
        return const ProfilePage();
      },
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool useRail = SirkuitBreakpoints.useNavRail(screenWidth);

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, currentMode, _) {
        final SirkuitColors tokens = ThemeManager.tokens(context);
        final Widget bodyContent = _pages[_currentIndex];

        final Widget shell = useRail
            ? Scaffold(
                backgroundColor: tokens.bgCanvas,
                resizeToAvoidBottomInset: false,
                body: Row(
                  children: [
                    VbatNavRail(
                      activeLogicalIndex: _currentIndex,
                      tokens: tokens,
                      destinationKeys: _navKeys,
                      onSelectLogicalIndex: _handleSelectTab,
                    ),
                    Expanded(child: bodyContent),
                  ],
                ),
              )
            : Scaffold(
                backgroundColor: tokens.bgCanvas,
                resizeToAvoidBottomInset: false,
                body: bodyContent,
                bottomNavigationBar: VbatBottomNav(
                  activeLogicalIndex: _currentIndex,
                  tokens: tokens,
                  destinationKeys: _navKeys,
                  onSelectLogicalIndex: _handleSelectTab,
                ),
              );

        return ValueListenableBuilder<bool>(
          valueListenable: SessionManager.showAppTour,
          builder: (context, tourVisible, _) {
            if (!tourVisible) return shell;
            return Stack(
              children: [
                shell,
                Positioned.fill(
                  child: AppTourOverlay(
                    stepIndex: _tourStep,
                    useRail: useRail,
                    destinationKeys: _navKeys,
                    onNext: _nextTourStep,
                    onSkip: _finishTour,
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
