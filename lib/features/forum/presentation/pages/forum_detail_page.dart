import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class ForumDetailPage extends StatefulWidget {
  final Map<String, dynamic>? data;

  const ForumDetailPage({super.key, this.data});

  @override
  State<ForumDetailPage> createState() => _ForumDetailPageState();
}

class _ForumDetailPageState extends State<ForumDetailPage> {
  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final infoData =
        widget.data ??
        {
          'category': 'Ruang Konsultasi',
          'title': 'Jadwal Konsultasi Tanya Jawab Kasus Bersama Instruktur',
          'content':
              'Halo Sobat Teknisi,\n\nMengingatkan kembali bahwa sesi konsultasi teknikal minggu ini akan diadakan secara live (via Zoom/Grup) pada hari Jumat pukul 19.30 WIB.\n\nSilakan siapkan pertanyaan mengenai studi kasus perbaikan (troubleshooting) HP, analisa skema jalur, maupun kendala software dan hardware.',
          'date': '1 Jam yang lalu',
        };

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Detail Informasi',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        child: SirkuitAdaptiveBody(
          maxWidth: 740,
          padding: EdgeInsets.zero,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
              border: Border.all(color: tokens.borderDefault),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (infoData['imageAsset'] != null)
                  Image.asset(
                    infoData['imageAsset'].toString(),
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  )
                else if (infoData['imageUrl'] != null)
                  Image.network(
                    infoData['imageUrl'].toString(),
                    width: double.infinity,
                    height: 220,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                Padding(
                  padding: const EdgeInsets.all(SirkuitSpacing.s20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SirkuitSpacing.s12,
                          vertical: SirkuitSpacing.s4,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.bgBrandSubtle,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.rFull,
                          ),
                        ),
                        child: Text(
                          (infoData['category'] ?? 'Informasi').toString(),
                          style: SirkuitTypography.labelSm(tokens.textBrand),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      Text(
                        (infoData['title'] ?? '').toString(),
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s8),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 14,
                            color: tokens.textTertiary,
                          ),
                          const SizedBox(width: SirkuitSpacing.s8),
                          Text(
                            (infoData['date'] ?? '').toString(),
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      Divider(height: 32, color: tokens.borderDefault),
                      Text(
                        (infoData['content'] ?? '').toString(),
                        style: SirkuitTypography.bodyLg(tokens.textPrimary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
