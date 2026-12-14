import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class GamificationBadgesSection extends StatelessWidget {
  final bool? isDark;

  const GamificationBadgesSection({super.key, this.isDark});

  static const List<Map<String, dynamic>> _featuredBadges = [
    {
      'code': 'first_login',
      'name': 'Pemula',
      'description': 'Langkah awal menuju kehebatan teknisi',
      'icon': SirkuitIconName.flame,
      'hue': SirkuitIconHue.orange,
      'xp': 50,
    },
    {
      'code': 'streak_7',
      'name': 'Streak 7',
      'description': 'Belajar 7 hari berturut-turut',
      'icon': SirkuitIconName.flame,
      'hue': SirkuitIconHue.orange,
      'xp': 200,
    },
    {
      'code': 'certified',
      'name': 'Lulus kelas',
      'description': 'Mendapatkan sertifikat resmi VBAT',
      'icon': SirkuitIconName.certificate,
      'hue': SirkuitIconHue.green,
      'xp': 300,
    },
    {
      'code': 'hs_unlocked',
      'name': 'HS terbuka',
      'description': 'Membuka akses panduan Hardware Solution',
      'icon': SirkuitIconName.tools,
      'hue': SirkuitIconHue.orange,
      'xp': 250,
    },
  ];

  static const List<Map<String, dynamic>> _allBadges = [
    ..._featuredBadges,
    {
      'code': 'lesson_complete',
      'name': 'Tamat materi',
      'description': 'Menyelesaikan modul pelajaran pertama',
      'icon': SirkuitIconName.ebook,
      'hue': SirkuitIconHue.green,
      'xp': 100,
    },
    {
      'code': 'quiz_master',
      'name': 'Rajin kuis',
      'description': 'Lulus 10 kuis dengan nilai sempurna',
      'icon': SirkuitIconName.gradcap,
      'hue': SirkuitIconHue.blue,
      'xp': 150,
    },
  ];

  void _showBadgeDialog(
    BuildContext context,
    Map<String, dynamic> badge,
    bool isUnlocked,
  ) {
    final tokens = ThemeManager.tokens(context);

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r24),
        ),
        backgroundColor: tokens.bgSurface,
        child: Padding(
          padding: const EdgeInsets.all(SirkuitSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Opacity(
                opacity: isUnlocked ? 1.0 : 0.45,
                child: SirkuitIconTile(
                  icon: badge['icon'] as SirkuitIconName,
                  hue: badge['hue'] as SirkuitIconHue,
                  size: SirkuitIconTileSize.s48,
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text(
                badge['name'] as String,
                style: SirkuitTypography.titleMd(tokens.textPrimary),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Text(
                badge['description'] as String,
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.bgBrandSubtle,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    ),
                    child: Text(
                      '+${badge['xp']} XP',
                      style: SirkuitTypography.labelMd(tokens.textBrand),
                    ),
                  ),
                  const SizedBox(width: SirkuitSpacing.s8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: isUnlocked
                          ? tokens.statusSuccess.withValues(alpha: 0.14)
                          : tokens.bgMuted,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isUnlocked
                              ? Icons.check_circle_rounded
                              : Icons.lock_rounded,
                          size: 14,
                          color: isUnlocked
                              ? tokens.textSuccess
                              : tokens.textTertiary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isUnlocked ? 'Terbuka' : 'Terkunci',
                          style: SirkuitTypography.labelMd(
                            isUnlocked
                                ? tokens.textSuccess
                                : tokens.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s24),
              SirkuitButton(
                label: 'Tutup',
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAllBadgesSheet(
    BuildContext context,
    SirkuitColors tokens,
    Set<String> unlocked,
    int streakDays,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(SirkuitSpacing.r24),
            ),
          ),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: tokens.borderStrong,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                      ),
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Text(
                    'Badge & pencapaian',
                    style: SirkuitTypography.titleMd(tokens.textPrimary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: tokens.bgPromoSubtle,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                    ),
                    child: Row(
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 24)),
                        const SizedBox(width: SirkuitSpacing.s12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Streak $streakDays hari',
                                style: SirkuitTypography.titleSm(
                                  tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tonton 1 materi hari ini agar streak tidak putus.',
                                style: SirkuitTypography.bodySm(
                                  tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 16,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.95,
                        ),
                    itemCount: _allBadges.length,
                    itemBuilder: (itemCtx, idx) {
                      final badge = _allBadges[idx];
                      final bool isUnlocked = unlocked.contains(badge['code']);
                      return GestureDetector(
                        onTap: () {
                          Navigator.of(ctx).pop();
                          _showBadgeDialog(context, badge, isUnlocked);
                        },
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            SirkuitIconTile(
                              icon: badge['icon'] as SirkuitIconName,
                              hue: badge['hue'] as SirkuitIconHue,
                              size: SirkuitIconTileSize.s48,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              badge['name'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: SirkuitTypography.labelSm(
                                isUnlocked
                                    ? tokens.textSecondary
                                    : tokens.textDisabled,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, currentThemeMode, _) {
        final bool effectiveDark = isDark ?? ThemeManager.isDark(context);
        final tokens = effectiveDark ? SirkuitColors.dark : SirkuitColors.light;

        return ValueListenableBuilder<Set<String>>(
          valueListenable: SessionManager.unlockedBadgeCodes,
          builder: (context, unlocked, _) {
            return ValueListenableBuilder<int>(
              valueListenable: SessionManager.streakDaysNotifier,
              builder: (context, streakDays, _) {
                return Container(
                  padding: const EdgeInsets.all(SirkuitSpacing.s16),
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Badge & pencapaian',
                            style: SirkuitTypography.titleSm(
                              tokens.textPrimary,
                            ),
                          ),
                          InkWell(
                            onTap: () => _showAllBadgesSheet(
                              context,
                              tokens,
                              unlocked,
                              streakDays,
                            ),
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r4,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 2,
                              ),
                              child: Text(
                                'Lihat semua',
                                style: SirkuitTypography.labelMd(
                                  tokens.textBrand,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (int i = 0; i < _featuredBadges.length; i++) ...[
                            if (i > 0) const SizedBox(width: SirkuitSpacing.s12),
                            Expanded(
                              child: _buildFeaturedBadgeItem(
                                context,
                                tokens,
                                _featuredBadges[i],
                                unlocked.contains(_featuredBadges[i]['code']),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildFeaturedBadgeItem(
    BuildContext context,
    SirkuitColors tokens,
    Map<String, dynamic> badge,
    bool isUnlocked,
  ) {
    return GestureDetector(
      onTap: () => _showBadgeDialog(context, badge, isUnlocked),
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SirkuitIconTile(
            icon: badge['icon'] as SirkuitIconName,
            hue: badge['hue'] as SirkuitIconHue,
            size: SirkuitIconTileSize.s48,
          ),
          const SizedBox(height: 4),
          Text(
            badge['name'] as String,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: SirkuitTypography.labelSm(
              isUnlocked ? tokens.textSecondary : tokens.textDisabled,
            ),
          ),
        ],
      ),
    );
  }
}
