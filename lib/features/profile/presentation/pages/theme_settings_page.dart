import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class ThemeSettingsPage extends StatefulWidget {
  const ThemeSettingsPage({super.key});

  @override
  State<ThemeSettingsPage> createState() => _ThemeSettingsPageState();
}

class _ThemeSettingsPageState extends State<ThemeSettingsPage> {
  String _selectedTheme = 'Terang';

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
          'Pengaturan Tema',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        children: [
          SirkuitAdaptiveBody(
            maxWidth: 640,
            padding: EdgeInsets.zero,
            child: Container(
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                border: Border.all(color: tokens.borderDefault),
              ),
              child: Column(
                children: [
                  _buildThemeOption(
                    tokens,
                    title: 'Tema Terang',
                    subtitle: 'Tampilan cerah standar aplikasi',
                    icon: Icons.light_mode_rounded,
                    value: 'Terang',
                  ),
                  Divider(height: 1, color: tokens.borderDefault),
                  _buildThemeOption(
                    tokens,
                    title: 'Tema Gelap',
                    subtitle: 'Tampilan gelap nyaman untuk malam hari',
                    icon: Icons.dark_mode_rounded,
                    value: 'Gelap',
                  ),
                  Divider(height: 1, color: tokens.borderDefault),
                  _buildThemeOption(
                    tokens,
                    title: 'Sesuai Sistem',
                    subtitle: 'Secara otomatis menyesuaikan tema perangkat',
                    icon: Icons.brightness_auto_rounded,
                    value: 'Sistem',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeOption(
    SirkuitColors tokens, {
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
  }) {
    final bool isSelected = _selectedTheme == value;

    return InkWell(
      onTap: () {
        setState(() => _selectedTheme = value);
        final mode = switch (value) {
          'Gelap' => ThemeMode.dark,
          'Sistem' => ThemeMode.system,
          _ => ThemeMode.light,
        };
        ThemeManager.setTheme(mode);
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Tema diubah ke: $title')),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isSelected ? tokens.bgBrandSubtle : tokens.bgCanvas,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              ),
              child: Icon(
                icon,
                color: isSelected ? tokens.textBrand : tokens.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: SirkuitSpacing.s12),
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
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: isSelected ? tokens.actionPrimary : tokens.borderStrong,
            ),
          ],
        ),
      ),
    );
  }
}
