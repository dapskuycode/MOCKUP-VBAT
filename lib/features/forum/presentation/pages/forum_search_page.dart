import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class ForumSearchPage extends StatelessWidget {
  const ForumSearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          'Cari Informasi',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
        bottom: isDark
            ? PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: tokens.borderDefault),
              )
            : null,
      ),
      body: SirkuitAdaptiveBody(
        maxWidth: 640,
        child: const SirkuitStateView(
          icon: SirkuitIconName.search,
          hue: SirkuitIconHue.blue,
          title: 'Cari di Pusat Informasi',
          description:
              'Gunakan kata kunci lowongan, program magang, atau jadwal pelatihan offline.',
        ),
      ),
    );
  }
}
