import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_completed_page.dart';

/// Halaman `06c Verifikasi sertifikat · halaman web publik · Compact` (Figma `150:6368`).
class CertificateVerificationPage extends StatelessWidget {
  final String code;
  final String learnerName;
  final String courseTitle;
  final String certificateNumber;
  final String issuedDateShort;
  final String issuedPlaceDate;
  final String issuedTimestamp;
  final String signedAtStamp;
  final String documentHash;
  final String predicateLabel;
  final String competencySummary;
  final String verificationUrl;
  final bool isValid;

  const CertificateVerificationPage({
    super.key,
    this.code = 'AND-2026-00418',
    this.learnerName = 'Andi Pratama Wijaya',
    this.courseTitle = 'Teknisi Android Tingkat Dasar',
    this.certificateNumber = 'VBAT/AND/2026/00418',
    this.issuedDateShort = '12 Desember 2026',
    this.issuedPlaceDate = 'Jakarta, 12 Desember 2026',
    this.issuedTimestamp = '12 Desember 2026, 10.42 WIB',
    this.signedAtStamp =
        'Ditandatangani secara elektronik · 12/12/2026 10.42 WIB',
    this.documentHash = '9f2c7a41 b3d0e85c 61fa2c97 e08b4d13',
    this.predicateLabel = 'Sangat Baik (86)',
    this.competencySummary =
        '30 materi pokok dan 14 jam pelatihan, serta lulus ujian pilihan ganda, uraian, dan studi kasus dengan predikat Sangat Baik (nilai 86). Kompetensi: membaca skema, analisis jalur power, diagnosa HP mati total, dan penggantian komponen SMD.',
    this.verificationUrl = 'https://vbat.id/verify/AND-2026-00418',
    this.isValid = true,
  });

  String get _addressBarLabel {
    final trimmed = verificationUrl
        .replaceFirst(RegExp(r'^https?://'), '')
        .trim();
    if (trimmed.isNotEmpty) return trimmed;
    return 'vbat.id/verify/$code';
  }

  @override
  Widget build(BuildContext context) {
    final SirkuitColors tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final bool canPop = Navigator.of(context).canPop();
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isCompact = !SirkuitBreakpoints.useNavRail(screenWidth);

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
                  _buildStatusBanner(tokens, isDark),
                  const SizedBox(height: 16),
                  CertificateA4PreviewCard(
                    learnerName: learnerName,
                    courseTitle: courseTitle,
                    certificateNumber: certificateNumber,
                    competencySummary: competencySummary,
                    issuedPlaceDate: issuedPlaceDate,
                    issuedTimestamp: issuedTimestamp,
                    signedAtStamp: signedAtStamp,
                    documentHash: documentHash,
                    verificationUrl: verificationUrl,
                  ),
                  const SizedBox(height: 16),
                  _buildDetailCard(tokens),
                  const SizedBox(height: 16),
                  Text(
                    'Diterbitkan oleh VBAT Ponsel bersama LPK Quantum. Data di halaman ini harus sama dengan sertifikat yang kamu terima; jika berbeda, sertifikat tersebut tidak sah.',
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.bodySm(
                      tokens.textTertiary,
                    ).copyWith(fontSize: 11),
                  ),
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
                          _addressBarLabel,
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

  Widget _buildStatusBanner(SirkuitColors tokens, bool isDark) {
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
                      : 'Sertifikat tidak valid atau dicabut',
                  style: SirkuitTypography.titleSm(
                    titleColor,
                  ).copyWith(fontSize: 15, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  isValid
                      ? 'Tanda tangan digital cocok dengan data penerbit.'
                      : 'Dokumen ini tidak cocok atau telah dinonaktifkan oleh penerbit.',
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

  Widget _buildDetailCard(SirkuitColors tokens) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        children: [
          _detailRow(tokens: tokens, label: 'Nama', value: learnerName),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(tokens: tokens, label: 'Kelas', value: courseTitle),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(tokens: tokens, label: 'Nomor', value: certificateNumber),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(tokens: tokens, label: 'Terbit', value: issuedDateShort),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(tokens: tokens, label: 'ID dokumen', value: documentHash),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(tokens: tokens, label: 'Predikat', value: predicateLabel),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(
            tokens: tokens,
            label: 'Ditandatangani',
            value: 'Tomi · Instruktur Utama',
          ),
          _detailRow(
            tokens: tokens,
            label: '',
            value: 'Direktur LPK Quantum',
          ),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(
            tokens: tokens,
            label: 'Status',
            value: isValid ? 'Aktif, berlaku selamanya' : 'Dicabut / Tidak aktif',
          ),
          Divider(height: 1, color: tokens.borderDefault),
          _detailRow(
            tokens: tokens,
            label: 'Integritas',
            value: isValid
                ? 'Tanda tangan cocok, dokumen tidak diubah'
                : 'Verifikasi tanda tangan digital gagal',
          ),
        ],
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
