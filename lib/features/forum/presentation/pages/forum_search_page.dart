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
          'Cari Informasi',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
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
