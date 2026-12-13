import 'package:flutter/material.dart';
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
    final String name = SessionManager.userName.isNotEmpty
        ? SessionManager.userName
        : 'Teknisi VBAT';
    final String memberNo = SessionManager.membershipNumber.isNotEmpty
        ? SessionManager.membershipNumber
        : 'VBAT-2026-ALUMNI';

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
          'Langganan & Akses',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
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
                    padding: const EdgeInsets.all(SirkuitSpacing.s20),
                    decoration: BoxDecoration(
                      color: tokens.bgBrand,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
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
                                tokens.textOnBrand.withValues(alpha: 0.85),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: tokens.textOnBrand.withValues(
                                  alpha: 0.16,
                                ),
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.r8,
                                ),
                              ),
                              child: Icon(
                                Icons.qr_code_2_rounded,
                                color: tokens.textOnBrand,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SirkuitSpacing.s12),
                        Text(
                          name,
                          style: SirkuitTypography.titleLg(tokens.textOnBrand),
                        ),
                        const SizedBox(height: SirkuitSpacing.s4),
                        Text(
                          '$memberNo · Berlaku selamanya',
                          style: SirkuitTypography.bodySm(
                            tokens.textOnBrand.withValues(alpha: 0.85),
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
                      border: Border.all(color: tokens.borderDefault),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SirkuitIcon(SirkuitIconName.crown, size: 22),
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
                        const SizedBox(height: SirkuitSpacing.s8),
                        Text(
                          'Akses semua materi & Hardware Solution gratis sampai 5 Januari 2027.',
                          style: SirkuitTypography.bodyMd(tokens.textSecondary),
                        ),
                        const SizedBox(height: SirkuitSpacing.s12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '23',
                              style: SirkuitTypography.display(
                                tokens.textPrice,
                              ),
                            ),
                            const SizedBox(width: SirkuitSpacing.s8),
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
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              'Rp100.000',
                              style: SirkuitTypography.priceLg(
                                tokens.textPrimary,
                              ),
                            ),
                            const SizedBox(width: SirkuitSpacing.s4),
                            Text(
                              '/ tahun',
                              style: SirkuitTypography.bodyMd(
                                tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: SirkuitSpacing.s12),
                        for (final feat in const [
                          'Semua materi kelas yang kamu miliki',
                          'Hardware Solution (setelah kelas 100%)',
                          'Unduh video offline terenkripsi',
                          'Konsultasi WhatsApp Pak Tomi',
                        ]) ...[
                          Row(
                            children: [
                              Icon(
                                Icons.check_rounded,
                                size: 18,
                                color: tokens.statusSuccess,
                              ),
                              const SizedBox(width: SirkuitSpacing.s8),
                              Expanded(
                                child: Text(
                                  feat,
                                  style: SirkuitTypography.bodyMd(
                                    tokens.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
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
                  const SizedBox(height: SirkuitSpacing.s12),
                  SirkuitButton(
                    label: 'Lihat Paket Kelas Baru',
                    variant: SirkuitButtonVariant.secondary,
                    onPressed: () => context.push('/pricelist'),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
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
    );
  }
}
