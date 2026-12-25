import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/results_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_completed_page.dart';

/// Halaman `06c Verifikasi sertifikat · halaman web publik · Compact` (Figma `150:6368`).
class CertificateVerificationPage extends StatefulWidget {
  /// Token dari QR atau nomor sertifikat.
  final String code;
  final ResultsRepository? repository;

  const CertificateVerificationPage({
    super.key,
    required this.code,
    this.repository,
  });

  @override
  State<CertificateVerificationPage> createState() =>
      _CertificateVerificationPageState();
}

class _CertificateVerificationPageState
    extends State<CertificateVerificationPage> {
  late final ResultsRepository _repository =
      widget.repository ?? ResultsRepository(ApiClient(dio: Dio()));
  late final String _code = widget.code.trim();
  bool _loading = true;
  String? _error;
  CertificateCheck? _certificate;

  String get _url =>
      '${AppConfigStore.publicWebUrl}/verify/${Uri.encodeComponent(_code)}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    CertificateCheck? certificate;
    String? error;
    try {
      certificate = await _repository.verify(_code);
    } on ResultsFailure catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
      _certificate = certificate;
    });
  }

  @override
  Widget build(BuildContext context) {
    final SirkuitColors tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final bool canPop = Navigator.of(context).canPop();
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isCompact = !SirkuitBreakpoints.useNavRail(screenWidth);
    final CertificateCheck? certificate = _certificate;

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      body: Column(
        children: [
          _buildAddressHeader(context, tokens, canPop),
          Expanded(
            child: SirkuitAdaptiveBody(
              maxWidth: 640,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 16 : 24,
                  20,
                  isCompact ? 16 : 24,
                  32,
                ),
                children: [
                  _buildIssuerLogos(tokens),
                  const SizedBox(height: 16),
                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 48),
                      child: Center(
                        child: CircularProgressIndicator(
                          semanticsLabel: 'Memeriksa sertifikat',
                        ),
                      ),
                    )
                  else if (_error != null)
                    SirkuitStatePresets.serverError(
                      message: _error,
                      onRetry: _load,
                    )
                  else if (certificate == null)
                    const SirkuitStateView(
                      icon: SirkuitIconName.search,
                      hue: SirkuitIconHue.blue,
                      largeIllustration: true,
                      title: 'Sertifikat tidak ditemukan',
                      description:
                          'Kode ini tidak terdaftar, atau pemiliknya belum mengizinkan verifikasi publik. Periksa kembali kode pada sertifikat.',
                    )
                  else ...[
                    _buildStatusBanner(tokens, isDark, certificate),
                    const SizedBox(height: 16),
                    // A revoked certificate is not drawn: it would pass as valid.
                    if (certificate.type == 'course_completion' &&
                        !certificate.isRevoked) ...[
                      CertificateA4PreviewCard(
                        learnerName: certificate.learnerName,
                        courseTitle: certificate.courseTitle,
                        certificateNumber: certificate.number,
                        issuedPlaceDate: formatIssuedDate(certificate.issuedAt),
                        issuedTimestamp: formatIssuedDate(certificate.issuedAt),
                        verificationUrl: _url,
                      ),
                      const SizedBox(height: 16),
                    ],
                    _buildDetailCard(tokens, certificate),
                    const SizedBox(height: 16),
                    Text(
                      'Diterbitkan oleh VBAT Ponsel bersama LPK Quantum. Data di halaman ini harus sama dengan sertifikat yang kamu terima; jika berbeda, sertifikat tersebut tidak sah.',
                      textAlign: TextAlign.center,
                      style: SirkuitTypography.bodySm(
                        tokens.textTertiary,
                      ).copyWith(fontSize: 11),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
  Widget _buildAddressHeader(
    BuildContext context,
    SirkuitColors tokens,
    bool canPop,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(bottom: BorderSide(color: tokens.borderDefault)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              if (canPop) ...[
                Semantics(
                  button: true,
                  label: 'Kembali',
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(),
                    borderRadius: BorderRadius.circular(18),
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(
                        Icons.arrow_back_rounded,
                        size: 20,
                        color: tokens.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgMuted,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_rounded,
                        size: 13,
                        color: tokens.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _url.replaceFirst(RegExp(r'^https?://'), ''),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.labelMd(
                            tokens.textPrimary,
                          ).copyWith(fontSize: 13, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildIssuerLogos(SirkuitColors tokens) {
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Image.asset(
          'assets/images/vbat_logo_shadow.png',
          width: 110,
          height: 40,
          fit: BoxFit.contain,
        ),
        Container(width: 1, height: 28, color: tokens.borderDefault),
        Image.asset(
          'assets/images/cert_logo_quantum.png',
          width: 129,
          height: 36,
          fit: BoxFit.contain,
        ),
      ],
    );
  }

  Widget _buildStatusBanner(
    SirkuitColors tokens,
    bool isDark,
    CertificateCheck certificate,
  ) {
    final bool isValid = certificate.isValid;
    final Color bgColor = isValid
        ? (isDark ? const Color(0xFF0E2D1F) : const Color(0xFFE5F7ED))
        : (isDark ? const Color(0xFF36141A) : const Color(0xFFFEE2E2));
    final Color titleColor = isValid
        ? (isDark ? const Color(0xFF34D399) : const Color(0xFF0D804D))
        : (isDark ? const Color(0xFFF87171) : const Color(0xFFB91C1C));
    final Color subtitleColor = isValid
        ? (isDark ? const Color(0xFFA7F3D0) : const Color(0xFF335947))
        : (isDark ? const Color(0xFFFECACA) : const Color(0xFF7F1D1D));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          if (isValid)
            const SirkuitIcon(SirkuitIconName.shieldCheck, size: 36)
          else
            Icon(
              Icons.gpp_bad_rounded,
              size: 36,
              color: titleColor,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isValid
                      ? 'Sertifikat ini asli dan valid'
                      : certificate.isRevoked
                      ? 'Sertifikat dicabut'
                      : 'Masa berlaku sertifikat berakhir',
                  style: SirkuitTypography.titleSm(
                    titleColor,
                  ).copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  isValid
                      ? 'Terdaftar resmi di VBAT Ponsel.'
                      : 'Sertifikat ini tidak berlaku lagi.',
                  style: SirkuitTypography.bodySm(
                    subtitleColor,
                  ).copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailCard(SirkuitColors tokens, CertificateCheck certificate) {
    final DateTime? expiresAt = certificate.expiresAt;
    final DateTime? revokedAt = certificate.revokedAt;
    final String status = certificate.isRevoked
        ? revokedAt == null
              ? 'Dicabut'
              : 'Dicabut ${formatIssuedDate(revokedAt)}'
        : expiresAt == null
        ? 'Aktif, berlaku selamanya'
        : certificate.isValid
        ? 'Aktif sampai ${formatIssuedDate(expiresAt)}'
        : 'Berakhir ${formatIssuedDate(expiresAt)}';
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        children: [
          _detailRow(tokens: tokens, label: 'Nama', value: certificate.learnerName),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(tokens: tokens, label: 'Kelas', value: certificate.courseTitle),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(tokens: tokens, label: 'Nomor', value: certificate.number),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(
            tokens: tokens,
            label: 'Terbit',
            value: formatIssuedDate(certificate.issuedAt),
          ),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(tokens: tokens, label: 'Status', value: status),        ],
      ),
    );
  }

  Widget _detailRow({
    required SirkuitColors tokens,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              label,
              style: SirkuitTypography.bodySm(
                tokens.textSecondary,
              ).copyWith(fontSize: 12),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: SirkuitTypography.bodySm(
                tokens.textPrimary,
              ).copyWith(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
