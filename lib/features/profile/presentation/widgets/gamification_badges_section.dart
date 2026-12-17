import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/badges_page.dart';

/// Katalog resmi badge & pencapaian VBAT Ponsel sesuai Figma `94:5664` (`A9`).
class VbatBadgeCatalog {
  static const List<Map<String, dynamic>> featured = [
    {
      'code': 'first_login',
      'name': 'Pemula',
      'description': 'Mulai langkah awal perjalanan belajar teknisi',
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

  static const List<Map<String, dynamic>> all = [
    ...featured,
    {
      'code': 'streak_30',
      'name': 'Streak 30',
      'description': 'Belajar 30 hari berturut-turut',
      'icon': SirkuitIconName.flame,
      'hue': SirkuitIconHue.orange,
      'xp': 500,
    },
    {
      'code': 'iphone_grad',
      'name': 'Lulus iPhone',
      'description': 'Lulus 3 ujian Kelas iPhone',
      'icon': SirkuitIconName.flame,
      'hue': SirkuitIconHue.orange,
      'xp': 350,
    },
    {
      'code': 'bundling_complete',
      'name': 'Bundling',
      'description': 'Selesaikan semua kelas di paket Bundling',
      'icon': SirkuitIconName.certificate,
      'hue': SirkuitIconHue.green,
      'xp': 600,
    },
    {
      'code': 'mentor',
      'name': 'Mentor',
      'description': 'Aktif membantu sesama teknisi di forum VBAT',
      'icon': SirkuitIconName.tools,
      'hue': SirkuitIconHue.orange,
      'xp': 400,
    },
  ];
}

void showVbatBadgeDialog(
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
        side: ThemeManager.isDark(ctx)
            ? BorderSide(color: tokens.borderDefault)
            : BorderSide.none,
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

class GamificationBadgesSection extends StatelessWidget {
  final bool? isDark;

  const GamificationBadgesSection({super.key, this.isDark});

  void _openAllBadges(BuildContext context) {
    if (GoRouter.maybeOf(context) != null) {
      context.push('/badges');
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const BadgesPage()),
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
            return Container(
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                border: effectiveDark
                    ? Border.all(color: tokens.borderDefault)
                    : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Badge & pencapaian',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.titleSm(tokens.textPrimary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => _openAllBadges(context),
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 2,
                            vertical: 2,
                          ),
                          child: Text(
                            'Lihat semua',
                            style: SirkuitTypography.labelMd(tokens.textBrand),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (int i = 0; i < VbatBadgeCatalog.featured.length; i++) ...[
                        if (i > 0) const SizedBox(width: SirkuitSpacing.s12),
                        Expanded(
                          child: _buildFeaturedBadgeItem(
                            context,
                            tokens,
                            VbatBadgeCatalog.featured[i],
                            unlocked.contains(VbatBadgeCatalog.featured[i]['code']),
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
  }

  Widget _buildFeaturedBadgeItem(
    BuildContext context,
    SirkuitColors tokens,
    Map<String, dynamic> badge,
    bool isUnlocked,
  ) {
    return GestureDetector(
      onTap: () => showVbatBadgeDialog(context, badge, isUnlocked),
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
