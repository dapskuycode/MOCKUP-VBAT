import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

/// Opsi pengaturan yang dipilih dari `VideoSettingsSheet` (`P8` `89:5559`).
enum VideoSettingOption {
  playbackSpeed,
  videoQuality,
  subtitle,
  offlineDownload,
}

/// Sheet pengaturan pemutar video (`P8 Sheet pengaturan video · overlay`, Figma `89:5559`).
class VideoSettingsSheet extends StatelessWidget {
  final String speedLabel;
  final String qualityLabel;
  final String subtitleLabel;
  final String offlineLabel;

  const VideoSettingsSheet({
    super.key,
    this.speedLabel = '1× (terkunci di mode wajib tonton)',
    this.qualityLabel = 'Otomatis (720p) · hemat data',
    this.subtitleLabel = 'Bahasa Indonesia',
    this.offlineLabel = 'Butuh lisensi aktif',
  });

  /// Scrim resmi overlay P8 (`#0F141C` 55%, Figma `89:5560`).
  static const Color scrimColor = Color(0x8C0F141C);

  static Future<VideoSettingOption?> show(
    BuildContext context, {
    String speedLabel = '1× (terkunci di mode wajib tonton)',
    String qualityLabel = 'Otomatis (720p) · hemat data',
    String subtitleLabel = 'Bahasa Indonesia',
    String offlineLabel = 'Butuh lisensi aktif',
  }) {
    return showModalBottomSheet<VideoSettingOption>(
      context: context,
      isScrollControlled: true,
      barrierColor: scrimColor,
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (_) => VideoSettingsSheet(
        speedLabel: speedLabel,
        qualityLabel: qualityLabel,
        subtitleLabel: subtitleLabel,
        offlineLabel: offlineLabel,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final media = MediaQuery.of(context);
    final double bottomPad = (media.padding.bottom + 16).clamp(34.0, 64.0);
    final items = [
      (
        VideoSettingOption.playbackSpeed,
        SirkuitIconName.clock,
        SirkuitIconHue.sky,
        'Kecepatan putar',
        speedLabel,
      ),
      (
        VideoSettingOption.videoQuality,
        SirkuitIconName.phone,
        SirkuitIconHue.blue,
        'Kualitas video',
        qualityLabel,
      ),
      (
        VideoSettingOption.subtitle,
        SirkuitIconName.chat,
        SirkuitIconHue.blue,
        'Teks / subtitle',
        subtitleLabel,
      ),
      (
        VideoSettingOption.offlineDownload,
        SirkuitIconName.download,
        SirkuitIconHue.blue,
        'Unduh untuk offline',
        offlineLabel,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: isDark
            ? Border(top: BorderSide(color: tokens.borderDefault))
            : null,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
      ),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          SirkuitSpacing.s20,
          10,
          SirkuitSpacing.s20,
          bottomPad,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: tokens.borderDefault,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: SirkuitSpacing.s16),
            Text(
              'Pengaturan video',
              style: SirkuitTypography.titleMd(
                tokens.textPrimary,
              ).copyWith(fontWeight: FontWeight.w700),
            ),
            for (final item in items) ...[
              const SizedBox(height: SirkuitSpacing.s16),
              _VideoSettingRow(
                icon: item.$2,
                hue: item.$3,
                title: item.$4,
                subtitle: item.$5,
                onTap: () => Navigator.pop(context, item.$1),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VideoSettingRow extends StatelessWidget {
  final SirkuitIconName icon;
  final SirkuitIconHue hue;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _VideoSettingRow({
    required this.icon,
    required this.hue,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              SirkuitIconTile(
                icon: icon,
                hue: hue,
                size: SirkuitIconTileSize.s40,
              ),
              const SizedBox(width: SirkuitSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: SirkuitTypography.labelLg(tokens.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: tokens.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
