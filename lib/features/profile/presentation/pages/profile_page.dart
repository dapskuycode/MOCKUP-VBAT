import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/user_photo.dart';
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
  int _videoCount = 0;
  int _courseCount = 0;
  int _certificateCount = 0;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    AppConfigStore.ensureLoaded();
    _loadAccountStats();
  }

  Future<void> _loadAccountStats() async {
    if (!SessionManager.isLoggedIn.value) return;
    try {
      final client = ApiClient(dio: Dio());
      final res = await client.get('/lms/dashboard');
      final data = res.data is Map ? res.data['data'] : null;
      if (data is Map && mounted) {
        final summary = data['summary'] is Map ? data['summary'] as Map : data;
        setState(() {
          _videoCount = (summary['completed_materials'] ??
                  summary['videos_watched'] ??
                  summary['completed_lessons'] ??
                  0) is num
              ? ((summary['completed_materials'] ??
                      summary['videos_watched'] ??
                      summary['completed_lessons'] ??
                      0) as num)
                  .toInt()
              : 0;
          _courseCount = (summary['enrolled_courses'] ??
                  summary['active_courses'] ??
                  summary['courses_count'] ??
                  (data['courses'] is List ? (data['courses'] as List).length : 0)) is num
              ? ((summary['enrolled_courses'] ??
                      summary['active_courses'] ??
                      summary['courses_count'] ??
                      (data['courses'] is List ? (data['courses'] as List).length : 0)) as num)
                  .toInt()
              : 0;
          _certificateCount = (summary['certificates_count'] ??
                  summary['credentials_count'] ??
                  (data['credentials'] is List ? (data['credentials'] as List).length : 0)) is num
              ? ((summary['certificates_count'] ??
                      summary['credentials_count'] ??
                      (data['credentials'] is List ? (data['credentials'] as List).length : 0)) as num)
                  .toInt()
              : 0;
        });
      }
    } catch (_) {}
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

  Future<void> _openVipWhatsApp(String number) async {
    final Uri waUri = Uri.parse('https://wa.me/$number');
    if (!await launchUrl(waUri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuka WhatsApp')),
        );
      }
    }
  }

  Future<void> _logout() async {
    await SessionManager.logout();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Berhasil keluar dari akun.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: SirkuitAdaptiveBody(
              maxWidth: 1120,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- 1. Header Akun (`81:5041` / `83:5049`) ---
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Akun',
                          style: SirkuitTypography.titleLg(
                            tokens.textPrimary,
                          ).copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Pengaturan',
                        onPressed: () => context.push('/settings'),
                        constraints: const BoxConstraints(
                          minWidth: SirkuitSpacing.minTouchTarget,
                          minHeight: SirkuitSpacing.minTouchTarget,
                        ),
                        icon: const SirkuitIcon(
                          SirkuitIconName.gear,
                          size: 24,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),

                  // --- 2. Baris Identitas Pengguna (`12:862` / `83:5052`) ---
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
                              color: tokens.textBrand,
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            clipBehavior: Clip.antiAlias,
                            child: UserPhoto(
                              initials: Text(
                                _initialsFrom(name),
                                style: SirkuitTypography.titleMd(
                                  tokens.bgSurface,
                                ).copyWith(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ValueListenableBuilder<String>(
                              valueListenable: SessionManager.userNameNotifier,
                              builder: (context, name, _) {
                                return Text(
                                  name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SirkuitTypography.titleMd(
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
                                  ).copyWith(fontSize: 13),
                                );
                              },
                            ),
                            ValueListenableBuilder<String>(
                              valueListenable: SessionManager.userEmailNotifier,
                              builder: (context, email, _) {
                                if (email.isEmpty) {
                                  return const SizedBox.shrink();
                                }
                                return Text(
                                  email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: SirkuitTypography.bodySm(
                                    tokens.textTertiary,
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
                          Material(
                            color: tokens.bgMuted,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                SirkuitSpacing.r16,
                              ),
                              side: isDark
                                  ? BorderSide(color: tokens.borderDefault)
                                  : BorderSide.none,
                            ),
                            child: InkWell(
                              onTap: _openEditProfile,
                              borderRadius: BorderRadius.circular(
                                SirkuitSpacing.r16,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                child: Text(
                                  'Ubah',
                                  style: SirkuitTypography.labelLg(
                                    tokens.textBrand,
                                  ).copyWith(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // --- Responsive Split on Tablet (`TB08`), Vertical on Phone (`A1`) ---
                  SirkuitSplitLayout(
                    breakpoint: SirkuitBreakpoints.mediumMax,
                    primaryFlex: 5,
                    secondaryFlex: 5,
                    spacing: SirkuitSpacing.s16,
                    primary: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // --- 3. KTA Digital VBAT (`12:873`) ---
                        KtaDigitalCard(isDark: isDark),
                        const SizedBox(height: SirkuitSpacing.s16),

                        // --- 4. Strip Statistik 4 Kolom (`12:893` / `83:5064`) ---
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                            border: isDark
                                ? Border.all(color: tokens.borderDefault)
                                : null,
                          ),
                          child: ValueListenableBuilder<int>(
                            valueListenable: SessionManager.streakDaysNotifier,
                            builder: (context, streakDays, _) {
                              return Row(
                                children: [
                                  Expanded(
                                    child: _buildStatItem(
                                      '$_videoCount',
                                      'Video',
                                      tokens,
                                      showLeftBorder: false,
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildStatItem(
                                      '$_courseCount',
                                      'Kelas',
                                      tokens,
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildStatItem(
                                      '$_certificateCount',
                                      'Sertifikat',
                                      tokens,
                                    ),
                                  ),
                                  Expanded(
                                    child: _buildStatItem(
                                      '$streakDays 🔥',
                                      'Streak',
                                      tokens,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: SirkuitSpacing.s16),

                        // --- 5. Badge & Pencapaian (`12:906` / `83:5077`) ---
                        GamificationBadgesSection(isDark: isDark),
                      ],
                    ),
                    secondary: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // --- 6. Menu: PEMBELAJARAN (`12:927`) ---
                        _buildMenuSection('PEMBELAJARAN', tokens, [
                          _buildMenuItem(
                            SirkuitIconName.dashboard,
                            SirkuitIconHue.blue,
                            'Kelas & hasil belajar',
                            tokens,
                            onTap: () => context.push('/learning-dashboard'),
                          ),
                          _buildMenuItem(
                            SirkuitIconName.certificate,
                            SirkuitIconHue.green,
                            'Sertifikat',
                            tokens,
                            onTap: () => context.push('/certificate'),
                          ),
                          _buildMenuItem(
                            SirkuitIconName.ebook,
                            SirkuitIconHue.green,
                            'E-book & modul',
                            tokens,
                            onTap: () => context.push('/ebooks'),
                          ),
                          _buildMenuItem(
                            SirkuitIconName.clock,
                            SirkuitIconHue.sky,
                            'Riwayat belajar',
                            tokens,
                            onTap: () => context.push('/learning-history'),
                          ),
                          _buildMenuItem(
                            SirkuitIconName.download,
                            SirkuitIconHue.blue,
                            'Bacaan & video offline',
                            tokens,
                            onTap: () => context.push('/offline-downloads'),
                          ),
                        ]),

                        // --- 7. Menu: AKUN & LANGGANAN (`12:959`) ---
                        ListenableBuilder(
                          listenable: Listenable.merge([
                            SessionManager.isPremium,
                            AppConfigStore.revision,
                          ]),
                          builder: (context, _) {
                            final isPremium = SessionManager.isPremium.value;
                            final vipNumber = AppConfigStore.vipWhatsapp;
                            return _buildMenuSection(
                              'AKUN & LANGGANAN',
                              tokens,
                              [
                                _buildMenuItem(
                                  SirkuitIconName.crown,
                                  SirkuitIconHue.amber,
                                  'Langganan',
                                  tokens,
                                  trailingText:
                                      isPremium ? 'Premium' : 'Free Premium',
                                  onTap: () => context.push('/subscription'),
                                ),
                                _buildMenuItem(
                                  SirkuitIconName.receipt,
                                  SirkuitIconHue.blue,
                                  'Riwayat transaksi',
                                  tokens,
                                  onTap: () =>
                                      context.push('/transaction-history'),
                                ),
                                _buildMenuItem(
                                  SirkuitIconName.heart,
                                  SirkuitIconHue.orange,
                                  'Wishlist toko',
                                  tokens,
                                  onTap: () => context.push('/wishlist'),
                                ),
                                if (isPremium && vipNumber != null)
                                  _buildMenuItem(
                                    SirkuitIconName.chat,
                                    SirkuitIconHue.blue,
                                    'Konsultasi WA Pak Tomi',
                                    tokens,
                                    trailingText: 'Premium',
                                    onTap: () => _openVipWhatsApp(vipNumber),
                                  ),
                              ],
                            );
                          },
                        ),

                        // --- 7B. Panel Superadmin (khusus role super_admin) ---
                        ValueListenableBuilder<String>(
                          valueListenable: SessionManager.userRoleNotifier,
                          builder: (context, role, _) {
                            if (role != 'super_admin') {
                              return const SizedBox.shrink();
                            }
                            return _buildMenuSection(
                              'PANEL SUPERADMIN',
                              tokens,
                              [
                                _buildMenuItem(
                                  SirkuitIconName.users,
                                  SirkuitIconHue.blue,
                                  'Manajemen & Tambah User',
                                  tokens,
                                  trailingText: 'Admin',
                                  onTap: () => context.push('/admin/users'),
                                ),
                                _buildMenuItem(
                                  SirkuitIconName.megaphone,
                                  SirkuitIconHue.orange,
                                  'Buat Postingan Informasi',
                                  tokens,
                                  onTap: () => context.push('/create-thread'),
                                ),
                              ],
                            );
                          },
                        ),

                        // --- 8. Menu: PENGATURAN & LAINNYA (`12:985`) ---
                        _buildMenuSection(
                          'PENGATURAN & LAINNYA',
                          tokens,
                          [
                            _buildMenuItem(
                              SirkuitIconName.gear,
                              SirkuitIconHue.blue,
                              'Pengaturan',
                              tokens,
                              onTap: () => context.push('/settings'),
                            ),
                            _buildMenuItem(
                              SirkuitIconName.headset,
                              SirkuitIconHue.sky,
                              'Bantuan & FAQ',
                              tokens,
                              onTap: () => context.push('/help-center'),
                            ),
                            _buildMenuItem(
                              SirkuitIconName.rocket,
                              SirkuitIconHue.orange,
                              'Tour aplikasi',
                              tokens,
                              onTap: () {
                                SessionManager.currentTabIndex.value = 0;
                                SessionManager.showAppTour.value = true;
                              },
                            ),
                            _buildMenuItem(
                              SirkuitIconName.info,
                              SirkuitIconHue.blue,
                              'Tentang VBAT Ponsel',
                              tokens,
                              onTap: () => context.push('/about'),
                            ),
                            _buildMenuItem(
                              SirkuitIconName.logout,
                              SirkuitIconHue.orange,
                              'Keluar dari akun',
                              tokens,
                              onTap: _logout,
                            ),
                          ],
                          bottomPadding: 0,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatItem(
    String value,
    String label,
    SirkuitColors tokens, {
    bool showLeftBorder = true,
  }) {
    return Container(
      decoration: showLeftBorder
          ? BoxDecoration(
              border: Border(
                left: BorderSide(color: tokens.borderDefault, width: 1),
              ),
            )
          : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: SirkuitTypography.titleMd(tokens.textPrimary),
          ),
          const SizedBox(height: SirkuitSpacing.s2),
          Text(
            label,
            style: SirkuitTypography.bodySm(tokens.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuSection(
    String title,
    SirkuitColors tokens,
    List<Widget> items, {
    double bottomPadding = SirkuitSpacing.s16,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: SirkuitTypography.labelMd(tokens.textSecondary),
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          Container(
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
              border: _isDark ? Border.all(color: tokens.borderDefault) : null,
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (int i = 0; i < items.length; i++) ...[
                  if (i > 0) Divider(height: 1, thickness: 1, color: tokens.borderDefault),
                  items[i],
                ],
              ],
            ),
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
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return Material(
      color: tokens.bgSurface,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s16),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.bodyMd(tokens.textPrimary),
                ),
              ),
              if (trailingText != null && trailingText.isNotEmpty) ...[
                const SizedBox(width: SirkuitSpacing.s8),
                Text(
                  trailingText,
                  style: SirkuitTypography.bodySm(tokens.textTertiary),
                ),
              ],
              const SizedBox(width: SirkuitSpacing.s4),
              Icon(
                Icons.chevron_right_rounded,
                size: 20,
                color: tokens.textTertiary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
