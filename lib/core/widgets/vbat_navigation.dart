import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/pulsing_signal_dot.dart';

/// Definisi tujuan navigasi utama Sirkuit v1.
class VbatNavDestination {
  final int logicalIndex;
  final String label;
  final IconData icon;
  final IconData? inactiveIcon;

  const VbatNavDestination({
    required this.logicalIndex,
    required this.label,
    required this.icon,
    this.inactiveIcon,
  });
}

/// Urutan tampilan BottomNav: 2 kiri (Beranda, Belanja), 1 tengah menonjol (Belajar), 2 kanan (Informasi, Akun).
const List<VbatNavDestination> vbatLeftDestinations = [
  VbatNavDestination(
    logicalIndex: 0,
    label: 'Beranda',
    icon: Icons.home_rounded,
    inactiveIcon: Icons.home_outlined,
  ),
  VbatNavDestination(
    logicalIndex: 1,
    label: 'Belanja',
    icon: Icons.storefront_rounded,
    inactiveIcon: Icons.storefront_outlined,
  ),
];

const VbatNavDestination vbatCenterDestination = VbatNavDestination(
  logicalIndex: 2,
  label: 'Belajar',
  icon: Icons.school_rounded,
);

const List<VbatNavDestination> vbatRightDestinations = [
  VbatNavDestination(
    logicalIndex: 3,
    label: 'Informasi',
    icon: Icons.campaign_rounded,
    inactiveIcon: Icons.campaign_outlined,
  ),
  VbatNavDestination(
    logicalIndex: 4,
    label: 'Akun',
    icon: Icons.person_rounded,
    inactiveIcon: Icons.person_outline_rounded,
  ),
];

final List<VbatNavDestination> vbatPrimaryDestinations = [
  ...vbatLeftDestinations,
  vbatCenterDestination,
  ...vbatRightDestinations,
];

/// Navigasi bawah untuk layout Compact (< 600 dp) dengan 1 tombol tengah menonjol (Belajar).
class VbatBottomNav extends StatelessWidget {
  final int activeLogicalIndex;
  final SirkuitColors tokens;
  final ValueChanged<int> onSelectLogicalIndex;
  final Map<int, GlobalKey>? destinationKeys;

