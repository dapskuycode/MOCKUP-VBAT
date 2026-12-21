import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';

/// The only page an app older than the server's `min_app_version` can show.
class UpdateRequiredPage extends StatelessWidget {
  const UpdateRequiredPage({super.key});

  Future<void> _openStore(BuildContext context) async {
    // The website links to the App Store; the app has no id there yet.
    final url = defaultTargetPlatform == TargetPlatform.iOS
        ? AppConfigStore.publicWebUrl
        : AppConfig.androidStoreUrl;
    if (!await SafeLink.open(null, url) && context.mounted) {
      SirkuitStatePresets.showErrorSnackBar(
        context,
        'Toko aplikasi gagal dibuka. Perbarui VBat Ponsel langsung dari toko aplikasi.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ThemeManager.tokens(context).bgCanvas,
      body: SafeArea(
        child: SirkuitStateView(
          icon: SirkuitIconName.phone,
          largeIllustration: true,
          title: 'Perbarui aplikasi',
          description:
              'Versi ${AppConfig.appVersion} sudah tidak didukung. Pasang versi terbaru untuk melanjutkan. Akun dan progres belajar Anda tetap aman.',
          actionLabel: 'Buka toko aplikasi',
          onAction: () => _openStore(context),
        ),
      ),
    );
  }
}
