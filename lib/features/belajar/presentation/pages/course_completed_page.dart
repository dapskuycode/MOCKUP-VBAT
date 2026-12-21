import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

/// Tanggal terbit dalam WIB, misalnya `12 Des 2026, 10.42`.
String formatIssuedDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];
  final wib = date.toUtc().add(const Duration(hours: 7));
  final hh = wib.hour.toString().padLeft(2, '0');
  final mm = wib.minute.toString().padLeft(2, '0');
  return '${wib.day} ${months[wib.month - 1]} ${wib.year}, $hh.$mm';
}

/// Halaman `06a Selamat · kelas selesai · Compact` (Figma `150:6270`).
class CourseCompletedPage extends StatelessWidget {
  /// Hasil `ResultsRepository.issue`.
  final Map<String, dynamic> certificate;
  final int? courseId;
  final bool hardwareUnlocked;
  final Future<bool> Function(Uri uri)? onLaunchShareUrl;

  const CourseCompletedPage({
    super.key,
    required this.certificate,
    this.courseId,
    this.hardwareUnlocked = false,
    this.onLaunchShareUrl,
  });

  String get _learnerName => certificate['learner_name'] as String;
  String get _number => certificate['number'] as String;
  String get _courseTitle =>
      (certificate['course_title'] ?? certificate['title']) as String;

