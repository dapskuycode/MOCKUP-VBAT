import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class HelpCenterPage extends StatefulWidget {
  const HelpCenterPage({super.key});

  @override
  State<HelpCenterPage> createState() => _HelpCenterPageState();
}

class _HelpCenterPageState extends State<HelpCenterPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);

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
          'Pusat Bantuan',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: tokens.bgBrand,
              padding: const EdgeInsets.all(SirkuitSpacing.s24),
              child: SirkuitAdaptiveBody(
                maxWidth: 720,
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ada yang bisa kami bantu?',
                      style: SirkuitTypography.titleLg(tokens.textOnBrand),
                    ),
                    const SizedBox(height: SirkuitSpacing.s16),
                    TextField(
                      controller: _searchController,
                      style: SirkuitTypography.bodyMd(tokens.textPrimary),
                      decoration: InputDecoration(
                        hintText: 'Cari topik bantuan...',
                        hintStyle: SirkuitTypography.bodyMd(
                          tokens.textTertiary,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: tokens.textTertiary,
                        ),
                        filled: true,
                        fillColor: tokens.bgSurface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r12,
                          ),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SirkuitAdaptiveBody(
              maxWidth: 720,
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildContactCard(
                          context,
                          tokens,
                          icon: SirkuitIconName.chat,
                          hue: SirkuitIconHue.green,
                          title: 'Chat Pak Tomi',
                          subtitle: 'Konsultasi teknisi (Premium)',
                        ),
                      ),
                      const SizedBox(width: SirkuitSpacing.s12),
                      Expanded(
                        child: _buildContactCard(
                          context,
                          tokens,
                          icon: SirkuitIconName.headset,
                          hue: SirkuitIconHue.blue,
                          title: 'Email Bantuan',
                          subtitle: 'Kirim pertanyaan umum',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s24),
                  Text(
                    'Tanya Jawab Populer (FAQ)',
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Container(
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: Border.all(color: tokens.borderDefault),
                    ),
                    child: Column(
                      children: [
                        _buildFAQItem(
                          tokens,
                          'Bagaimana cara klaim garansi baterai/LCD?',
                          'Pastikan segel distributor tidak rusak. Sertakan video unboxing dan tes nyala produk lalu hubungi tim retur mitra via marketplace terkait.',
                        ),
                        Divider(height: 1, color: tokens.borderDefault),
                        _buildFAQItem(
                          tokens,
                          'Apakah saya bisa mengakses video materi selama masa akses?',
                          'Ya, materi kelas dapat diakses selama masa langganan aktif atau masa Free Premium alumni, sedangkan KTA dan sertifikat tetap aktif selamanya.',
                        ),
                        Divider(height: 1, color: tokens.borderDefault),
                        _buildFAQItem(
                          tokens,
                          'Metode pembayaran apa saja yang tersedia?',
                          'Mendukung Transfer Bank, Virtual Account, E-Wallet, dan QRIS melalui Midtrans.',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard(
    BuildContext context,
    SirkuitColors tokens, {
    required SirkuitIconName icon,
    required SirkuitIconHue hue,
    required String title,
    required String subtitle,
  }) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Menghubungi: $title')),
        );
      },
      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
      child: Container(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          border: Border.all(color: tokens.borderDefault),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SirkuitIconTile(
              icon: icon,
              hue: hue,
              size: SirkuitIconTileSize.s40,
            ),
            const SizedBox(height: SirkuitSpacing.s12),
            Text(title, style: SirkuitTypography.titleSm(tokens.textPrimary)),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: SirkuitTypography.bodySm(tokens.textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFAQItem(
    SirkuitColors tokens,
    String question,
    String answer,
  ) {
    return ExpansionTile(
      shape: const Border(),
      collapsedShape: const Border(),
      title: Text(
        question,
        style: SirkuitTypography.labelLg(tokens.textPrimary),
      ),
      iconColor: tokens.textBrand,
      collapsedIconColor: tokens.textSecondary,
      childrenPadding: const EdgeInsets.fromLTRB(
        SirkuitSpacing.s16,
        0,
        SirkuitSpacing.s16,
        SirkuitSpacing.s16,
      ),
      children: [
        Text(answer, style: SirkuitTypography.bodyMd(tokens.textSecondary)),
      ],
    );
  }
}
