import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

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
          'Tentang VBAT Ponsel',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        child: SirkuitAdaptiveBody(
          maxWidth: 640,
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              const SizedBox(height: SirkuitSpacing.s16),
              const SirkuitIconTile(
                icon: SirkuitIconName.phone,
                hue: SirkuitIconHue.blue,
                size: SirkuitIconTileSize.s48,
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text(
                AppConfig.appName,
                style: SirkuitTypography.titleLg(tokens.textPrimary),
              ),
              const SizedBox(height: SirkuitSpacing.s4),
              Text(
                'Versi ${AppConfig.appVersion} (Build ${AppConfig.buildNumber})',
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s12,
                  vertical: SirkuitSpacing.s4,
                ),
                decoration: BoxDecoration(
                  color: tokens.bgBrandSubtle,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                ),
                child: Text(
                  'Environment: ${AppConfig.buildEnvironment.toUpperCase()}',
                  style: SirkuitTypography.labelSm(tokens.textBrand),
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  border: Border.all(color: tokens.borderDefault),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const SirkuitIcon(SirkuitIconName.info, size: 20),
                        const SizedBox(width: SirkuitSpacing.s8),
                        Text(
                          'Profil Perusahaan',
                          style: SirkuitTypography.titleSm(tokens.textPrimary),
                        ),
                      ],
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    Text(
                      'PT Quantum Telematika Nusantara',
                      style: SirkuitTypography.labelLg(tokens.textPrimary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s4),
                    Text(
                      'Pelopor platform edukasi teknisi ponsel dan telekomunikasi terintegrasi di Indonesia. VBat Ponsel menghadirkan kurikulum berbasis video, dokumen panduan teknis, dan sertifikasi keahlian terstandarisasi industri.',
                      style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Container(
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  border: Border.all(color: tokens.borderDefault),
                ),
                child: Column(
                  children: [
                    _buildLinkItem(
                      tokens,
                      title: 'Syarat dan Ketentuan',
                      icon: Icons.description_outlined,
                      onTap: () => _showTermsDialog(context, tokens),
                    ),
                    Divider(height: 1, color: tokens.borderDefault),
                    _buildLinkItem(
                      tokens,
                      title: 'Kebijakan Privasi',
                      icon: Icons.privacy_tip_outlined,
                      onTap: () => _showPrivacyDialog(context, tokens),
                    ),
                    Divider(height: 1, color: tokens.borderDefault),
                    _buildLinkItem(
                      tokens,
                      title: 'Lisensi Perangkat Lunak',
                      icon: Icons.gavel_rounded,
                      onTap: () => showLicensePage(
                        context: context,
                        applicationName: AppConfig.appName,
                        applicationVersion: 'v${AppConfig.appVersion}',
                        applicationLegalese:
                            '© 2026 PT Quantum Telematika Nusantara',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s24),
              Text(
                '© 2026 PT Quantum Telematika Nusantara.\nHak Cipta Dilindungi Undang-Undang.',
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodySm(tokens.textTertiary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLinkItem(
    SirkuitColors tokens, {
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        child: Row(
          children: [
            Icon(icon, color: tokens.textSecondary, size: 20),
            const SizedBox(width: SirkuitSpacing.s12),
            Expanded(
              child: Text(
                title,
                style: SirkuitTypography.labelLg(tokens.textPrimary),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: tokens.textTertiary),
          ],
        ),
      ),
    );
  }

  void _showTermsDialog(BuildContext context, SirkuitColors tokens) {
    _showPolicySheet(
      context,
      tokens,
      'Syarat & Ketentuan Layanan',
      '1. Hak Akses & Akun\n'
          'Akun VBat Ponsel bersifat personal dan tidak dapat dipindahtangankan.\n\n'
          '2. Hak Cipta & Materi Pelatihan\n'
          'Seluruh konten video, dokumen skematik, e-book, dan bahan ajar dilindungi hak cipta PT Quantum Telematika Nusantara.\n\n'
          '3. Skema Langganan & Akses Kursus\n'
          'Akses materi premium berlaku sesuai masa aktif paket yang diselesaikan pembayarannya.',
    );
  }

  void _showPrivacyDialog(BuildContext context, SirkuitColors tokens) {
    _showPolicySheet(
      context,
      tokens,
      'Kebijakan Privasi',
      'PT Quantum Telematika Nusantara berkomitmen melindungi privasi data pribadi Anda:\n\n'
          '1. Pengumpulan Data\n'
          'Kami mengumpulkan nama, email, telepon, dan riwayat pelatihan untuk sertifikasi keahlian.\n\n'
          '2. Keamanan Data & Penyimpanan\n'
          'Token autentikasi disimpan menggunakan penyimpanan terenkripsi pada perangkat Anda.\n\n'
          '3. Perlindungan Rekaman Layar\n'
          'Aplikasi dilengkapi proteksi keamanan layar saat memutar konten berhak cipta.',
    );
  }

  void _showPolicySheet(
    BuildContext context,
    SirkuitColors tokens,
    String title,
    String body,
  ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(SirkuitSpacing.s24),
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
              Text(title, style: SirkuitTypography.titleMd(tokens.textPrimary)),
              const SizedBox(height: SirkuitSpacing.s12),
              Text(body, style: SirkuitTypography.bodyMd(tokens.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}
