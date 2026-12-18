import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  String _selectedFilter = 'Semua';
  bool _isLoading = false;
  bool _pushEnabled = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _loadPushPreference();
    _refreshNotifications();
  }

  Future<void> _loadPushPreference() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (mounted) {
        setState(() {
          _pushEnabled = prefs.getBool('push_notifications_enabled') ?? false;
        });
      }
    } catch (_) {}
  }

  Future<void> _enablePushNotifications() async {
    String deviceId = 'vbat-mobile-device';
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('push_notifications_enabled', true);
      deviceId = prefs.getString('vbat_device_id') ?? deviceId;
    } catch (_) {}
    await PushNotificationService.registerPushToken(deviceId: deviceId);
    if (!mounted) return;
    setState(() => _pushEnabled = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Notifikasi push diaktifkan untuk pengingat belajar.'),
      ),
    );
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  Future<void> _refreshNotifications() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await PushNotificationService.fetchNotificationsFromBackend();
      PushNotificationService.syncHardwareUnlockNotification();
    } catch (_) {
      _errorMessage = 'Gagal memuat notifikasi terbaru. Silakan coba lagi.';
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<PushNotificationItem> _getFilteredNotifications() {
    final all = PushNotificationService.notifications;
    if (_selectedFilter == 'Semua') return all;
    final String targetCat = switch (_selectedFilter) {
      'Transaksi' => 'transaksi',
      'Informasi' => 'forum',
      'Pengingat Belajar' => 'pengingat_belajar',
      _ => 'promo',
    };
    return all.where((n) => n.category.toLowerCase() == targetCat).toList();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final allNotifications = PushNotificationService.notifications;
    final filteredItems = _getFilteredNotifications();
    final unreadCount = PushNotificationService.unreadCount;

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
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () {
              if (Navigator.of(context).canPop()) {
                Navigator.pop(context);
              } else {
                context.go('/main');
              }
            },
          ),
          titleSpacing: 4,
          title: Text(
            'Notifikasi',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            TextButton(
              onPressed: unreadCount > 0
                  ? () async {
                      await PushNotificationService.markAllAsRead();
                      if (mounted) setState(() {});
                    }
                  : null,
              style: TextButton.styleFrom(
                foregroundColor: tokens.textBrand,
                disabledForegroundColor: tokens.textDisabled,
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s16,
                ),
              ),
              child: Text(
                'Tandai dibaca',
                style: SirkuitTypography.labelMd(
                  unreadCount > 0 ? tokens.textBrand : tokens.textDisabled,
                ),
              ),
            ),
          ],
          bottom: isDark
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: tokens.borderDefault),
                )
              : null,
        ),
        body: SirkuitAdaptiveBody(
          maxWidth: 720,
          padding: EdgeInsets.zero,
          child: RefreshIndicator(
            onRefresh: _refreshNotifications,
            color: tokens.actionPrimary,
            child: _isLoading && filteredItems.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null && filteredItems.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      SirkuitStatePresets.serverError(
                        message: _errorMessage,
                        onRetry: _refreshNotifications,
                      ),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics(),
                    ),
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    children: [
                      if (allNotifications.isNotEmpty) ...[
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: 5,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: SirkuitSpacing.s8),
                            itemBuilder: (context, index) {
                              const labels = [
                                'Semua',
                                'Transaksi',
                                'Pengingat Belajar',
                                'Informasi',
                                'Promo',
                              ];
                              final label = labels[index];
                              return SirkuitChip(
                                label: label,
                                selected: _selectedFilter == label,
                                onTap: () =>
                                    setState(() => _selectedFilter = label),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                      if (!_pushEnabled && filteredItems.isNotEmpty) ...[
                        _buildPushOffBanner(tokens),
                        const SizedBox(height: 10),
                      ],
                      if (filteredItems.isEmpty)
                        _buildEmptyState(tokens)
                      else
                        ...filteredItems.map(
                          (notif) => _buildNotificationCard(
                            tokens,
                            notif,
                            isDark: isDark,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildPushOffBanner(SirkuitColors tokens) {
    return Container(
      padding: const EdgeInsets.all(SirkuitSpacing.s12),
      decoration: BoxDecoration(
        color: tokens.bgPromoSubtle,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.notifications_off_rounded,
            size: 20,
            color: tokens.textWarning,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Aktifkan notifikasi push agar streak tidak terputus',
              style: SirkuitTypography.bodySm(tokens.textPrimary),
            ),
          ),
          const SizedBox(width: SirkuitSpacing.s8),
          GestureDetector(
            onTap: _enablePushNotifications,
            child: Text(
              'Aktifkan',
              style: SirkuitTypography.labelMd(tokens.textBrand),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(SirkuitColors tokens) {
    final String description = _selectedFilter == 'Semua'
        ? 'Info kelas, pembayaran, dan promo mitra akan muncul di sini.'
        : "Tidak ada pembaruan untuk kategori '$_selectedFilter' saat ini.";

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        SirkuitSpacing.s32,
        72,
        SirkuitSpacing.s32,
        SirkuitSpacing.s32,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            children: [
              const SirkuitEmptyIllustration(
                icon: SirkuitIconName.bell,
                hue: SirkuitIconHue.blue,
              ),
              const SizedBox(height: 28),
              Text(
                'Belum ada notifikasi',
                textAlign: TextAlign.center,
                style: SirkuitTypography.titleMd(
                  tokens.textPrimary,
                ).copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: SirkuitSpacing.s12),
              Text(
                description,
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodyMd(
                  tokens.textSecondary,
                ).copyWith(fontSize: 13, height: 18 / 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNotificationCard(
    SirkuitColors tokens,
    PushNotificationItem notif, {
    required bool isDark,
  }) {
    final bool isHardwareUnlock = notif.id == 'hw-solution-unlocked';
    final bool isUnread = !notif.isRead;
    final SirkuitIconName icon = isHardwareUnlock
        ? SirkuitIconName.chip
        : switch (notif.category) {
            'transaksi' => SirkuitIconName.receipt,
            'forum' => SirkuitIconName.megaphone,
            'pengingat_belajar' => SirkuitIconName.flame,
            'promo' => SirkuitIconName.bestdeal,
            _ => SirkuitIconName.bell,
          };
    final SirkuitIconHue hue = isHardwareUnlock
        ? SirkuitIconHue.sky
        : switch (notif.category) {
            'pengingat_belajar' => SirkuitIconHue.orange,
            'promo' => SirkuitIconHue.orange,
            _ => SirkuitIconHue.blue,
          };
    final String timeStr =
        '${notif.receivedAt.hour.toString().padLeft(2, '0')}:${notif.receivedAt.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: isUnread ? tokens.bgBrandSubtle : tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: InkWell(
          onTap: () => _handleNotificationTap(notif),
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          child: Container(
            padding: const EdgeInsets.all(SirkuitSpacing.s12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              border: isDark && !isUnread
                  ? Border.all(color: tokens.borderDefault)
                  : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SirkuitIconTile(
                  icon: icon,
                  hue: hue,
                  size: SirkuitIconTileSize.s40,
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notif.title,
                        style: SirkuitTypography.titleSm(tokens.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        notif.body,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        timeStr,
                        style: SirkuitTypography.bodySm(tokens.textTertiary),
                      ),
                    ],
                  ),
                ),
                if (isUnread)
                  Container(
                    width: 8,
                    height: 8,
                    margin: const EdgeInsets.only(left: SirkuitSpacing.s8),
                    decoration: BoxDecoration(
                      color: tokens.actionPrimary,
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _handleNotificationTap(PushNotificationItem item) async {
    await PushNotificationService.markAsRead(item.id);
    if (mounted) setState(() {});

    if (item.isLmsNotification) {
      final resolution = await PushNotificationService.resolveLmsDeepLink(item);
      if (!mounted) return;
      if (!resolution.allowed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resolution.message),
            backgroundColor: ThemeManager.tokens(context).statusDanger,
          ),
        );
        return;
      }
      final route = resolution.route ?? item.targetRoute;
      if (route != null && route.isNotEmpty) {
        if (GoRouter.maybeOf(context) != null) {
          context.push(route);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Membuka halaman: $route')),
          );
        }
      }
      return;
    }

    if (item.targetRoute != null && item.targetRoute!.isNotEmpty) {
      if (mounted && GoRouter.maybeOf(context) != null) {
        context.push(item.targetRoute!);
      }
      return;
    }

    if (mounted && item.targetUrl != null && item.targetUrl!.isNotEmpty) {
      await SafeLink.open(context, item.targetUrl);
    }
  }
}
