import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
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
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String name = SessionManager.userName.isNotEmpty
        ? SessionManager.userName
        : 'Teknisi VBAT';
    final String memberNo = SessionManager.membershipNumber.isNotEmpty
        ? SessionManager.membershipNumber
        : 'VBAT-2026-ALUMNI';
    const benefits = [
      'Semua materi kelas yang kamu miliki',
      'Hardware Solution (setelah kelas 100%)',
      'Unduh video offline terenkripsi',
      'Konsultasi WhatsApp Pak Tomi',
    ];

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          titleSpacing: 4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
          title: Text(
            'Langganan & Akses',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
      body: SafeArea(
        child: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(SirkuitSpacing.s16),
          children: [
            SirkuitAdaptiveBody(
              maxWidth: 680,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    decoration: BoxDecoration(
                      color: tokens.bgBrand,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: isDark
                          ? Border.all(color: tokens.borderDefault)
                          : null,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'KTA VBAT',
                              style: SirkuitTypography.labelMd(
                                tokens.textOnBrand,
                              ),
                            ),
                            const SirkuitIcon(SirkuitIconName.qr, size: 36),
                          ],
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        Text(
                          name,
                          style: SirkuitTypography.titleMd(tokens.textOnBrand),
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        Text(
                          '$memberNo · Berlaku selamanya',
                          style: SirkuitTypography.bodySm(
                            tokens.textOnBrand.withValues(alpha: 0.9),
                          ),
                        ),
                      ],
                    ),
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
                      boxShadow: SirkuitShadows.card(isDark),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SirkuitIcon(SirkuitIconName.crown, size: 24),
                            const SizedBox(width: SirkuitSpacing.s8),
                            Expanded(
                              child: Text(
                                'Free Premium alumni',
                                style: SirkuitTypography.titleSm(
                                  tokens.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Akses semua materi & Hardware Solution gratis sampai 5 Januari 2027.',
                          style: SirkuitTypography.bodyMd(tokens.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '23',
                              style: SirkuitTypography.display(
                                tokens.textWarning,
                              ),
                            ),
                            Text(
                              'hari lagi',
                              style: SirkuitTypography.bodyMd(
                                tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Container(
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    decoration: BoxDecoration(
                      color: tokens.bgBrandSubtle,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: Border.all(
                        color: tokens.actionPrimary,
                        width: 1.5,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: SirkuitSpacing.s4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Rp100.000',
                              style: SirkuitTypography.priceLg(
                                tokens.textPrimary,
                              ),
                            ),
                            Text(
                              '/ tahun',
                              style: SirkuitTypography.bodyMd(
                                tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        for (var i = 0; i < benefits.length; i++) ...[
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.check_rounded,
                                size: 20,
                                color: tokens.textSuccess,
                              ),
                              const SizedBox(width: SirkuitSpacing.s8),
                              Expanded(
                                child: Text(
                                  benefits[i],
                                  style: SirkuitTypography.bodyMd(
                                    tokens.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (i < benefits.length - 1)
                            const SizedBox(height: SirkuitSpacing.s8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  SirkuitButton(
                    label: 'Perpanjang sekarang',
                    onPressed: () => context.push('/pricelist'),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  Text(
                    'Kalau tidak diperpanjang, materi terkunci. KTA dan sertifikat tetap aktif.',
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.bodySm(tokens.textSecondary),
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
}
