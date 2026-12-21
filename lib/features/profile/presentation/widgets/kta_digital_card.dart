import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/user_photo.dart';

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

  String _verificationUrl(String memberId) =>
      '${AppConfigStore.publicWebUrl}/membership/verify/$memberId';

  void _showQrDialog(BuildContext context, String memberId, String memberName) {
    final tokens = ThemeManager.tokens(context);
    final verificationUrl = _verificationUrl(memberId);

    showDialog(
      context: context,
      barrierColor: const Color(0x8C0F141C),
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r24),
          side: ThemeManager.isDark(ctx)
              ? BorderSide(color: tokens.borderDefault)
              : BorderSide.none,
        ),
        backgroundColor: tokens.bgSurface,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 345),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SirkuitSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  'Verifikasi KTA publik',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.titleMd(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  'Pindai untuk memastikan keaslian anggota',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Container(
                  width: 200,
                  height: 200,
                  padding: const EdgeInsets.all(SirkuitSpacing.s12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                    border: Border.all(color: tokens.borderDefault),
                  ),
                  alignment: Alignment.center,
                  child: QrImageView(
                    data: verificationUrl,
                    version: QrVersions.auto,
                    size: 176.0,
                    padding: EdgeInsets.zero,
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
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  memberId,
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  memberName,
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.bodyMd(tokens.textSecondary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                const SirkuitStatusPill(
                  status: SirkuitStatusKind.success,
                  customLabel: 'Aktif seumur hidup',
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                SirkuitButton(
                  label: 'Salin link verifikasi',
                  variant: SirkuitButtonVariant.secondary,
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: verificationUrl));
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Link verifikasi publik berhasil disalin!',
                          style: SirkuitTypography.bodySm(tokens.textOnBrand),
                        ),
                        backgroundColor: tokens.bgBrand,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                SirkuitButton(
                  label: 'Tutup',
                  variant: SirkuitButtonVariant.tertiary,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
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

        return ListenableBuilder(
          listenable: Listenable.merge([
            SessionManager.activeEntitlements,
            SessionManager.membershipNumberNotifier,
            SessionManager.isActiveMember,
            AppConfigStore.revision,
          ]),
          builder: (context, _) {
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
                              mainAxisSize: MainAxisSize.min,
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
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SirkuitTypography.labelMd(primaryText)
                                      .copyWith(
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                      ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'KARTU TANDA ANGGOTA',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SirkuitTypography.labelSm(
                                      primaryText,
                                    ).copyWith(
                                      fontSize: 9,
                                      letterSpacing: 1.4,
                                    ),
                                  ),
                                  Text(
                                    'VBAT Academy · Member',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: SirkuitTypography.bodySm(
                                      secondaryText,
                                    ).copyWith(fontSize: 10),
                                  ),
                                ],
                              ),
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
                              clipBehavior: Clip.antiAlias,
                              child: UserPhoto(
                                initials: Text(
                                  initials,
                                  style: SirkuitTypography.titleMd(
                                    Colors.white,
                                  ).copyWith(fontSize: 19),
                                ),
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
                                    key: ValueKey(_verificationUrl(memberId)),
                                    data: _verificationUrl(memberId),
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'NO. ANGGOTA',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        SirkuitTypography.labelSm(secondaryText)
                                            .copyWith(
                                              fontSize: 9,
                                              letterSpacing: 1.2,
                                            ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isPermanent ? memberId : 'VBAT-XXXX-XXXX',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        SirkuitTypography.titleSm(primaryText)
                                            .copyWith(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: 1,
                                            ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Flexible(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    'BERLAKU',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        SirkuitTypography.labelSm(secondaryText)
                                            .copyWith(
                                              fontSize: 9,
                                              letterSpacing: 1.2,
                                            ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isPermanent ? 'Seumur hidup' : 'Belum aktif',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style:
                                        SirkuitTypography.labelLg(primaryText)
                                            .copyWith(fontSize: 13),
                                  ),
                                ],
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
            );
          },
        );
      },
    );
  }
}