  const VbatBottomNav({
    super.key,
    required this.activeLogicalIndex,
    required this.tokens,
    required this.onSelectLogicalIndex,
    this.destinationKeys,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = ThemeManager.isDark(context);
    final double bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    const double barHeight = 64.0;
    final bool isCenterSelected =
        activeLogicalIndex == vbatCenterDestination.logicalIndex;

    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(
          top: BorderSide(color: tokens.borderDefault, width: 1),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
      ),
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: SizedBox(
        height: barHeight,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Row(
              children: [
                for (final dest in vbatLeftDestinations)
                  Expanded(
                    key: destinationKeys?[dest.logicalIndex],
                    child: _NavDestinationItem(
                      destination: dest,
                      isSelected: activeLogicalIndex == dest.logicalIndex,
                      tokens: tokens,
                      pillPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      spacing: 2,
                      onTap: () => onSelectLogicalIndex(dest.logicalIndex),
                    ),
                  ),
                // Ruang tengah untuk tombol menonjol Belajar + label di bawahnya
                Expanded(
                  key: destinationKeys?[vbatCenterDestination.logicalIndex],
                  child: Semantics(
                    selected: isCenterSelected,
                    button: true,
                    label: vbatCenterDestination.label,
                    child: GestureDetector(
                      onTap: () => onSelectLogicalIndex(
                        vbatCenterDestination.logicalIndex,
                      ),
                      behavior: HitTestBehavior.opaque,
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 7),
                          child: Text(
                            vbatCenterDestination.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SirkuitTypography.labelSm(
                              isCenterSelected
                                  ? tokens.textBrand
                                  : tokens.textTertiary,
                            ).copyWith(
                              fontWeight: isCenterSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                for (final dest in vbatRightDestinations)
                  Expanded(
                    key: destinationKeys?[dest.logicalIndex],
                    child: _NavDestinationItem(
                      destination: dest,
                      isSelected: activeLogicalIndex == dest.logicalIndex,
                      tokens: tokens,
                      pillPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 2,
                      ),
                      spacing: 2,
                      onTap: () => onSelectLogicalIndex(dest.logicalIndex),
                    ),
                  ),
              ],
            ),
            // Tombol tengah menonjol (Belajar)
            Positioned(
              top: -20,
              child: _CenterProminentNavButton(
                destination: vbatCenterDestination,
                isSelected: isCenterSelected,
                isDark: isDark,
                tokens: tokens,
                onTap: () =>
                    onSelectLogicalIndex(vbatCenterDestination.logicalIndex),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CenterProminentNavButton extends StatelessWidget {
  final VbatNavDestination destination;
  final bool isSelected;
  final bool isDark;
  final SirkuitColors tokens;
  final VoidCallback onTap;

  const _CenterProminentNavButton({
    required this.destination,
    required this.isSelected,
    required this.isDark,
    required this.tokens,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final List<Color> gradientColors = isSelected
        ? [
            tokens.actionPrimary,
            isDark ? const Color(0xFF4C83D1) : const Color(0xFF2B6BD1),
          ]
        : [
            isDark ? tokens.bgSurfaceRaised : tokens.bgBrandSubtle,
            isDark ? tokens.bgSurface : tokens.bgSurface,
          ];

    return Semantics(
      selected: isSelected,
      button: true,
      label: destination.label,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors,
              ),
              border: Border.all(
                color: isSelected
                    ? tokens.bgSurface
                    : tokens.actionPrimary.withValues(alpha: isDark ? 0.5 : 0.35),
                width: 3,
              ),
              boxShadow: SirkuitShadows.prominentNavCta(
                tokens,
                isSelected: isSelected,
                isDark: isDark,
              ),
            ),
            child: Icon(
              destination.icon,
              size: 26,
              color: isSelected ? tokens.actionOnPrimary : tokens.textBrand,
            ),
          ),
        ),
      ),
    );
  }
}

/// Navigasi samping untuk layout Medium & Expanded (>= 600 dp).
class VbatNavRail extends StatelessWidget {
  final int activeLogicalIndex;
  final SirkuitColors tokens;
  final ValueChanged<int> onSelectLogicalIndex;
  final Map<int, GlobalKey>? destinationKeys;

  const VbatNavRail({
    super.key,
    required this.activeLogicalIndex,
    required this.tokens,
    required this.onSelectLogicalIndex,
    this.destinationKeys,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = ThemeManager.isDark(context);
    final double topPadding = MediaQuery.of(context).padding.top;

    return Container(
      width: 96,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(
          right: BorderSide(color: tokens.borderDefault, width: 1),
        ),
      ),
      padding: EdgeInsets.only(
        top: topPadding + SirkuitSpacing.s24,
        left: SirkuitSpacing.s12,
        right: SirkuitSpacing.s12,
        bottom: SirkuitSpacing.s16,
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              border: Border.all(
                color: isDark ? tokens.borderDefault : const Color(0xFFE2E8F0),
              ),
            ),
            clipBehavior: Clip.antiAlias,
            padding: const EdgeInsets.all(6),
            child: Image.asset(
              'assets/images/vbat_logo.png',
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(height: SirkuitSpacing.s16),
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final dest in vbatPrimaryDestinations) ...[
                    if (dest.logicalIndex ==
                        vbatCenterDestination.logicalIndex) ...[
                      KeyedSubtree(
                        key: destinationKeys?[dest.logicalIndex],
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: SirkuitSpacing.s4),
                            _CenterProminentNavButton(
                              destination: dest,
                              isSelected:
                                  activeLogicalIndex == dest.logicalIndex,
                              isDark: isDark,
                              tokens: tokens,
                              onTap: () =>
                                  onSelectLogicalIndex(dest.logicalIndex),
                            ),
                            const SizedBox(height: SirkuitSpacing.s4),
                            Text(
                              dest.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SirkuitTypography.labelSm(
                                activeLogicalIndex == dest.logicalIndex
                                    ? tokens.textBrand
                                    : tokens.textTertiary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ] else
                      KeyedSubtree(
                        key: destinationKeys?[dest.logicalIndex],
                        child: _NavDestinationItem(
                          destination: dest,
                          isSelected: activeLogicalIndex == dest.logicalIndex,
                          tokens: tokens,
                          pillPadding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 4,
                          ),
                          spacing: 4,
                          onTap: () => onSelectLogicalIndex(dest.logicalIndex),
                        ),
                      ),
                    const SizedBox(height: SirkuitSpacing.s12),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NavDestinationItem extends StatelessWidget {
  final VbatNavDestination destination;
  final bool isSelected;
  final SirkuitColors tokens;
  final EdgeInsetsGeometry pillPadding;
  final double spacing;
  final VoidCallback onTap;

  const _NavDestinationItem({
    required this.destination,
    required this.isSelected,
    required this.tokens,
    required this.pillPadding,
    required this.spacing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final Color fgColor = isSelected ? tokens.textBrand : tokens.textTertiary;

    return Semantics(
      selected: isSelected,
      button: true,
      label: destination.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SirkuitSpacing.minTouchTarget,
            minWidth: SirkuitSpacing.minTouchTarget,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: pillPadding,
                decoration: BoxDecoration(
                  color: isSelected ? tokens.bgBrandSubtle : Colors.transparent,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                ),
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      isSelected
                          ? destination.icon
                          : (destination.inactiveIcon ?? destination.icon),
                      color: fgColor,
                      size: 24,
                    ),
                    if (destination.logicalIndex == 4)
                      ValueListenableBuilder<bool>(
                        valueListenable: SessionManager.isProfileCompleteNotifier,
                        builder: (context, isComplete, _) {
                          return ValueListenableBuilder<bool>(
                            valueListenable: SessionManager.isLoggedIn,
                            builder: (context, isLoggedIn, _) {
                              if (isLoggedIn && !isComplete) {
                                return const Positioned(
                                  top: -3,
                                  right: -4,
                                  child: PulsingSignalDot(size: 8.0),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          );
                        },
                      ),
                  ],
                ),
              ),
              SizedBox(height: spacing),
              Text(
                destination.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.labelSm(fgColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
