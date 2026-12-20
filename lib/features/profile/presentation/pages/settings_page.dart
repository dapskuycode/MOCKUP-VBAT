import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_pool.dart';

class SettingsPage extends StatefulWidget {
  final ApiClient? apiClient;

  const SettingsPage({super.key, this.apiClient});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _selectedTheme = 'Terang';
  bool _notifPengingat = true;
  bool _notifTransaksi = true;
  bool _notifForum = true;
  bool _notifPromo = false;
  VideoAutoplayMode _autoplayVideo = VideoAutoplaySettings.mode.value;

  @override
  void initState() {
    super.initState();
    _syncThemeFromManager();
    ThemeManager.themeModeNotifier.addListener(_syncThemeFromManager);
    VideoAutoplaySettings.mode.addListener(_syncAutoplayMode);
    VideoAutoplaySettings.load();
    _loadNotificationPreferences();
  }

  Future<void> _loadNotificationPreferences() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _notifPengingat = prefs.getBool('vbat_notif_reminder') ?? _notifPengingat;
          _notifTransaksi = prefs.getBool('vbat_notif_transaction') ?? _notifTransaksi;
          _notifForum = prefs.getBool('vbat_notif_forum') ?? _notifForum;
          _notifPromo = prefs.getBool('vbat_notif_promo') ?? _notifPromo;
        });
      }
      final client = widget.apiClient ?? ApiClient(dio: Dio());
      final res = await client.get('/user/notification-preferences');
      final body = res.data is Map ? res.data as Map : const {};
      final data = body['data'];
      if (data is Map && mounted) {
        setState(() {
          _notifPengingat = data['reminder'] == true;
          _notifTransaksi = data['transaction'] == true;
          _notifForum = data['forum'] == true;
          _notifPromo = data['promo'] == true;
        });
      }
    } catch (_) {}
  }

  Future<void> _updateNotifPref(String key, bool value) async {
    setState(() {
      switch (key) {
        case 'reminder':
          _notifPengingat = value;
          break;
        case 'transaction':
          _notifTransaksi = value;
          break;
        case 'forum':
          _notifForum = value;
          break;
        case 'promo':
          _notifPromo = value;
          break;
      }
    });
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('vbat_notif_$key', value);
      final client = widget.apiClient ?? ApiClient(dio: Dio());
      await client.put('/user/notification-preferences', data: {key: value});
    } catch (_) {}
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_syncThemeFromManager);
    VideoAutoplaySettings.mode.removeListener(_syncAutoplayMode);
    super.dispose();
  }

  void _syncAutoplayMode() {
    if (!mounted) return;
    setState(() => _autoplayVideo = VideoAutoplaySettings.mode.value);
  }

  void _syncThemeFromManager() {
    if (!mounted) return;
    setState(() {
      switch (ThemeManager.themeMode) {
        case ThemeMode.dark:
          _selectedTheme = 'Gelap';
          break;
        case ThemeMode.system:
          _selectedTheme = 'Sistem';
          break;
        case ThemeMode.light:
          _selectedTheme = 'Terang';
          break;
      }
    });
  }

  void _onThemeSelected(String title) {
    setState(() => _selectedTheme = title);
    final ThemeMode mode = switch (title) {
      'Gelap' => ThemeMode.dark,
      'Sistem' => ThemeMode.system,
      _ => ThemeMode.light,
    };
    ThemeManager.setTheme(mode);
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tema tampilan diubah ke: $title'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildModalSheetFrame(
    BuildContext ctx,
    SirkuitColors tokens, {
    required EdgeInsetsGeometry padding,
    required Widget child,
  }) {
    final bool isDark = ThemeManager.isDark(ctx);
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: isDark
            ? Border(top: BorderSide(color: tokens.borderDefault))
            : null,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
      ),
      padding: padding,
      child: SafeArea(top: false, child: child),
    );
  }

  void _showAutoplaySheet(SirkuitColors tokens) {
    const options = VideoAutoplayMode.values;
    showModalBottomSheet<void>(
      context: context,
      barrierColor: const Color(0x8C0F141C),
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _buildModalSheetFrame(
          ctx,
          tokens,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.borderDefault,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text(
                'Putar video preview otomatis',
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              const SizedBox(height: SirkuitSpacing.s12),
              for (final opt in options)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    opt.label,
                    style: SirkuitTypography.bodyMd(tokens.textPrimary),
                  ),
                  trailing: _autoplayVideo == opt
                      ? Icon(Icons.check_rounded, color: tokens.textBrand)
                      : null,
                  onTap: () {
                    setState(() => _autoplayVideo = opt);
                    VideoAutoplaySettings.setMode(opt);
                    Navigator.of(ctx).pop();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  void _showLegalSheet(
    SirkuitColors tokens, {
    required String title,
    required String content,
  }) {
    showModalBottomSheet<void>(
      context: context,
      barrierColor: const Color(0x8C0F141C),
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _buildModalSheetFrame(
          ctx,
          tokens,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.borderDefault,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text(title, style: SirkuitTypography.titleMd(tokens.textPrimary)),
              const SizedBox(height: SirkuitSpacing.s12),
              Text(
                content,
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s20),
              SirkuitButton(
                label: 'Tutup',
                variant: SirkuitButtonVariant.secondary,
                onPressed: () => Navigator.of(ctx).pop(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle:
              isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          shape: isDark
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
          titleSpacing: 4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Pengaturan',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
        body: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
          children: [
            SirkuitAdaptiveBody(
              maxWidth: 720,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- 1. TEMA TAMPILAN (`13:1054`) ---
                  Text(
                    'TEMA TAMPILAN',
                    style: SirkuitTypography.labelMd(tokens.textSecondary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Row(
                    children: [
                      _buildThemeOption(
                        tokens,
                        'Terang',
                        Icons.light_mode_rounded,
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      _buildThemeOption(
                        tokens,
                        'Gelap',
                        Icons.dark_mode_rounded,
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      _buildThemeOption(
                        tokens,
                        'Sistem',
                        Icons.brightness_auto_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),

                  // --- 2. NOTIFIKASI (`13:1065`) ---
                  Text(
                    'NOTIFIKASI',
                    style: SirkuitTypography.labelMd(tokens.textSecondary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  _buildCard(
                    tokens,
                    children: [
                      _buildSwitchRow(
                        tokens,
                        title: 'Pengingat belajar harian',
                        subtitle: 'Jaga streak kamu',
                        value: _notifPengingat,
                        onChanged: (v) => _updateNotifPref('reminder', v),
                      ),
                      _buildSwitchRow(
                        tokens,
                        title: 'Transaksi',
                        subtitle: 'Status pembayaran & akses',
                        value: _notifTransaksi,
                        onChanged: (v) => _updateNotifPref('transaction', v),
                      ),
                      _buildSwitchRow(
                        tokens,
                        title: 'Informasi baru',
                        subtitle: 'Lowongan, magang, kelas offline',
                        value: _notifForum,
                        onChanged: (v) => _updateNotifPref('forum', v),
                      ),
                      _buildSwitchRow(
                        tokens,
                        title: 'Promo mitra',
                        subtitle: 'Best Deal & event diskon',
                        value: _notifPromo,
                        onChanged: (v) => _updateNotifPref('promo', v),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),

                  // --- 3. BAHASA (`13:1091`) — ditampilkan hanya jika diaktifkan via app-config ---
                  if (AppConfigStore.isEnabled('language_menu_enabled')) ...[
                    Text(
                      'BAHASA',
                      style: SirkuitTypography.labelMd(tokens.textSecondary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    _buildCard(
                      tokens,
                      children: [
                        _buildLinkRow(
                          tokens,
                          icon: SirkuitIconName.globe,
                          hue: SirkuitIconHue.sky,
                          title: 'Bahasa',
                          trailingText: 'Indonesia',
                          onTap: () => context.push('/language'),
                        ),
                      ],
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                  ],

                  // --- 4. VIDEO (`100:5887`) ---
                  Text(
                    'VIDEO',
                    style: SirkuitTypography.labelMd(tokens.textSecondary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  _buildCard(
                    tokens,
                    children: [
                      _buildLinkRow(
                        tokens,
                        icon: SirkuitIconName.course,
                        hue: SirkuitIconHue.blue,
                        title: 'Putar video preview otomatis',
                        trailingText: _autoplayVideo.label,
                        onTap: () => _showAutoplaySheet(tokens),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),

                  // --- 5. INFORMASI (`13:1099`) ---
                  Text(
                    'INFORMASI',
                    style: SirkuitTypography.labelMd(tokens.textSecondary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  _buildCard(
                    tokens,
                    children: [
                      _buildLinkRow(
                        tokens,
                        icon: SirkuitIconName.headset,
                        hue: SirkuitIconHue.sky,
                        title: 'Hubungi bantuan',
                        onTap: () => context.push('/help-center'),
                      ),
                      _buildLinkRow(
                        tokens,
                        icon: SirkuitIconName.partner,
                        hue: SirkuitIconHue.sky,
                        title: 'Kebijakan privasi',
                        onTap: () => _showLegalSheet(
                          tokens,
                          title: 'Kebijakan privasi',
                          content:
                              'VBAT Ponsel menjaga keamanan data akun, riwayat belajar, serta verifikasi KTA dan sertifikat digital anggota sesuai ketentuan privasi yang berlaku.',
                        ),
                      ),
                      _buildLinkRow(
                        tokens,
                        icon: SirkuitIconName.receipt,
                        hue: SirkuitIconHue.blue,
                        title: 'Syarat & ketentuan',
                        onTap: () => _showLegalSheet(
                          tokens,
                          title: 'Syarat & ketentuan',
                          content:
                              'Materi kursus, e-book, sertifikat, dan akses KTA digital hanya diperuntukkan bagi pemilik akun terdaftar sesuai paket langganan aktif.',
                        ),
                      ),
                      _buildLinkRow(
                        tokens,
                        icon: SirkuitIconName.info,
                        hue: SirkuitIconHue.blue,
                        title: 'Tentang VBAT Ponsel',
                        onTap: () => context.push('/about'),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),

                  Center(
                    child: Text(
                      'VBAT Ponsel v1.0.0',
                      style: SirkuitTypography.bodySm(tokens.textTertiary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThemeOption(
    SirkuitColors tokens,
    String title,
    IconData icon,
  ) {
    final bool selected = _selectedTheme == title;
    return Expanded(
      child: Material(
        color: selected ? tokens.bgBrandSubtle : tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: InkWell(
          onTap: () => _onThemeSelected(title),
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          child: Container(
            padding: const EdgeInsets.all(SirkuitSpacing.s12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              border: Border.all(
                color: selected ? tokens.actionPrimary : tokens.borderDefault,
                width: selected ? 2 : 1,
              ),
            ),
            child: Column(
              children: [
                Icon(
                  icon,
                  size: 24,
                  color: selected ? tokens.textBrand : tokens.textSecondary,
                ),
                const SizedBox(height: 6),
                Text(
                  title,
                  style: SirkuitTypography.labelMd(
                    selected ? tokens.textBrand : tokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(SirkuitColors tokens, {required List<Widget> children}) {
    final bool isDark = ThemeManager.isDark(context);
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: isDark ? Border.all(color: tokens.borderDefault) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(height: 1, thickness: 1, color: tokens.borderDefault),
            children[i],
          ],
        ],
      ),
    );
  }

  Widget _buildSwitchRow(
    SirkuitColors tokens, {
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SirkuitSpacing.s16,
        vertical: SirkuitSpacing.s12,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SirkuitTypography.bodyMd(tokens.textPrimary)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: SirkuitSpacing.s12),
          Switch.adaptive(
            value: value,
            activeThumbColor: tokens.actionOnPrimary,
            activeTrackColor: tokens.actionPrimary,
            inactiveThumbColor: tokens.textTertiary,
            inactiveTrackColor: ThemeManager.isDark(context)
                ? tokens.bgSurfaceRaised
                : null,
            trackOutlineColor: WidgetStateProperty.resolveWith(
              (states) => states.contains(WidgetState.selected)
                  ? Colors.transparent
                  : tokens.borderStrong,
            ),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildLinkRow(
    SirkuitColors tokens, {
    required SirkuitIconName icon,
    required SirkuitIconHue hue,
    required String title,
    String? trailingText,
    required VoidCallback onTap,
  }) {
    return InkWell(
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
                style: SirkuitTypography.bodyMd(tokens.textPrimary),
              ),
            ),
            if (trailingText != null) ...[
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
    );
  }
}
