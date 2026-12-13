import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/vbat_navigation.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_page.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/home_page.dart';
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

  @override
  void initState() {
    super.initState();
    _currentIndex = SessionManager.currentTabIndex.value;
    SessionManager.currentTabIndex.addListener(_onTabChangedExternally);
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    SessionManager.currentTabIndex.removeListener(_onTabChangedExternally);
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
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
            if (!SessionManager.isLoggedIn.value && mounted) {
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

        if (useRail) {
          return Scaffold(
            backgroundColor: tokens.bgCanvas,
            resizeToAvoidBottomInset: false,
            body: Row(
              children: [
                VbatNavRail(
                  activeLogicalIndex: _currentIndex,
                  tokens: tokens,
                  onSelectLogicalIndex: _handleSelectTab,
                ),
                Expanded(child: bodyContent),
              ],
            ),
          );
        }

        return Scaffold(
          backgroundColor: tokens.bgCanvas,
          resizeToAvoidBottomInset: false,
          body: bodyContent,
          bottomNavigationBar: VbatBottomNav(
            activeLogicalIndex: _currentIndex,
            tokens: tokens,
            onSelectLogicalIndex: _handleSelectTab,
          ),
        );
      },
    );
  }
}
