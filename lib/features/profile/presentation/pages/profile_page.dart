import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/profile_bubble_chat.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/profile/presentation/widgets/gamification_badges_section.dart';
import 'package:vbat_ponsel/features/profile/presentation/widgets/kta_digital_card.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _isNotificationEnabled = true;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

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

  Future<void> _openEditProfile() async {
    final updated = await context.push<bool>('/edit-profile');
    if (!mounted) return;
    setState(() {});
    if (updated == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Perubahan berhasil disimpan! (Nama: ${SessionManager.userName})',
          ),
          backgroundColor: _tokens.bgBrand,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(
            SirkuitSpacing.s16,
            SirkuitSpacing.s12,
            SirkuitSpacing.s16,
            SirkuitSpacing.s32,
          ),
          child: SirkuitAdaptiveBody(
            maxWidth: 1120,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- 1. Header Akun (Figma A1 Akun) ---
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Akun',
                        style: SirkuitTypography.titleLg(tokens.textPrimary),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Notifikasi',
                      onPressed: () => context.push('/notification'),
                      constraints: const BoxConstraints(
                        minWidth: SirkuitSpacing.minTouchTarget,
                        minHeight: SirkuitSpacing.minTouchTarget,
                      ),
                      icon: Icon(
                        Icons.notifications_outlined,
                        color: tokens.textBrand,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Pengaturan',
                      onPressed: () => context.push('/settings'),
                      constraints: const BoxConstraints(
                        minWidth: SirkuitSpacing.minTouchTarget,
                        minHeight: SirkuitSpacing.minTouchTarget,
                      ),
                      icon: Icon(
                        Icons.settings_rounded,
                        color: tokens.textBrand,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s12),

                // --- Responsive Split on Tablet (TB08) ---
                SirkuitSplitLayout(
                  breakpoint: SirkuitBreakpoints.mediumMax,
                  primaryFlex: 5,
                  secondaryFlex: 5,
                  primary: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // --- 2. Baris Identitas Pengguna + Tombol Ubah ---
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          ValueListenableBuilder<String>(
                            valueListenable: SessionManager.userNameNotifier,
                            builder: (context, name, _) {
                              return Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: tokens.actionPrimary,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  _initialsFrom(name),
                                  style: SirkuitTypography.titleMd(
                                    tokens.actionOnPrimary,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: SirkuitSpacing.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ValueListenableBuilder<String>(
                                  valueListenable:
                                      SessionManager.userNameNotifier,
                                  builder: (context, name, _) {
                                    return Text(
                                      name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SirkuitTypography.titleSm(
                                        tokens.textPrimary,
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: SirkuitSpacing.s2),
                                ValueListenableBuilder<bool>(
                                  valueListenable:
                                      SessionManager.isProfileCompleteNotifier,
                                  builder: (context, isComplete, _) {
                                    final city = SessionManager.city;
                                    final age = SessionManager.userAge;
                                    final subtitle = isComplete
                                        ? '$city · Usia $age Thn'
                                        : (city != null && age != null
                                              ? '$city · Usia $age Thn (Belum Lengkap)'
                                              : 'Profil belum lengkap');
                                    return Text(
                                      subtitle,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SirkuitTypography.bodySm(
                                        isComplete
                                            ? tokens.textSecondary
                                            : tokens.textWarning,
                                      ),
                                    );
                                  },
                                ),
                                ValueListenableBuilder<String>(
                                  valueListenable:
                                      SessionManager.userEmailNotifier,
                                  builder: (context, email, _) {
                                    if (email.isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    return Text(
                                      email,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: SirkuitTypography.bodySm(
                                        tokens.textSecondary,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: SirkuitSpacing.s8),
                          Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.centerRight,
                            children: [
                              TextButton(
                                onPressed: _openEditProfile,
                                style: TextButton.styleFrom(
                                  backgroundColor: tokens.bgBrandSubtle,
                                  foregroundColor: tokens.textBrand,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: SirkuitSpacing.s16,
                                    vertical: SirkuitSpacing.s8,
                                  ),
                                  minimumSize: const Size(
                                    SirkuitSpacing.minTouchTarget,
                                    36,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(
                                      SirkuitSpacing.rFull,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  'Ubah',
                                  style: SirkuitTypography.labelMd(
                                    tokens.textBrand,
                                  ),
                                ),
                              ),
                              ValueListenableBuilder<bool>(
                                valueListenable:
                                    SessionManager.isProfileCompleteNotifier,
                                builder: (context, isComplete, _) {
                                  return ValueListenableBuilder<bool>(
                                    valueListenable: SessionManager.isLoggedIn,
                                    builder: (context, isLoggedIn, _) {
                                      if (isLoggedIn && !isComplete) {
                                        return Positioned(
                                          right: 76,
                                          child: ProfileBubbleChat(
                                            onTap: _openEditProfile,
                                          ),
                                        );
                                      }
                                      return const SizedBox.shrink();
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),

                      // --- 3. KTA Digital VBAT ---
                      KtaDigitalCard(isDark: _isDark),
                      const SizedBox(height: SirkuitSpacing.s16),

                      // --- 4. Strip Statistik 4 Kolom (Figma A1 Akun) ---
                      Container(
                        padding: const EdgeInsets.symmetric(
                          vertical: SirkuitSpacing.s16,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r16,
                          ),
                          border: Border.all(color: tokens.borderDefault),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: _buildStatItem('42', 'Video', tokens),
                            ),
                            _verticalDivider(tokens),
                            Expanded(
                              child: _buildStatItem('2', 'Kelas', tokens),
                            ),
                            _verticalDivider(tokens),
                            Expanded(
                              child: _buildStatItem('5', 'Sertifikat', tokens),
                            ),
                            _verticalDivider(tokens),
                            Expanded(
                              child: _buildStatItem('78%', 'Progres', tokens),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),

                      // --- 5. Gamifikasi & Badges ---
                      GamificationBadgesSection(isDark: _isDark),
                    ],
                  ),
                  secondary: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [

                  // --- 6. Menu: PEMBELAJARAN ---
                  _buildMenuSection('PEMBELAJARAN', tokens, [
                    _buildMenuItem(
                      SirkuitIconName.dashboard,
                      SirkuitIconHue.blue,
                      'Dashboard Saya',
                      tokens,
                      onTap: () => context.push('/learning-dashboard'),
                    ),
                    _buildMenuItem(
                      SirkuitIconName.certificate,
                      SirkuitIconHue.green,
                      'Sertifikasi',
                      tokens,
                      onTap: () => context.push('/certificate'),
                    ),
                    _buildMenuItem(
                      SirkuitIconName.clock,
                      SirkuitIconHue.sky,
                      'Riwayat Belajar',
                      tokens,
                      onTap: () => context.push('/learning-history'),
                    ),
                    _buildMenuItem(
                      SirkuitIconName.heart,
                      SirkuitIconHue.orange,
                      'Wishlist Toko',
                      tokens,
                      onTap: () => context.push('/wishlist'),
                    ),
                    _buildMenuItem(
                      SirkuitIconName.ebook,
                      SirkuitIconHue.green,
                      'E-Book & Modul Panduan',
                      tokens,
                      showBorder: false,
                      onTap: () => context.push('/ebooks'),
                    ),
                  ]),

                  // --- 7. Menu: AKUN & LANGGANAN ---
                  _buildMenuSection('AKUN & LANGGANAN', tokens, [
                    _buildMenuItem(
                      SirkuitIconName.receipt,
                      SirkuitIconHue.blue,
                      'Riwayat Transaksi',
                      tokens,
                      onTap: () => context.push('/transaction-history'),
                    ),
                    _buildMenuItem(
                      SirkuitIconName.crown,
                      SirkuitIconHue.amber,
                      'Langganan',
                      tokens,
                      showBorder: false,
                      onTap: () => context.push('/subscription'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: SirkuitSpacing.s8,
                              vertical: SirkuitSpacing.s2,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.badgePromo,
                              borderRadius: BorderRadius.circular(
                                SirkuitSpacing.rFull,
                              ),
                            ),
                            child: Text(
                              'PRO',
                              style: SirkuitTypography.labelSm(
                                tokens.badgeOnPromo,
                              ),
                            ),
                          ),
                          const SizedBox(width: SirkuitSpacing.s4),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: tokens.textTertiary,
                          ),
                        ],
                      ),
                    ),
                  ]),

                  // --- 8. Menu: PENGATURAN ---
                  _buildMenuSection('PENGATURAN', tokens, [
                    _buildMenuItem(
                      SirkuitIconName.gear,
                      SirkuitIconHue.blue,
                      'Tema',
                      tokens,
                      trailing: _buildThemeToggle(tokens),
                      onTap: () => context.push('/theme-settings'),
                    ),
                    _buildMenuItem(
                      SirkuitIconName.bell,
                      SirkuitIconHue.blue,
                      'Notifikasi',
                      tokens,
                      trailing: Switch.adaptive(
                        value: _isNotificationEnabled,
                        activeThumbColor: tokens.actionPrimary,
                        onChanged: (val) =>
                            setState(() => _isNotificationEnabled = val),
                      ),
                    ),
                    _buildMenuItem(
                      SirkuitIconName.globe,
                      SirkuitIconHue.sky,
                      'Bahasa',
                      tokens,
                      showBorder: false,
                      onTap: () => context.push('/language'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'ID',
                            style: SirkuitTypography.labelMd(
                              tokens.textSecondary,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            color: tokens.textTertiary,
                          ),
                        ],
                      ),
                    ),
                  ]),

                  // --- 9. Menu: LAINNYA ---
                  _buildMenuSection('LAINNYA', tokens, [
                    _buildMenuItem(
                      SirkuitIconName.info,
                      SirkuitIconHue.blue,
                      'Bantuan & FAQ',
                      tokens,
                      onTap: () => context.push('/help-center'),
                    ),
                    ValueListenableBuilder<bool>(
                      valueListenable: SessionManager.isPremium,
                      builder: (context, isPremium, child) {
                        return _buildMenuItem(
                          SirkuitIconName.headset,
                          SirkuitIconHue.sky,
                          'Dukungan Bantuan (WhatsApp)',
                          tokens,
                          trailing: isPremium
                              ? Icon(
                                  Icons.chevron_right_rounded,
                                  color: tokens.textTertiary,
                                )
                              : Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: SirkuitSpacing.s8,
                                    vertical: SirkuitSpacing.s4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.bgMuted,
                                    borderRadius: BorderRadius.circular(
                                      SirkuitSpacing.r8,
                                    ),
                                  ),
                                  child: Text(
                                    'PREMIUM',
                                    style: SirkuitTypography.labelSm(
                                      tokens.textTertiary,
                                    ),
                                  ),
                                ),
                          onTap: () async {
                            if (!isPremium) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Fitur Dukungan Bantuan Khusus Pengguna Langganan/Premium',
                                  ),
                                ),
                              );
                              return;
                            }
                            final Uri waUri = Uri.parse(
                              'https://wa.me/62811268717',
                            );
                            if (!await launchUrl(
                              waUri,
                              mode: LaunchMode.externalApplication,
                            )) {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Gagal membuka WhatsApp'),
                                  ),
                                );
                              }
                            }
                          },
                        );
                      },
                    ),
                    _buildMenuItem(
                      SirkuitIconName.rocket,
                      SirkuitIconHue.orange,
                      'Tour Aplikasi (Onboarding)',
                      tokens,
                      onTap: () => context.push('/onboarding'),
                    ),
                    _buildMenuItem(
                      SirkuitIconName.phone,
                      SirkuitIconHue.blue,
                      'Tentang VBat Ponsel',
                      tokens,
                      showBorder: false,
                      onTap: () => context.push('/about'),
                    ),
                  ]),

                  // --- 10. Logout ---
                  const SizedBox(height: SirkuitSpacing.s8),
                  Center(
                    child: TextButton.icon(
                      onPressed: () async {
                        await SessionManager.logout();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Berhasil keluar dari akun.'),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        }
                      },
                      style: TextButton.styleFrom(
                        backgroundColor: tokens.statusDanger.withValues(
                          alpha: 0.12,
                        ),
                        foregroundColor: tokens.textDanger,
                        minimumSize: const Size(0, SirkuitSpacing.minTouchTarget),
                        padding: const EdgeInsets.symmetric(
                          horizontal: SirkuitSpacing.s24,
                          vertical: SirkuitSpacing.s12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.rFull,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.logout_rounded, size: 20),
                      label: Text(
                        'Keluar dari Akun',
                        style: SirkuitTypography.labelLg(tokens.textDanger),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            ],
          ),
        ),
      ),
    ),
    );
  }

  Widget _verticalDivider(SirkuitColors tokens) {
    return Container(width: 1, height: 32, color: tokens.borderDefault);
  }

  Widget _buildStatItem(String value, String label, SirkuitColors tokens) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: SirkuitTypography.titleMd(
            tokens.textPrimary,
          ).copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: SirkuitSpacing.s2),
        Text(
          label,
          style: SirkuitTypography.bodySm(tokens.textSecondary),
        ),
      ],
    );
  }

  Widget _buildMenuSection(
    String title,
    SirkuitColors tokens,
    List<Widget> items,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: SirkuitSpacing.s20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(
              left: SirkuitSpacing.s4,
              bottom: SirkuitSpacing.s8,
            ),
            child: Text(
              title,
              style: SirkuitTypography.labelMd(
                tokens.textTertiary,
              ).copyWith(letterSpacing: 0.6),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
              border: Border.all(color: tokens.borderDefault),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(children: items),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(
    SirkuitIconName icon,
    SirkuitIconHue hue,
    String title,
    SirkuitColors tokens, {
    Widget? trailing,
    bool showBorder = true,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap ?? () {},
      child: Container(
        constraints: const BoxConstraints(
          minHeight: SirkuitSpacing.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: SirkuitSpacing.s16,
          vertical: SirkuitSpacing.s12,
        ),
        decoration: BoxDecoration(
          border: showBorder
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
        ),
        child: Row(
          children: [
            SirkuitIconTile(
              icon: icon,
              hue: hue,
              size: SirkuitIconTileSize.s40,
            ),
            const SizedBox(width: SirkuitSpacing.s12),
            Expanded(
              child: Text(
                title,
                style: SirkuitTypography.bodyMd(
                  tokens.textPrimary,
                ).copyWith(fontWeight: FontWeight.w500),
              ),
            ),
            trailing ??
                Icon(Icons.chevron_right_rounded, color: tokens.textTertiary),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeToggle(SirkuitColors tokens) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, currentMode, _) {
        return Container(
          padding: const EdgeInsets.all(SirkuitSpacing.s4),
          decoration: BoxDecoration(
            color: tokens.bgMuted,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
            border: Border.all(color: tokens.borderDefault),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildThemeBtn(
                tokens: tokens,
                icon: Icons.light_mode_rounded,
                isSelected: currentMode == ThemeMode.light,
                onTap: () => ThemeManager.setTheme(ThemeMode.light),
              ),
              _buildThemeBtn(
                tokens: tokens,
                icon: Icons.dark_mode_rounded,
                isSelected: currentMode == ThemeMode.dark,
                onTap: () => ThemeManager.setTheme(ThemeMode.dark),
              ),
              _buildThemeBtn(
                tokens: tokens,
                icon: Icons.settings_suggest_rounded,
                isSelected: currentMode == ThemeMode.system,
                onTap: () => ThemeManager.setTheme(ThemeMode.system),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildThemeBtn({
    required SirkuitColors tokens,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isSelected ? tokens.bgSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Icon(
          icon,
          color: isSelected ? tokens.textBrand : tokens.textTertiary,
          size: 16,
        ),
      ),
    );
  }
}
