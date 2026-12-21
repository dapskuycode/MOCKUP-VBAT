import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/brand_page.dart';

class GuestProfilePage extends StatelessWidget {
  final bool redirectIfLoggedOut;

  const GuestProfilePage({super.key, this.redirectIfLoggedOut = true});

  @override
  Widget build(BuildContext context) {
    if (redirectIfLoggedOut && !SessionManager.isLoggedIn.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!SessionManager.isLoggedIn.value &&
            context.mounted &&
            ModalRoute.of(context)?.isCurrent != false) {
          context.push('/login');
        }
      });
    }

    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 32),
          child: Column(
            children: [
              // --- 1. Header (`12:1088`) ---
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: tokens.bgBrand,
                  border: isDark
                      ? Border(bottom: BorderSide(color: tokens.borderDefault))
                      : null,
                ),
                padding: EdgeInsets.fromLTRB(
                  SirkuitSpacing.s24,
                  MediaQuery.of(context).padding.top + 10,
                  SirkuitSpacing.s24,
                  SirkuitSpacing.s24,
                ),
                child: SirkuitAdaptiveBody(
                  maxWidth: 680,
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: isDark
                              ? tokens.bgSurfaceRaised
                              : tokens.bgSurface,
                          shape: BoxShape.circle,
                          border: isDark
                              ? Border.all(
                                  color: Colors.white.withValues(alpha: 0.14),
                                )
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.person_outline_rounded,
                          size: 40,
                          color: tokens.textBrand,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Belum masuk ke akun',
                        textAlign: TextAlign.center,
                        style: SirkuitTypography.titleMd(tokens.textOnBrand),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Masuk untuk menyimpan progres, sertifikat & KTA',
                        textAlign: TextAlign.center,
                        style: SirkuitTypography.bodySm(tokens.textOnBrand),
                      ),
                    ],
                  ),
                ),
              ),

              // --- 2. Body (`12:1098`) ---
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
                        border: isDark
                            ? Border.all(color: tokens.borderDefault)
                            : null,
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
                          const SizedBox(height: SirkuitSpacing.s12),
                          _benefitRow(
                            tokens,
                            SirkuitIconName.certificate,
                            'Sertifikat digital resmi & KTA',
                          ),
                          const SizedBox(height: SirkuitSpacing.s12),
                          _benefitRow(
                            tokens,
                            SirkuitIconName.users,
                            'Bergabung komunitas teknisi',
                          ),
                          const SizedBox(height: SirkuitSpacing.s12),
                          _benefitRow(
                            tokens,
                            SirkuitIconName.bestdeal,
                            'Harga spesial dari mitra sponsor',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SirkuitSpacing.s16),
                    Text(
                      'Jelajahi dulu',
                      style: SirkuitTypography.labelMd(tokens.textSecondary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const BrandPage(),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _benefitRow(SirkuitColors tokens, SirkuitIconName icon, String text) {
    return Row(
      children: [
        SirkuitIcon(icon, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: SirkuitTypography.bodyMd(tokens.textPrimary),
          ),
        ),
      ],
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
      child: SizedBox(
        width: 100,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SirkuitSpacing.s4),
          child: Column(
            children: [
              SirkuitIconTile(
                icon: icon,
                hue: hue,
                size: SirkuitIconTileSize.s48,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.labelSm(tokens.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
