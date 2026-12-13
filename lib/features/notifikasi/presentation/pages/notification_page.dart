import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class NotificationPage extends StatefulWidget {
  const NotificationPage({super.key});

  @override
  State<NotificationPage> createState() => _NotificationPageState();
}

class _NotificationPageState extends State<NotificationPage> {
  String _selectedFilter = 'Semua';
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _refreshNotifications();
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
    final filteredItems = _getFilteredNotifications();
    final unreadCount = PushNotificationService.unreadCount;

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Notifikasi',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
        actions: [
          if (unreadCount > 0)
            TextButton(
              onPressed: () async {
                await PushNotificationService.markAllAsRead();
                if (mounted) setState(() {});
              },
              child: Text(
                'Tandai dibaca',
                style: SirkuitTypography.labelMd(tokens.textBrand),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          Container(
            height: 54,
            color: tokens.bgCanvas,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: SirkuitSpacing.s16,
                vertical: SirkuitSpacing.s8,
              ),
              physics: const BouncingScrollPhysics(),
              children: [
                for (final label in const [
                  'Semua',
                  'Transaksi',
                  'Pengingat Belajar',
                  'Informasi',
                  'Promo',
                ]) ...[
                  SirkuitChip(
                    label: label,
                    selected: _selectedFilter == label,
                    onTap: () => setState(() => _selectedFilter = label),
                  ),
                  const SizedBox(width: SirkuitSpacing.s8),
                ],
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refreshNotifications,
              color: tokens.actionPrimary,
              child: _isLoading && filteredItems.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _errorMessage != null && filteredItems.isEmpty
                  ? SirkuitStateView(
                      icon: SirkuitIconName.info,
                      hue: SirkuitIconHue.amber,
                      title: 'Gagal memuat notifikasi',
                      description: _errorMessage!,
                      actionLabel: 'Coba Lagi',
                      onAction: _refreshNotifications,
                    )
                  : filteredItems.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: SirkuitStateView(
                        icon: SirkuitIconName.bell,
                        hue: SirkuitIconHue.blue,
                        title: 'Belum Ada Notifikasi',
                        description:
                            "Tidak ada pembaruan untuk kategori '$_selectedFilter' saat ini.",
                      ),
                    )
                  : ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.all(SirkuitSpacing.s16),
                      itemCount: filteredItems.length,
                      itemBuilder: (context, index) {
                        final notif = filteredItems[index];
                        return SirkuitAdaptiveBody(
                          maxWidth: 720,
                          padding: EdgeInsets.zero,
                          child: _buildNotificationCard(tokens, notif),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
    SirkuitColors tokens,
    PushNotificationItem notif,
  ) {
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
            'transaksi' => SirkuitIconHue.green,
            _ => SirkuitIconHue.blue,
          };
    final String timeStr =
        '${notif.receivedAt.hour.toString().padLeft(2, '0')}:${notif.receivedAt.minute.toString().padLeft(2, '0')}';

    return InkWell(
      onTap: () => _handleNotificationTap(notif),
      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
      child: Container(
        margin: const EdgeInsets.only(bottom: SirkuitSpacing.s12),
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        decoration: BoxDecoration(
          color: isUnread ? tokens.bgBrandSubtle : tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          border: Border.all(
            color: isUnread ? tokens.actionPrimary : tokens.borderDefault,
          ),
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
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          notif.title,
                          style: SirkuitTypography.titleSm(tokens.textPrimary),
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
                  const SizedBox(height: SirkuitSpacing.s4),
                  Text(
                    notif.body,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: SirkuitTypography.bodyMd(tokens.textSecondary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s8),
                  Text(
                    timeStr,
                    style: SirkuitTypography.bodySm(tokens.textTertiary),
                  ),
                ],
              ),
            ),
          ],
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

    if (item.targetUrl != null && item.targetUrl!.isNotEmpty) {
      try {
        final uri = Uri.parse(item.targetUrl!);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      } catch (_) {}
    }
  }
}
