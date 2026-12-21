import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/profile/presentation/widgets/gamification_badges_section.dart';

/// Halaman A9 Badge & pencapaian (Figma `94:5664`).
class BadgesPage extends StatelessWidget {
  const BadgesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, _, _) {
        final tokens = ThemeManager.tokens(context);
        final isDark = ThemeManager.isDark(context);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: tokens.bgCanvas,
            appBar: AppBar(
              backgroundColor: tokens.bgSurface,
              foregroundColor: tokens.textPrimary,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 56,
              titleSpacing: 4,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
                tooltip: 'Kembali',
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: Text(
                'Badge & pencapaian',
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              bottom: isDark
                  ? PreferredSize(
                      preferredSize: const Size.fromHeight(1),
                      child: Container(height: 1, color: tokens.borderDefault),
                    )
                  : null,
            ),
            body: SafeArea(
              top: false,
              child: SirkuitAdaptiveBody(
                maxWidth: 720,
                padding: EdgeInsets.zero,
                child: ListenableBuilder(
                  listenable: Listenable.merge([
                    SessionManager.unlockedBadgeCodes,
                    SessionManager.badgeCatalog,
                  ]),
                  builder: (context, _) {
                    final unlocked = SessionManager.unlockedBadgeCodes.value;
                    final earned = VbatBadgeCatalog.all
                        .where((b) => unlocked.contains(b['code']))
                        .toList(growable: false);
                    final locked = VbatBadgeCatalog.all
                        .where((b) => !unlocked.contains(b['code']))
                        .toList(growable: false);

                    return ValueListenableBuilder<int>(
                      valueListenable: SessionManager.streakDaysNotifier,
                      builder: (context, streakDays, _) {
                        return ListView(
                          padding: const EdgeInsets.all(SirkuitSpacing.s16),
                          children: [
                            _buildStreakCard(tokens, streakDays, isDark),
                            const SizedBox(height: SirkuitSpacing.s16),
                            Text(
                              'Sudah didapat · ${earned.length}',
                              style: SirkuitTypography.labelLg(
                                tokens.textPrimary,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: SirkuitSpacing.s16),
                            if (earned.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(
                                  SirkuitSpacing.s16,
                                ),
                                decoration: BoxDecoration(
                                  color: tokens.bgSurface,
                                  borderRadius: BorderRadius.circular(
                                    SirkuitSpacing.r16,
                                  ),
                                  border: isDark
                                      ? Border.all(color: tokens.borderDefault)
                                      : null,
                                ),
                                child: Text(
                                  'Belum ada badge didapat. Mulai tonton materi pertamamu hari ini.',
                                  style: SirkuitTypography.bodySm(
                                    tokens.textSecondary,
                                  ),
                                ),
                              )
                            else
                              _buildBadgeGrid(
                                context,
                                tokens,
                                earned,
                                unlocked: true,
                              ),
                            const SizedBox(height: SirkuitSpacing.s16),
                            Text(
                              'Belum didapat · ${locked.length}',
                              style: SirkuitTypography.labelLg(
                                tokens.textPrimary,
                              ).copyWith(fontWeight: FontWeight.w700),
                            ),
                            if (locked.isNotEmpty) ...[
                              const SizedBox(height: SirkuitSpacing.s16),
                              Opacity(
                                opacity: 0.5,
                                child: _buildBadgeGrid(
                                  context,
                                  tokens,
                                  locked,
                                  unlocked: false,
                                ),
                              ),
                              const SizedBox(height: SirkuitSpacing.s16),
                              _buildUnlockGuideCard(tokens, locked),
                            ],
                          ],
                        );
                      },
                    );
                  },
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildStreakCard(
    SirkuitColors tokens,
    int streakDays,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
      ),
      child: Row(
        children: [
          const Text(
            '🔥',
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: SirkuitSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Streak $streakDays hari',
                  style: SirkuitTypography.titleSm(
                    tokens.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Selesaikan 1 materi, kuis, atau tugas hari ini agar streak tidak putus. Bila belum, pengingat dikirim pukul 19.00 WIB.',
                  style: SirkuitTypography.bodyMd(
                    tokens.textSecondary,
                  ).copyWith(fontSize: 13, height: 18 / 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadgeGrid(
    BuildContext context,
    SirkuitColors tokens,
    List<Map<String, dynamic>> badges, {
    required bool unlocked,
  }) {
    final rows = <List<Map<String, dynamic>>>[];
    for (int i = 0; i < badges.length; i += 4) {
      rows.add(badges.sublist(i, (i + 4).clamp(0, badges.length)));
    }
    return Column(
      children: [
        for (int r = 0; r < rows.length; r++) ...[
          if (r > 0) const SizedBox(height: SirkuitSpacing.s12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int c = 0; c < 4; c++) ...[
                if (c > 0) const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: c < rows[r].length
                      ? GestureDetector(
                          onTap: () => showVbatBadgeDialog(
                            context,
                            rows[r][c],
                            unlocked,
                          ),
                          behavior: HitTestBehavior.opaque,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SirkuitIconTile(
                                icon: rows[r][c]['icon'] as SirkuitIconName,
                                hue: rows[r][c]['hue'] as SirkuitIconHue,
                                size: SirkuitIconTileSize.s48,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                rows[r][c]['name'] as String,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: SirkuitTypography.labelSm(
                                  unlocked
                                      ? tokens.textSecondary
                                      : tokens.textDisabled,
                                ),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildUnlockGuideCard(
    SirkuitColors tokens,
    List<Map<String, dynamic>> locked,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        children: [
          for (int i = 0; i < locked.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  locked[i]['name'] as String,
                  style: SirkuitTypography.bodyMd(tokens.textPrimary).copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: Text(
                    locked[i]['description'] as String,
                    textAlign: TextAlign.right,
                    style: SirkuitTypography.bodySm(tokens.textSecondary),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
