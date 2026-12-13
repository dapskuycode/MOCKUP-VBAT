import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class LanguagePage extends StatefulWidget {
  const LanguagePage({super.key});

  @override
  State<LanguagePage> createState() => _LanguagePageState();
}

class _LanguagePageState extends State<LanguagePage> {
  String _selectedLang = 'ID';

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
          'Pengaturan Bahasa',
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
                  _buildLangOption(
                    tokens,
                    title: 'Bahasa Indonesia',
                    subtitle: 'Bahasa utama antarmuka aplikasi',
                    value: 'ID',
                  ),
                  Divider(height: 1, color: tokens.borderDefault),
                  _buildLangOption(
                    tokens,
                    title: 'English',
                    subtitle: 'Application interface language',
                    value: 'EN',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLangOption(
    SirkuitColors tokens, {
    required String title,
    required String subtitle,
    required String value,
  }) {
    final bool isSelected = _selectedLang == value;

    return InkWell(
      onTap: () {
        setState(() => _selectedLang = value);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Bahasa diubah ke: $title')),
        );
      },
      child: Padding(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        child: Row(
          children: [
            SirkuitIconTile(
              icon: SirkuitIconName.globe,
              hue: isSelected ? SirkuitIconHue.blue : SirkuitIconHue.sky,
              size: SirkuitIconTileSize.s40,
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
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_off_rounded,
              color: isSelected ? tokens.actionPrimary : tokens.borderStrong,
            ),
          ],
        ),
      ),
    );
  }
}