  /// Null while the certificate is private: the link would not open for anyone.
  String? get _publicLink => certificate['is_public'] == true
      ? certificate['verification_url'] as String?
      : null;
  Future<void> _shareToWhatsApp(BuildContext context) async {
    final String shareText =
        'Saya baru saja lulus $_courseTitle di VBAT Ponsel!${_publicLink == null ? '' : ' Cek keaslian sertifikat: $_publicLink'}';
    final Uri waUri = Uri.https('wa.me', '/', {'text': shareText});
    bool launched = false;
    try {
      launched = await (onLaunchShareUrl?.call(waUri) ??
          launchUrl(waUri, mode: LaunchMode.externalApplication));
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      unawaited(Clipboard.setData(ClipboardData(text: shareText)));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Teks kelulusan disalin untuk dibagikan.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final SirkuitColors tokens = ThemeManager.tokens(context);
    final String issued = formatIssuedDate(
      DateTime.parse(certificate['issued_at'] as String),
    );
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      body: SafeArea(
        child: SirkuitAdaptiveBody(
          maxWidth: 560,
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 28,
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: (constraints.maxHeight - 56).clamp(
                      0,
                      double.infinity,
                    ),
                  ),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          'Selamat, ${_learnerName.trim().split(RegExp(r'\s+')).first}!',
                          textAlign: TextAlign.center,
                          style: SirkuitTypography.titleLg(tokens.textPrimary)
                              .copyWith(
                                fontSize: 26,
                                fontWeight: FontWeight.w800,
                                height: 1.25,
                              ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          'Kamu lulus $_courseTitle.',
                          textAlign: TextAlign.center,
                          style: SirkuitTypography.bodyMd(
                            tokens.textSecondary,
                          ).copyWith(fontSize: 14),
                        ),
                        const SizedBox(height: 18),
                        CertificateA4PreviewCard(
                          learnerName: _learnerName,
                          courseTitle: _courseTitle,
                          certificateNumber: _number,
                          issuedPlaceDate: issued,
                          issuedTimestamp: issued,
                          verificationUrl: _publicLink,
                          onTapVerificationUrl: _publicLink == null
                              ? null
                              : () => context.push(
                                  '/verify/${Uri.encodeComponent(_number)}',
                                ),
                        ),                        const SizedBox(height: 18),
                        if (hardwareUnlocked)
                          _buildHardwareUnlockedBanner(context, tokens),
                        if (largeText)
                          const SizedBox(height: 24)
                        else
                          const Spacer(),
                        const SizedBox(height: 18),
                        _buildPrimaryButton(
                          label: 'Lihat sertifikat',
                          tokens: tokens,
                          onTap: () => context.push('/certificate'),
                        ),
                        const SizedBox(height: 18),
                        _buildOutlinedButton(
                          label: 'Bagikan ke WhatsApp',
                          tokens: tokens,
                          onTap: () => _shareToWhatsApp(context),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHardwareUnlockedBanner(
    BuildContext context,
    SirkuitColors tokens,
  ) {
    final String route = courseId != null
        ? '/hardware-solution?courseId=$courseId'
        : '/hardware-solution';
    return Material(
      color: tokens.bgBrandSubtle,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: InkWell(
        onTap: () => context.push(route),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Hardware Solution $_courseTitle sekarang terbuka',
                  style: SirkuitTypography.labelMd(
                    tokens.textPrimary,
                  ).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Buka ›',
                style: SirkuitTypography.labelMd(
                  tokens.textBrand,
                ).copyWith(fontSize: 13, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPrimaryButton({
    required String label,
    required SirkuitColors tokens,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: tokens.actionPrimary,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            alignment: Alignment.center,
            child: Text(
              label,
              style: SirkuitTypography.labelLg(
                tokens.actionOnPrimary,
              ).copyWith(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOutlinedButton({
    required String label,
    required SirkuitColors tokens,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 49),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              border: Border.all(color: tokens.actionPrimary, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: SirkuitTypography.labelLg(
                tokens.textBrand,
              ).copyWith(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pratinjau `Sertifikat Kompetensi · A4 landscape` (Figma `149:3` / `150:6287`).
class CertificateA4PreviewCard extends StatelessWidget {
  final String learnerName;
  final String courseTitle;
  final String certificateNumber;
  final String competencySummary;
  final String issuedPlaceDate;
  final String issuedTimestamp;
  final String signedAtStamp;
  final String documentHash;
  final String? verificationUrl;
  final VoidCallback? onTapVerificationUrl;

  const CertificateA4PreviewCard({
    super.key,
    required this.learnerName,
    required this.courseTitle,
    required this.certificateNumber,
    this.competencySummary = '',
    required this.issuedPlaceDate,
    required this.issuedTimestamp,
    this.signedAtStamp = 'Ditandatangani secara elektronik',
    this.documentHash = '—',
    this.verificationUrl,
    this.onTapVerificationUrl,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        boxShadow: const [
          BoxShadow(
            color: Color(0x240F1729),
            blurRadius: 18,
            offset: Offset(0, 6),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: AspectRatio(
        aspectRatio: 345 / 243.927,
        child: FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 345,
            height: 243.927,
            child: Stack(
              children: [
                // Pita kiri
                const Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4.301,
                  child: ColoredBox(color: Color(0xFF173373)),
                ),
                // Garis emas
                const Positioned(
                  left: 5.53,
                  top: 0,
                  bottom: 0,
                  width: 0.614,
                  child: ColoredBox(color: Color(0xFFB88A33)),
                ),
                // Bingkai luar
                Positioned(
                  left: 14.75,
                  top: 7.37,
                  width: 322.881,
                  height: 229.181,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFFD9D1BD),
                        width: 0.5,
                      ),
                    ),
                  ),
                ),
                // Logo VBAT
                Positioned(
                  left: 25.81,
                  top: 17.2,
                  width: 43.01,
                  height: 15.361,
                  child: Image.asset(
                    'assets/images/vbat_logo_shadow.png',
                    fit: BoxFit.contain,
                  ),
                ),
                // Logo Quantum
                Positioned(
                  left: 262.05,
                  top: 16.9,
                  width: 57.142,
                  height: 15.975,
                  child: Image.asset(
                    'assets/images/cert_logo_quantum.png',
                    fit: BoxFit.contain,
                  ),
                ),
                // Judul Sertifikat (Cinzel Bold · Figma 149:3)
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 43.01,
                  child: Text(
                    'SERTIFIKAT KOMPETENSI',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Cinzel',
                      fontSize: 10.445,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.8356,
                      color: Color(0xFF173373),
                    ),
                  ),
                ),
                // Nomor Sertifikat
                Positioned(
                  left: 0,
                  right: 0,
                  top: 58.37,
                  child: Text(
                    'Nomor  $certificateNumber',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 3.687,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2212,
                      color: Color(0xFF636E80),
                    ),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 71.89,
                  child: Text(
                    'Diberikan kepada',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 4.608,
                      color: Color(0xFF636E80),
                    ),
                  ),
                ),
                // Nama Penerima (Playfair Display Bold · Figma 152:13)
                Positioned(
                  left: 20,
                  right: 20,
                  top: 79.26,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      learnerName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: 15.361,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F1729),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  left: 107.99,
                  top: 101.38,
                  width: 129.029,
                  height: 0.5,
                  child: ColoredBox(color: Color(0xFFB88A33)),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  top: 107.52,
                  child: Text(
                    'atas keberhasilannya menyelesaikan kelas',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 4.608,
                      color: Color(0xFF636E80),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 114.9,
                  child: Text(
                    courseTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 6.759,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF173373),
                    ),
                  ),
                ),
                Positioned(
                  left: 40.4,
                  top: 127.19,
                  width: 264.203,
                  child: Text(
                    competencySummary,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 3.994,
                      height: 1.6,
                      color: Color(0xFF0F1729),
                    ),
                  ),
                ),
                // Blok Penandatangan Kiri (Tomi)
                Positioned(
                  left: 46.08,
                  top: 149.92,
                  width: 86.02,
                  child: Column(
                    children: [
                      Text(
                        issuedPlaceDate,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 3.687,
                          color: Color(0xFF0F1729),
                        ),
                      ),
                      const SizedBox(height: 1.5),
                      SvgPicture.asset(
                        'assets/images/cert_ttd_tomi.svg',
                        width: 52.226,
                        height: 17.204,
                      ),
                      const SizedBox(height: 1.5),
                      Container(
                        width: 67.587,
                        height: 0.4,
                        color: const Color(0xFF0F1729),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Tomi',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 4.301,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F1729),
                        ),
                      ),
                      const Text(
                        'Instruktur Utama, VBAT Ponsel',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 3.687,
                          color: Color(0xFF636E80),
                        ),
                      ),
                      Text(
                        signedAtStamp,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 2.765,
                          color: Color(0xFF636E80),
                        ),
                      ),
                    ],
                  ),
                ),
                // Blok Penandatangan Kanan (Direktur)
                Positioned(
                  left: 212.9,
                  top: 149.92,
                  width: 86.02,
                  child: Column(
                    children: [
                      const Text(
                        'Mengetahui,',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 3.687,
                          color: Color(0xFF0F1729),
                        ),
                      ),
                      const SizedBox(height: 1.5),
                      SvgPicture.asset(
                        'assets/images/cert_ttd_direktur.svg',
                        width: 55.298,
                        height: 17.204,
                      ),
                      const SizedBox(height: 1.5),
                      Container(
                        width: 67.587,
                        height: 0.4,
                        color: const Color(0xFF0F1729),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Direktur, LPK Quantum',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 3.687,
                          color: Color(0xFF636E80),
                        ),
                      ),
                      Text(
                        signedAtStamp,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'PlusJakartaSans',
                          fontSize: 2.765,
                          color: Color(0xFF636E80),
                        ),
                      ),
                    ],
                  ),
                ),
                // Garis verifikasi
                const Positioned(
                  left: 25.81,
                  top: 198.46,
                  width: 293.388,
                  height: 0.4,
                  child: ColoredBox(color: Color(0xFFD9D1BD)),
                ),
                // QR verifikasi (Figma 149:42 · radius 6, warna #0F1729)
                Positioned(
                  left: 25.81,
                  top: 201.53,
                  width: 28.264,
                  height: 28.264,
                  child: (verificationUrl != null && verificationUrl!.isNotEmpty)
                      ? Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(1.843),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: QrImageView(
                            data: verificationUrl!,
                            size: 28.264,
                            padding: const EdgeInsets.all(1.71),
                            backgroundColor: Colors.white,
                            eyeStyle: const QrEyeStyle(
                              eyeShape: QrEyeShape.square,
                              color: Color(0xFF0F1729),
                            ),
                            dataModuleStyle: const QrDataModuleStyle(
                              dataModuleShape: QrDataModuleShape.square,
                              color: Color(0xFF0F1729),
                            ),
                          ),
                        )
                      : Container(
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F7FA),
                            borderRadius: BorderRadius.circular(1.843),
                            border: Border.all(
                              color: const Color(0xFFD9D1BD),
                              width: 0.4,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.lock_outline_rounded,
                            size: 11,
                            color: Color(0xFF636E80),
                          ),
                        ),
                ),
                // Kolom Verifikasi Keaslian
                const Positioned(
                  left: 60.21,
                  top: 201.53,
                  width: 92.164,
                  child: Text(
                    'VERIFIKASI KEASLIAN',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 3.072,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2458,
                      color: Color(0xFF173373),
                    ),
                  ),
                ),
                _verifyRow(
                  top: 207.06,
                  label: 'Nomor sertifikat',
                  value: certificateNumber,
                ),
                _verifyRow(
                  top: 212.28,
                  label: 'Tanggal terbit',
                  value: issuedTimestamp,
                ),
                _verifyRow(
                  top: 217.51,
                  label: 'ID dokumen (SHA-256)',
                  value: documentHash,
                ),
                _verifyRow(
                  top: 222.73,
                  label: 'Tautan verifikasi',
                  value: (verificationUrl != null && verificationUrl!.isNotEmpty)
                      ? verificationUrl!
                      : 'Privat (aktifkan verifikasi publik)',
                  isLink: verificationUrl != null && verificationUrl!.isNotEmpty,
                  onTap: onTapVerificationUrl,
                ),
                // Catatan legal kanan
                const Positioned(
                  left: 208.6,
                  top: 201.53,
                  width: 110.597,
                  child: Text(
                    'Dokumen ini ditandatangani secara elektronik oleh VBAT Ponsel dan LPK Quantum. Setiap perubahan pada isi dokumen membuat tanda tangan tidak valid. Pastikan keaslian dengan memindai kode QR atau membuka tautan verifikasi; data yang tampil harus sama dengan dokumen ini.',
                    style: TextStyle(
                      fontFamily: 'PlusJakartaSans',
                      fontSize: 2.919,
                      height: 1.5,
                      color: Color(0xFF636E80),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static Widget _verifyRow({
    required double top,
    required String label,
    required String value,
    bool isLink = false,
    VoidCallback? onTap,
  }) {
    final Widget valueText = Text(
      value,
      style: TextStyle(
        fontFamily: 'PlusJakartaSans',
        fontSize: 3.072,
        fontWeight: isLink ? FontWeight.w600 : FontWeight.w500,
        color: isLink
            ? const Color(0xFF1C4FD9)
            : const Color(0xFF0F1729),
        decoration: isLink ? TextDecoration.underline : null,
      ),
    );
    return Positioned(
      left: 60.21,
      top: top,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 39.938,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'PlusJakartaSans',
                fontSize: 3.072,
                color: Color(0xFF636E80),
              ),
            ),
          ),
          const SizedBox(width: 0.622),
          SizedBox(
            width: 101.38,
            child: onTap != null
                ? GestureDetector(onTap: onTap, child: valueText)
                : valueText,
          ),
        ],
      ),
    );
  }
}
