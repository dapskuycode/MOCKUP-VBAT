import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

class KtaDigitalCard extends StatelessWidget {
  final VoidCallback? onUpgradePressed;
  final bool? isDark;

  const KtaDigitalCard({
    super.key,
    this.onUpgradePressed,
    this.isDark,
  });

  String _initialsFrom(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'VB';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  void _showQrDialog(BuildContext context, String memberId, String memberName) {
    final tokens = ThemeManager.tokens(context);
    final verificationUrl = 'https://vbat.id/membership/verify/$memberId';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r24),
        ),
        backgroundColor: tokens.bgSurface,
        child: Padding(
          padding: const EdgeInsets.all(SirkuitSpacing.s24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: tokens.bgBrandSubtle,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.verified_rounded,
                          color: tokens.textBrand,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Verifikasi KTA Publik',
                            style: SirkuitTypography.titleSm(
                              tokens.textPrimary,
                            ),
                          ),
                          Text(
                            'Scan untuk validasi keaslian',
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    icon: Icon(Icons.close_rounded, color: tokens.textTertiary),
                    onPressed: () => Navigator.of(ctx).pop(),
                  ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s20),
              Container(
                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  border: Border.all(color: tokens.borderDefault, width: 1.5),
                ),
                child: QrImageView(
                  data: verificationUrl,
                  version: QrVersions.auto,
                  size: 200.0,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Color(0xFF0A1F40),
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Color(0xFF1B4F9B),
                  ),
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text(
                memberId,
                style: SirkuitTypography.titleMd(
                  tokens.textPrimary,
                ).copyWith(letterSpacing: 1.5),
              ),
              const SizedBox(height: SirkuitSpacing.s4),
              Text(
                memberName,
                style: SirkuitTypography.labelLg(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: tokens.statusSuccess.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: tokens.textSuccess,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'STATUS: AKTIF SEUMUR HIDUP',
                      style: SirkuitTypography.labelSm(tokens.textSuccess),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: verificationUrl));
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text(
                          'Link verifikasi publik berhasil disalin!',
                        ),
                        backgroundColor: tokens.bgBrand,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                  icon: const Icon(Icons.copy_rounded, size: 16),
                  label: const Text('Salin Link Verifikasi'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: tokens.textBrand,
                    side: BorderSide(color: tokens.actionPrimary),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, currentThemeMode, _) {
        final bool effectiveDark = isDark ?? ThemeManager.isDark(context);

        return ValueListenableBuilder<Set<String>>(
          valueListenable: SessionManager.activeEntitlements,
          builder: (context, entitlements, _) {
            final bool isPermanent = SessionManager.hasPermanentMembership;
            final String memberId = SessionManager.membershipNumber;
            final String memberName = SessionManager.userName;
            final String initials = _initialsFrom(memberName);

            final Gradient cardGradient = isPermanent
                ? const LinearGradient(
                    colors: [
                      Color(0xFF0A1F40),
                      Color(0xFF10305E),
                      Color(0xFF1B4F9B),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : (effectiveDark
                    ? const LinearGradient(
                        colors: [Color(0xFF1E2430), Color(0xFF171D28)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      )
                    : const LinearGradient(
                        colors: [Color(0xFFFFFFFF), Color(0xFFF1F5F9)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ));

            final Color primaryText = (isPermanent || effectiveDark)
                ? Colors.white
                : SirkuitColors.light.textPrimary;
            final Color secondaryText = (isPermanent || effectiveDark)
                ? Colors.white.withValues(alpha: 0.72)
                : SirkuitColors.light.textSecondary;

            return GestureDetector(
              onTap: isPermanent
                  ? () => _showQrDialog(context, memberId, memberName)
                  : null,
              child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: cardGradient,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isPermanent
                      ? Colors.white.withValues(alpha: 0.14)
                      : (effectiveDark
                          ? SirkuitColors.dark.borderDefault
                          : SirkuitColors.light.borderDefault),
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0A1F40).withValues(
                      alpha: isPermanent ? (effectiveDark ? 0.45 : 0.28) : 0.08,
                    ),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  // Watermark sirkuit V halus
                  Positioned(
                    right: -12,
                    bottom: -16,
                    child: IgnorePointer(
                      child: Opacity(
                        opacity: isPermanent ? 0.07 : 0.04,
                        child: Image.asset(
                          'assets/images/vbat_logo.png',
                          width: 150,
                          height: 150,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header Kartu: Logo VBAT & Judul KTA (Figma 9:89)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                  child: Image.asset(
                                    'assets/images/vbat_logo.png',
                                    fit: BoxFit.contain,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  'VBAT PONSEL',
                                  style: SirkuitTypography.labelMd(primaryText)
                                      .copyWith(
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                      ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'KARTU TANDA ANGGOTA',
                                  style: SirkuitTypography.labelSm(primaryText)
                                      .copyWith(
                                        fontSize: 9,
                                        letterSpacing: 1.4,
                                      ),
                                ),
                                Text(
                                  'VBAT Academy · Member',
                                  style: SirkuitTypography.bodySm(secondaryText)
                                      .copyWith(fontSize: 10),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Container(
                          height: 1,
                          color: (isPermanent || effectiveDark)
                              ? Colors.white.withValues(alpha: 0.14)
                              : SirkuitColors.light.borderDefault,
                        ),
                        const SizedBox(height: 14),

                        // Tengah: Inisial + Nama Anggota + QR / CTA Aktivasi
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 54,
                              height: 64,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF4A84D4),
                                    Color(0xFF163F7C),
                                  ],
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                ),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  width: 1.5,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                initials,
                                style: SirkuitTypography.titleMd(
                                  Colors.white,
                                ).copyWith(fontSize: 19),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    memberName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SirkuitTypography.titleSm(
                                      primaryText,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isPermanent
                                        ? 'Anggota aktif VBAT Academy'
                                        : 'KTA belum aktif',
                                    style: SirkuitTypography.bodySm(
                                      secondaryText,
                                    ).copyWith(fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isPermanent)
                              GestureDetector(
                                onTap: () =>
                                    _showQrDialog(context, memberId, memberName),
                                child: Container(
                                  width: 62,
                                  height: 62,
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: QrImageView(
                                    data:
                                        'https://vbat.id/membership/verify/$memberId',
                                    version: QrVersions.auto,
                                    backgroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                    eyeStyle: const QrEyeStyle(
                                      eyeShape: QrEyeShape.square,
                                      color: Color(0xFF0A1F40),
                                    ),
                                    dataModuleStyle: const QrDataModuleStyle(
                                      dataModuleShape: QrDataModuleShape.square,
                                      color: Color(0xFF0A1F40),
                                    ),
                                  ),
                                ),
                              )
                            else
                              FilledButton(
                                onPressed: onUpgradePressed ??
                                    () => context.push('/pricelist'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: SirkuitColors.light.badgePromo,
                                  foregroundColor:
                                      SirkuitColors.light.badgeOnPromo,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      SirkuitSpacing.r12,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Aktifkan KTA',
                                  style: SirkuitTypography.labelMd(
                                    SirkuitColors.light.badgeOnPromo,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // Bawah: NO. ANGGOTA & BERLAKU
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'NO. ANGGOTA',
                                  style: SirkuitTypography.labelSm(secondaryText)
                                      .copyWith(
                                        fontSize: 9,
                                        letterSpacing: 1.2,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isPermanent ? memberId : 'VBAT-XXXX-XXXX',
                                  style: SirkuitTypography.titleSm(primaryText)
                                      .copyWith(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 1,
                                      ),
                                ),
                              ],
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  'BERLAKU',
                                  style: SirkuitTypography.labelSm(secondaryText)
                                      .copyWith(
                                        fontSize: 9,
                                        letterSpacing: 1.2,
                                      ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isPermanent ? 'Seumur hidup' : 'Belum aktif',
                                  style: SirkuitTypography.labelLg(primaryText)
                                      .copyWith(fontSize: 13),
                                ),
                              ],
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
          },
        );
      },
    );
  }
}
