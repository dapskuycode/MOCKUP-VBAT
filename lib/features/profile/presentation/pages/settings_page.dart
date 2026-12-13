import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _selectedTheme = 'Terang';
  bool _notifPengingat = true;
  bool _notifTransaksi = true;
  bool _notifForum = true;
  bool _notifPromo = false;

  @override
  void initState() {
    super.initState();
    _syncThemeFromManager();
    ThemeManager.themeModeNotifier.addListener(_syncThemeFromManager);
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_syncThemeFromManager);
    super.dispose();
  }

  void _syncThemeFromManager() {
    if (!mounted) return;
    setState(() {
      switch (ThemeManager.themeMode) {
        case ThemeMode.dark:
          _selectedTheme = 'Gelap';
          break;
        case ThemeMode.system:
          _selectedTheme = 'Sistem';
          break;
        case ThemeMode.light:
          _selectedTheme = 'Terang';
          break;
      }
    });
  }

  void _onThemeSelected(String title) {
    setState(() => _selectedTheme = title);
    final ThemeMode mode = switch (title) {
      'Gelap' => ThemeMode.dark,
      'Sistem' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    ThemeManager.setTheme(mode);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tema tampilan diubah ke: $title'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Pengaturan',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        children: [
          SirkuitAdaptiveBody(
            maxWidth: 720,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'TEMA TAMPILAN',
                  style: SirkuitTypography.labelSm(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                Row(
                  children: [
                    _buildThemeOption(
                      tokens,
                      'Terang',
                      Icons.light_mode_rounded,
                    ),
                    const SizedBox(width: SirkuitSpacing.s12),
                    _buildThemeOption(
                      tokens,
                      'Gelap',
                      Icons.dark_mode_rounded,
                    ),
                    const SizedBox(width: SirkuitSpacing.s12),
                    _buildThemeOption(
                      tokens,
                      'Sistem',
                      Icons.brightness_auto_rounded,
                    ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Text(
                  'NOTIFIKASI',
                  style: SirkuitTypography.labelSm(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                _buildCard(
                  tokens,
                  children: [
                    _buildSwitchRow(
                      tokens,
                      title: 'Pengingat belajar harian',
                      subtitle: 'Jaga streak kamu',
                      value: _notifPengingat,
                      onChanged: (v) => setState(() => _notifPengingat = v),
                    ),
                    _divider(tokens),
                    _buildSwitchRow(
                      tokens,
                      title: 'Transaksi',
                      subtitle: 'Status pembayaran & akses',
                      value: _notifTransaksi,
                      onChanged: (v) => setState(() => _notifTransaksi = v),
                    ),
                    _divider(tokens),
                    _buildSwitchRow(
                      tokens,
                      title: 'Informasi baru',
                      subtitle: 'Lowongan, magang, kelas offline',
                      value: _notifForum,
                      onChanged: (v) => setState(() => _notifForum = v),
                    ),
                    _divider(tokens),
                    _buildSwitchRow(
                      tokens,
                      title: 'Promo mitra',
                      subtitle: 'Best Deal & event diskon',
                      value: _notifPromo,
                      onChanged: (v) => setState(() => _notifPromo = v),
                    ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Text(
                  'BAHASA & VIDEO',
                  style: SirkuitTypography.labelSm(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                _buildCard(
                  tokens,
                  children: [
                    _buildLinkRow(
                      tokens,
                      icon: SirkuitIconName.globe,
                      title: 'Bahasa',
                      trailingText: 'Indonesia',
                      onTap: () => context.push('/language'),
                    ),
                    _divider(tokens),
                    _buildLinkRow(
                      tokens,
                      icon: SirkuitIconName.course,
                      title: 'Putar video preview otomatis',
                      trailingText: 'Wi-Fi saja',
                      onTap: () {},
                    ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Text(
                  'INFORMASI',
                  style: SirkuitTypography.labelSm(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s8),
                _buildCard(
                  tokens,
                  children: [
                    _buildLinkRow(
                      tokens,
                      icon: SirkuitIconName.headset,
                      title: 'Hubungi bantuan',
                      onTap: () => context.push('/help-center'),
                    ),
                    _divider(tokens),
                    _buildLinkRow(
                      tokens,
                      icon: SirkuitIconName.info,
                      title: 'Tentang VBAT Ponsel',
                      onTap: () => context.push('/about'),
                    ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s32),
                Center(
                  child: Text(
                    'VBAT Ponsel v1.0.0',
                    style: SirkuitTypography.bodySm(tokens.textTertiary),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOption(
    SirkuitColors tokens,
    String title,
    IconData icon,
  ) {
    final bool selected = _selectedTheme == title;
    return Expanded(
      child: InkWell(
        onTap: () => _onThemeSelected(title),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: SirkuitSpacing.s16),
          decoration: BoxDecoration(
            color: selected ? tokens.bgBrandSubtle : tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
            border: Border.all(
              color: selected ? tokens.actionPrimary : tokens.borderDefault,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            children: [
              Icon(
                icon,
                size: 24,
                color: selected ? tokens.textBrand : tokens.textSecondary,
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Text(
                title,
                style: SirkuitTypography.labelMd(
                  selected ? tokens.textBrand : tokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCard(SirkuitColors tokens, {required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(children: children),
    );
  }

  Widget _divider(SirkuitColors tokens) =>
      Divider(height: 1, color: tokens.borderDefault);

  Widget _buildSwitchRow(
    SirkuitColors tokens, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SirkuitSpacing.s16,
        vertical: SirkuitSpacing.s12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
          Switch.adaptive(
            value: value,
            activeThumbColor: tokens.actionPrimary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildLinkRow(
    SirkuitColors tokens, {
    required SirkuitIconName icon,
    required String title,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SirkuitSpacing.s16,
          vertical: SirkuitSpacing.s12,
        ),
        child: Row(
          children: [
            SirkuitIconTile(
              icon: icon,
              hue: SirkuitIconHue.blue,
              size: SirkuitIconTileSize.s40,
            ),
            const SizedBox(width: SirkuitSpacing.s12),
            Expanded(
              child: Text(
                title,
                style: SirkuitTypography.labelLg(tokens.textPrimary),
              ),
            ),
            if (trailingText != null) ...[
              Text(
                trailingText,
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
              const SizedBox(width: SirkuitSpacing.s4),
            ],
            Icon(Icons.chevron_right, color: tokens.textTertiary),
          ],
        ),
      ),
    );
  }
}
