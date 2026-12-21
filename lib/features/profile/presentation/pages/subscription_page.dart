import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';

class SubscriptionPage extends StatefulWidget {
  final ApiClient? apiClient;

  const SubscriptionPage({super.key, this.apiClient});

  @override
  State<SubscriptionPage> createState() => _SubscriptionPageState();
}

class _SubscriptionPageState extends State<SubscriptionPage> {
  static const _classLabels = {'android': 'Android', 'iphone': 'iPhone'};

  /// Server access per class, only for classes the user has or had.
  Map<String, Map> _access = const {};
  bool _awaitsConfirmation = false;
  PaymentPackageModel? _renewal;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    SessionManager.activeEntitlements.addListener(_loadSubscriptionDetails);
    _loadSubscriptionDetails();
  }

  Future<void> _loadSubscriptionDetails() async {
    if (_failed) setState(() => _failed = false);
    try {
      final client = widget.apiClient ?? ApiClient(dio: Dio());
      if (SessionManager.isLoggedIn.value) {
        final res = await client.get('/entitlements/access');
        final access = res.data['data']['access'] as Map;
        if (!mounted) return;
        setState(() {
          _awaitsConfirmation = _classLabels.keys.any(
            (type) => (access[type] as Map?)?['reason'] == 'email_unverified',
          );
          _access = {
            for (final type in _classLabels.keys)
              if (access[type] case final Map entry
                  when entry['has_access'] == true ||
                      entry['state'] == 'expired')
                type: entry,
          };
        });
      }
      final packages = await PaymentRepository(api: client).fetchPackages();
      if (!mounted) return;
      setState(() {
        _renewal = packages.where((p) => p.renewalOnly).firstOrNull;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  static bool _isPermanent(Map entry) =>
      entry['has_access'] == true && entry['expires_at'] == null;

  /// Every class is owned for good, so there is nothing left to sell or renew.
  bool get _ownsEverything =>
      _access.length == _classLabels.length &&
      _access.values.every(_isPermanent);

  static String _describe(Map entry) {
    if (_isPermanent(entry)) return 'Akses selamanya';
    final active = entry['has_access'] == true;
    final end = DateTime.tryParse(
      entry['expires_at']?.toString() ?? '',
    )?.toLocal();
    if (end == null) return active ? 'Aktif' : 'Berakhir';
    final date =
        '${end.day.toString().padLeft(2, '0')}/${end.month.toString().padLeft(2, '0')}/${end.year}';
    return active ? 'Aktif hingga $date' : 'Berakhir $date';
  }

  String? get _accessSummary {
    if (_access.isEmpty) return null;
    final lines = _access.map((type, entry) => MapEntry(type, _describe(entry)));
    if (lines.length == _classLabels.length &&
        lines.values.toSet().length == 1) {
      return lines.values.first;
    }
    return lines.entries
        .map((e) => '${_classLabels[e.key]}: ${e.value}')
        .join('\n');
  }

  Widget? _buildAction() {
    if (_failed) {
      return SirkuitButton(
        label: 'Coba lagi',
        onPressed: _loadSubscriptionDetails,
      );
    }
    if (_ownsEverything) return null;
    final renewal = _renewal;
    if (renewal != null && _access.values.any((e) => !_isPermanent(e))) {
      final days = renewal.accessDays ?? 365;
      return SirkuitButton(
        label:
            'Perpanjang ${PaymentRepository.formatRupiah(renewal.payablePrice)}/${days == 365 ? 'tahun' : '$days hari'}',
        onPressed: () =>
            context.push('/checkout', extra: renewal.checkoutExtra),
      );
    }
    return SirkuitButton(
      label: 'Lihat paket belajar',
      onPressed: () => context.push('/pricelist'),
    );
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    SessionManager.activeEntitlements.removeListener(_loadSubscriptionDetails);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = Theme.of(context).brightness == Brightness.dark;
    final String name = SessionManager.userName.isNotEmpty
        ? SessionManager.userName
        : 'Teknisi VBAT';
    final bool hasActivePremium = _access.isEmpty
        ? SessionManager.isPremium.value
        : _access.values.any((e) => e['has_access'] == true);
    final String memberNo = SessionManager.membershipNumber.isNotEmpty
        ? SessionManager.membershipNumber
        : 'VBAT-XXXX-XXXX';
    final String memberStatusLine = SessionManager.hasPermanentMembership
        ? '$memberNo · Berlaku selamanya'
        : '$memberNo · KTA belum aktif';
    final action = _buildAction();
    final (String accessTitle, String accessText) = hasActivePremium
        ? (
            'Akses Premium Aktif',
            'Kamu memiliki akses ke materi kelas dan fitur alumni sesuai paket aktifmu.',
          )
        : _access.isNotEmpty
        ? ('Akses Berakhir', '')
        : _failed
        ? (
            'Status akses belum dimuat',
            'Periksa koneksi internetmu, lalu coba lagi.',
          )
        : (
            'Belum Berlangganan',
            'Pilih paket belajar untuk membuka akses penuh kelas, Hardware Solution, dan KTA resmi.',
          );
    const benefits = [
      'Semua materi kelas yang kamu miliki',
      'Hardware Solution (setelah kelas 100%)',
      'Simpan modul PDF untuk dibaca offline',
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
                                accessTitle,
                                style: SirkuitTypography.titleSm(
                                  tokens.textPrimary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _accessSummary ?? accessText,
                          style: SirkuitTypography.bodyMd(tokens.textSecondary),
                        ),
                        if (_awaitsConfirmation) ...[
                          const SizedBox(height: SirkuitSpacing.s12),
                          Text(
                            'Akun alumni Anda menunggu konfirmasi admin. Kelas alumni terbuka setelah akun dikonfirmasi.',
                            style: SirkuitTypography.bodyMd(tokens.textWarning),
                          ),
                          const SizedBox(height: SirkuitSpacing.s12),
                          SirkuitButton(
                            label: 'Hubungi admin',
                            variant: SirkuitButtonVariant.secondary,
                            onPressed: () => SafeLink.openSupport(context),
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
                  if (action != null) ...[
                    action,
                    const SizedBox(height: SirkuitSpacing.s16),
                    Text(
                      'Kalau tidak diperpanjang, materi terkunci. KTA dan sertifikat tetap aktif.',
                      textAlign: TextAlign.center,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ],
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
