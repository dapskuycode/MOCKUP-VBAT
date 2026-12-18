import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class AboutPage extends StatelessWidget {
  final ApiClient? apiClient;

  const AboutPage({super.key, this.apiClient});

  @override
  Widget build(BuildContext context) {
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
          systemOverlayStyle:
              isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          shape: isDark
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
          titleSpacing: 4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Tentang',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(SirkuitSpacing.s16),
          child: SirkuitAdaptiveBody(
            maxWidth: 640,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/vbat_logo_shadow.png',
                  width: 220,
                  height: 80,
                  fit: BoxFit.contain,
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                Text(
                  'Versi ${AppConfig.appVersion}',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.bodySm(tokens.textTertiary),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                Text(
                  'Platform belajar dan belanja untuk teknisi HP. Dikembangkan untuk VBAT dan dinaungi oleh PT Quantum Telematika Nusantara (Quantum Tele).',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.bodyMd(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                Container(
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                    border: isDark
                        ? Border.all(color: tokens.borderDefault)
                        : null,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _AboutMenuItem(
                        tokens: tokens,
                        icon: SirkuitIconName.users,
                        hue: SirkuitIconHue.blue,
                        title: 'Profil perusahaan',
                        onTap: () => _showCompanyProfileDialog(context, tokens),
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: tokens.borderDefault,
                      ),
                      _AboutMenuItem(
                        tokens: tokens,
                        icon: SirkuitIconName.receipt,
                        hue: SirkuitIconHue.blue,
                        title: 'Syarat & ketentuan layanan',
                        onTap: () => _showTermsDialog(context, tokens),
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: tokens.borderDefault,
                      ),
                      _AboutMenuItem(
                        tokens: tokens,
                        icon: SirkuitIconName.partner,
                        hue: SirkuitIconHue.sky,
                        title: 'Kebijakan privasi',
                        onTap: () => _showPrivacyDialog(context, tokens),
                      ),
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: tokens.borderDefault,
                      ),
                      _AboutMenuItem(
                        tokens: tokens,
                        icon: SirkuitIconName.seal,
                        hue: SirkuitIconHue.sky,
                        title: 'Lisensi perangkat lunak',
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCompanyProfileDialog(BuildContext context, SirkuitColors tokens) {
    _showPolicySheet(
      context,
      tokens,
      'PT Quantum Telematika Nusantara',
      'Pelopor platform edukasi teknisi ponsel dan telekomunikasi terintegrasi di Indonesia. VBat Ponsel menghadirkan kurikulum berbasis video, dokumen panduan teknis, dan sertifikasi keahlian terstandarisasi industri.',
      endpoint: '/legal/about',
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
      endpoint: '/legal/terms',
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
      endpoint: '/legal/privacy',
    );
  }

  Future<String> _fetchLegalBody(String endpoint, String fallback) async {
    try {
      final client = apiClient ?? ApiClient(dio: Dio());
      final res = await client.get(endpoint);
      final raw = res.data;
      if (raw is Map) {
        final data = raw['data'];
        if (data is Map) {
          final content =
              data['content']?.toString() ?? data['body']?.toString();
          if (content != null && content.trim().isNotEmpty) {
            return content.trim();
          }
        }
      }
    } catch (_) {}
    return fallback;
  }

  void _showPolicySheet(
    BuildContext context,
    SirkuitColors tokens,
    String title,
    String fallbackBody, {
    required String endpoint,
  }) {
    final bool isDark = ThemeManager.isDark(context);
    final futureBody = _fetchLegalBody(endpoint, fallbackBody);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      barrierColor: const Color(0x8C0F141C),
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
        side: isDark
            ? BorderSide(color: tokens.borderDefault)
            : BorderSide.none,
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
              Flexible(
                child: SingleChildScrollView(
                  child: FutureBuilder<String>(
                    future: futureBody,
                    initialData: fallbackBody,
                    builder: (_, snapshot) => Text(
                      snapshot.data ?? fallbackBody,
                      style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AboutMenuItem extends StatelessWidget {
  final SirkuitColors tokens;
  final SirkuitIconName icon;
  final SirkuitIconHue hue;
  final String title;
  final VoidCallback onTap;

  const _AboutMenuItem({
    required this.tokens,
    required this.icon,
    required this.hue,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SirkuitSpacing.s16,
              vertical: SirkuitSpacing.s8,
            ),
            child: Row(
              children: [
                SirkuitIconTile(
                  icon: icon,
                  hue: hue,
                  size: SirkuitIconTileSize.s40,
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: Text(
                    title,
                    style: SirkuitTypography.bodyMd(tokens.textPrimary),
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: tokens.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
