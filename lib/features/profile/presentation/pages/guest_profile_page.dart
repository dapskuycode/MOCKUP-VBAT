import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class GuestProfilePage extends StatelessWidget {
  const GuestProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    if (!SessionManager.isLoggedIn.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!SessionManager.isLoggedIn.value && context.mounted) {
          context.push('/login');
        }
      });
    }

    final tokens = ThemeManager.tokens(context);

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 100),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              color: tokens.bgBrand,
              padding: EdgeInsets.only(
                top: MediaQuery.of(context).padding.top + SirkuitSpacing.s24,
                bottom: SirkuitSpacing.s24,
                left: SirkuitSpacing.s24,
                right: SirkuitSpacing.s24,
              ),
              child: SirkuitAdaptiveBody(
                maxWidth: 680,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.person_outline_rounded,
                        size: 34,
                        color: tokens.textBrand,
                      ),
                    ),
                    const SizedBox(height: SirkuitSpacing.s16),
                    Text(
                      'Belum masuk ke akun',
                      textAlign: TextAlign.center,
                      style: SirkuitTypography.titleLg(tokens.textOnBrand),
                    ),
                    const SizedBox(height: SirkuitSpacing.s4),
                    Text(
                      'Masuk untuk menyimpan progres, sertifikat & KTA',
                      textAlign: TextAlign.center,
                      style: SirkuitTypography.bodyMd(
                        tokens.textOnBrand.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SirkuitAdaptiveBody(
              maxWidth: 680,
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: SirkuitButton(
                          label: 'Masuk',
                          onPressed: () => context.push('/login'),
                        ),
                      ),
                      const SizedBox(width: SirkuitSpacing.s12),
                      Expanded(
                        child: SirkuitButton(
                          label: 'Daftar gratis',
                          variant: SirkuitButtonVariant.secondary,
                          onPressed: () => context.push('/register'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Container(
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: Border.all(color: tokens.borderDefault),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Keuntungan member',
                          style: SirkuitTypography.titleSm(tokens.textPrimary),
                        ),
                        const SizedBox(height: SirkuitSpacing.s12),
                        _benefitRow(
                          tokens,
                          SirkuitIconName.course,
                          'Preview video materi gratis',
                        ),
                        _benefitRow(
                          tokens,
                          SirkuitIconName.certificate,
                          'Sertifikat digital resmi & KTA',
                        ),
                        _benefitRow(
                          tokens,
                          SirkuitIconName.users,
                          'Bergabung komunitas teknisi',
                        ),
                        _benefitRow(
                          tokens,
                          SirkuitIconName.bestdeal,
                          'Harga spesial dari mitra sponsor',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s20),
                  Text(
                    'Jelajahi dulu',
                    style: SirkuitTypography.labelLg(tokens.textSecondary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _exploreTile(
                        tokens,
                        icon: SirkuitIconName.course,
                        hue: SirkuitIconHue.blue,
                        label: 'Lihat kursus',
                        onTap: () => SessionManager.currentTabIndex.value = 2,
                      ),
                      _exploreTile(
                        tokens,
                        icon: SirkuitIconName.shop,
                        hue: SirkuitIconHue.orange,
                        label: 'Lihat produk',
                        onTap: () => SessionManager.currentTabIndex.value = 1,
                      ),
                      _exploreTile(
                        tokens,
                        icon: SirkuitIconName.seal,
                        hue: SirkuitIconHue.sky,
                        label: 'Cari brand',
                        onTap: () => context.push('/brand'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _benefitRow(SirkuitColors tokens, SirkuitIconName icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SirkuitSpacing.s12),
      child: Row(
        children: [
          SirkuitIcon(icon, size: 22),
          const SizedBox(width: SirkuitSpacing.s12),
          Expanded(
            child: Text(
              text,
              style: SirkuitTypography.bodyMd(tokens.textPrimary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _exploreTile(
    SirkuitColors tokens, {
    required SirkuitIconName icon,
    required SirkuitIconHue hue,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: Padding(
        padding: const EdgeInsets.all(SirkuitSpacing.s8),
        child: Column(
          children: [
            SirkuitIconTile(
              icon: icon,
              hue: hue,
              size: SirkuitIconTileSize.s48,
            ),
            const SizedBox(height: SirkuitSpacing.s8),
            Text(label, style: SirkuitTypography.labelMd(tokens.textSecondary)),
          ],
        ),
      ),
    );
  }
}
