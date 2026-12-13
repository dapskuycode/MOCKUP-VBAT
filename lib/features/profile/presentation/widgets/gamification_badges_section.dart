import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class GamificationBadgesSection extends StatelessWidget {
  final bool? isDark;

  const GamificationBadgesSection({
    super.key,
    this.isDark,
  });

  final List<Map<String, dynamic>> _badges = const [
    {
      'code': 'first_login',
      'name': 'Pemula',
      'description': 'Langkah awal menuju kehebatan teknisi',
      'icon': SirkuitIconName.flame,
      'hue': SirkuitIconHue.orange,
      'xp': 50,
    },
    {
      'code': 'lesson_complete',
      'name': 'Tamat Materi',
      'description': 'Menyelesaikan modul pelajaran pertama',
      'icon': SirkuitIconName.ebook,
      'hue': SirkuitIconHue.green,
      'xp': 100,
    },
    {
      'code': 'quiz_master',
      'name': 'Rajin Kuis',
      'description': 'Lulus 10 kuis dengan nilai sempurna',
      'icon': SirkuitIconName.gradcap,
      'hue': SirkuitIconHue.blue,
      'xp': 150,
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
      'name': 'Lulus Kelas',
      'description': 'Mendapatkan sertifikat resmi VBAT',
      'icon': SirkuitIconName.certificate,
      'hue': SirkuitIconHue.green,
      'xp': 300,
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

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, currentThemeMode, _) {
        final bool effectiveDark = isDark ?? ThemeManager.isDark(context);
        final tokens = effectiveDark ? SirkuitColors.dark : SirkuitColors.light;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Streak Tracker Bar
            ValueListenableBuilder<int>(
              valueListenable: SessionManager.streakDaysNotifier,
              builder: (context, streakDays, _) {
                return Container(
                  margin: const EdgeInsets.only(bottom: SirkuitSpacing.s16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: SirkuitSpacing.s16,
                    vertical: SirkuitSpacing.s12,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgPromoSubtle,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                    border: Border.all(
                      color: tokens.badgePromo.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    children: [
                      const SirkuitIconTile(
                        icon: SirkuitIconName.flame,
                        hue: SirkuitIconHue.orange,
                        size: SirkuitIconTileSize.s40,
                      ),
                      const SizedBox(width: SirkuitSpacing.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '$streakDays Hari Berturut-turut!',
                              style: SirkuitTypography.titleSm(
                                tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Belajar tiap hari untuk raih badge Streak Master',
                              style: SirkuitTypography.bodySm(
                                tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // 2. Card Badge & Pencapaian (Figma A1 Akun)
            ValueListenableBuilder<Set<String>>(
              valueListenable: SessionManager.unlockedBadgeCodes,
              builder: (context, unlocked, _) {
                return Container(
                  padding: const EdgeInsets.all(SirkuitSpacing.s16),
                  margin: const EdgeInsets.only(bottom: SirkuitSpacing.s16),
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                    border: Border.all(color: tokens.borderDefault),
                    boxShadow: SirkuitShadows.card(effectiveDark),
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
                          Text(
                            '${unlocked.length}/${_badges.length} terbuka',
                            style: SirkuitTypography.labelMd(tokens.textBrand),
                          ),
                        ],
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      SizedBox(
                        height: 82,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          physics: const BouncingScrollPhysics(),
                          itemCount: _badges.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: SirkuitSpacing.s16),
                          itemBuilder: (ctx, i) {
                            final badge = _badges[i];
                            final bool isUnlocked = unlocked.contains(
                              badge['code'],
                            );

                            return GestureDetector(
                              onTap: () =>
                                  _showBadgeDialog(context, badge, isUnlocked),
                              child: SizedBox(
                                width: 64,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Opacity(
                                      opacity: isUnlocked ? 1.0 : 0.42,
                                      child: SirkuitIconTile(
                                        icon: badge['icon'] as SirkuitIconName,
                                        hue: badge['hue'] as SirkuitIconHue,
                                        size: SirkuitIconTileSize.s48,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      badge['name'] as String,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: SirkuitTypography.bodySm(
                                        isUnlocked
                                            ? tokens.textPrimary
                                            : tokens.textTertiary,
                                      ).copyWith(
                                        fontSize: 11,
                                        fontWeight: isUnlocked
                                            ? FontWeight.w600
                                            : FontWeight.w400,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }
}
