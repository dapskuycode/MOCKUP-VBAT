import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';

class SubscriptionPage extends StatefulWidget {
  const SubscriptionPage({super.key});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  String? _expirySummary;
  String? _renewalPriceLabel;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _loadSubscriptionDetails();
  }

  Future<void> _loadSubscriptionDetails() async {
    try {
      final client = ApiClient(dio: Dio());
      if (SessionManager.isLoggedIn.value) {
        final accessRes = await client.get('/entitlements/access');
        final access = accessRes.data is Map && accessRes.data['data'] is Map
            ? accessRes.data['data']['access']
            : null;
        if (access is Map) {
          DateTime? latestExpiry;
          for (final entry in access.values) {
            if (entry is Map && entry['has_access'] == true) {
              final raw = entry['expires_at']?.toString();
              final parsed = raw != null ? DateTime.tryParse(raw) : null;
              if (parsed != null &&
                  (latestExpiry == null || parsed.isAfter(latestExpiry))) {
                latestExpiry = parsed;
              }
            }
          }
          if (latestExpiry != null && mounted) {
            final d = latestExpiry.toLocal();
            setState(() {
              _expirySummary =
                  'Aktif hingga ${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
            });
          }
        }
      }
      final packages = await PaymentRepository(api: client).fetchPackages();
      if (packages.isNotEmpty && mounted) {
        final lowest = packages
            .map((p) => p.payablePrice)
            .reduce((a, b) => a < b ? a : b);
        setState(() {
          _renewalPriceLabel =
              'Mulai dari ${PaymentRepository.formatRupiah(lowest)}';
        });
      }
    } catch (_) {}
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
    final bool hasActivePremium = SessionManager.isPremium.value;
    final String memberNo = SessionManager.membershipNumber.isNotEmpty
        ? SessionManager.membershipNumber
        : 'VBAT-XXXX-XXXX';
    final String memberStatusLine = SessionManager.hasPermanentMembership
        ? '$memberNo · Aktif'
        : '$memberNo · KTA belum aktif';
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
                          memberStatusLine,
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
                                hasActivePremium
                                    ? 'Akses Premium Aktif'
                                    : 'Belum Berlangganan',
                                style: SirkuitTypography.titleSm(
                                  tokens.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          hasActivePremium
                              ? (_expirySummary ??
                                    'Kamu memiliki akses ke materi kelas dan fitur alumni sesuai paket aktifmu.')
                              : 'Pilih paket belajar untuk membuka akses penuh kelas, Hardware Solution, dan KTA resmi.',
                          style: SirkuitTypography.bodyMd(tokens.textSecondary),
                        ),
                        if (_renewalPriceLabel != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            _renewalPriceLabel!,
                            style: SirkuitTypography.labelMd(tokens.textBrand),
                          ),
                        ],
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
                        Text(
                          'Manfaat keanggotaan',
                          style: SirkuitTypography.titleSm(tokens.textPrimary),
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
