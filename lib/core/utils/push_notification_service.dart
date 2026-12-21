import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/ad_link_handler.dart';
import 'package:vbat_ponsel/core/utils/firebase_push_bridge.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class LmsDeepLinkResolution {
  final bool allowed;
  final String? errorCode;
  final String message;

  /// Where to go, with its ids.
  final String? route;

  const LmsDeepLinkResolution({
    required this.allowed,
    this.errorCode,
    required this.message,
    this.route,
  });
}

/// Item Notifikasi aplikasi (Promo sponsor, transaksi, forum, pengingat belajar, sistem)
class PushNotificationItem {
  static const Set<String> lmsEventTypes = {
    'quiz_grade_published',
    'quiz_grade_revised',
    'assignment_grade_published',
    'assignment_grade_revised',
    'assignment_returned',
    'assignment_deadline_reminder',
  };

  final String id;
  final String title;
  final String body;
  final String? sponsorName;
  final String? targetUrl;
  final String? targetRoute;
  final String? deepLink;
  final String? eventType;
  final int? courseId;
  final int? targetId;
  final String? imageUrl;
  final String
  category; // 'promo', 'transaksi', 'forum', 'pengingat_belajar', 'sistem'
  final DateTime receivedAt;
  bool isRead;

  PushNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    this.sponsorName,
    this.targetUrl,
    this.targetRoute,
    this.deepLink,
    this.eventType,
    this.courseId,
    this.targetId,
    this.imageUrl,
    this.category = 'promo',
    DateTime? receivedAt,
    this.isRead = false,
  }) : receivedAt = receivedAt ?? DateTime.now();

  bool get isLmsNotification =>
      (deepLink != null && deepLink!.startsWith('vbat://lms/')) ||
      (eventType != null && lmsEventTypes.contains(eventType));

  /// The one place this notification leads to; null opens nothing.
  String? get target {
    for (final link in [deepLink, targetRoute, targetUrl]) {
      if (link != null && link.trim().isNotEmpty) return link.trim();
    }
    return null;
  }

  static const Set<String> _lmsPaths = {
    '/assignment',
    '/quiz',
    '/learning-results',
    '/course-syllabus',
  };

  /// Class pages open only after the server confirmed access.
  bool get needsServerCheck =>
      isLmsNotification ||
      _lmsPaths.contains(Uri.tryParse(target ?? '')?.path);

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'body': body,
    'sponsor_name': sponsorName,
    'target_url': targetUrl,
    'target_route': targetRoute,
    'deep_link': deepLink,
    'event_type': eventType,
    'course_id': courseId,
    'target_id': targetId,
    'image_url': imageUrl,
    'category': category,
    'received_at': receivedAt.toIso8601String(),
    'is_read': isRead,
  };

  // The old server sends this bare address when there is no target.
  static final RegExp _oldEmptyTarget = RegExp(r'^https://shopee\.co\.id/?$');

  /// [source] is `user` or `broadcast`: the two lists number their items apart.
  factory PushNotificationItem.fromPayload(
    Map<String, dynamic> data, {
    String? source,
  }) {
    DateTime parsedTime = DateTime.now();
    final timeRaw = data['sent_at'] ?? data['created_at'];
    if (timeRaw != null) {
      try {
        parsedTime = DateTime.parse(timeRaw.toString());
      } catch (_) {}
    }

    final eventType =
        (data['event_type'] ?? data['type'])?.toString().trim().toLowerCase();
    final deepLink = data['deep_link']?.toString();
    final isLms =
        (eventType != null && lmsEventTypes.contains(eventType)) ||
        (deepLink != null && deepLink.startsWith('vbat://lms/'));

    String resolvedCategory =
        (data['category'] ?? (isLms ? 'pengingat_belajar' : 'promo'))
            .toString()
            .toLowerCase();
    if (isLms) {
      resolvedCategory = 'pengingat_belajar';
    }

    final courseId = data['course_id'] is int
        ? data['course_id'] as int
        : int.tryParse(data['course_id']?.toString() ?? '');
    final targetId = data['target_id'] is int
        ? data['target_id'] as int
        : int.tryParse(data['target_id']?.toString() ?? '');

    final rawId =
        data['id']?.toString() ??
        DateTime.now().millisecondsSinceEpoch.toString();
    final targetUrl = (data['target_url'] ?? data['link'])?.toString().trim();

    return PushNotificationItem(
      id: source == null ? rawId : '$source:$rawId',
      title: data['title']?.toString() ?? 'Pemberitahuan VBAT',
      body:
          (data['body'] ??
                  data['message'] ??
                  'Buka aplikasi untuk melihat pembaruan.')
              .toString(),
      sponsorName: isLms
          ? null
          : (data['sponsor_name'] ?? data['sponsor'] ?? 'Sponsor VbatPonsel')
                ?.toString(),
      targetUrl:
          isLms || targetUrl == null || _oldEmptyTarget.hasMatch(targetUrl)
          ? null
          : targetUrl,
      targetRoute: data['target_route']?.toString() ?? (isLms ? deepLink : null),
      deepLink: deepLink,
      eventType: eventType,
      courseId: courseId,
      targetId: targetId,
      imageUrl: (data['image_url'] ?? data['image'])?.toString(),
      category: resolvedCategory,
      receivedAt: parsedTime,
      isRead: data['is_read'] == true || data['read_at'] != null,
    );
  }
}

class PushNotificationService {
  static const String _readStorageKey = 'read_notification_ids';
  static final Set<String> _readIds = {};

  @visibleForTesting
  static Dio? dioOverride;

  static final StreamController<PushNotificationItem>
  _notificationStreamController =
      StreamController<PushNotificationItem>.broadcast();

  static Stream<PushNotificationItem> get onNotificationReceived =>
      _notificationStreamController.stream;

  // CW-09: riwayat notifikasi contoh dihapus. Notifikasi hanya berasal dari
  // server, sehingga aplikasi tidak menampilkan promo atau tautan yang tidak ada.
  static final List<PushNotificationItem> _history = <PushNotificationItem>[];

  static List<PushNotificationItem> get notifications {
    syncHardwareUnlockNotification();
    return List.unmodifiable(_history);
  }

  static int get unreadCount => _history.where((n) => !n.isRead).length;

  /// True after the server accepted this device's real FCM token.
  static bool pushRegistered = false;

  static Dio _client() {
    if (dioOverride != null) return dioOverride!;
    final token = SessionManager.currentToken;
    final options = BaseOptions(
      baseUrl: SessionManager.apiBaseUrl,
      connectTimeout: const Duration(seconds: 4),
      receiveTimeout: const Duration(seconds: 4),
      headers: {
        'Accept': 'application/json',
        'X-Request-Id': ApiClient.nextRequestId(),
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );
    return Dio(options);
  }

  static void clearMemory() {
    pushRegistered = false;
    _history.removeWhere(
      (n) =>
          n.id.startsWith('user:') ||
          n.isLmsNotification ||
          n.id == 'hw-solution-unlocked',
    );
  }

  static void clearAllForTesting() {
    _history.clear();
    _readIds.clear();
  }

  /// Inisialisasi service saat aplikasi dibuka (main.dart)
  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedRead = prefs.getStringList(_readStorageKey) ?? [];
      _readIds.clear();
      _readIds.addAll(savedRead);

      for (final item in _history) {
        if (_readIds.contains(item.id)) {
          item.isRead = true;
        }
      }
    } catch (e) {
      debugPrint('[PushNotificationService] Error loading read state: $e');
    }

    SessionManager.isLoggedIn.removeListener(_registerAfterLogin);
    SessionManager.isLoggedIn.addListener(_registerAfterLogin);
    // Not awaited: fetching a token needs the network and must not delay startup.
    unawaited(
      FirebasePushBridge.init(registerPushToken, fetchNotificationsFromBackend),
    );
    await fetchNotificationsFromBackend();
    syncHardwareUnlockNotification();
  }

  /// Sinkronisasi notifikasi unlock Hardware Solution berdasarkan keputusan akses server
  static void syncHardwareUnlockNotification() {
    if (SessionManager.isHardwareSolutionUnlocked) {
      final bool alreadyExists = _history.any(
        (n) => n.id == 'hw-solution-unlocked',
      );
      if (!alreadyExists) {
        final item = PushNotificationItem(
          id: 'hw-solution-unlocked',
          title: '🎉 Akses Hardware Solution Terbuka!',
          body: 'Akses Hardware Solution telah diverifikasi oleh server.',
          category: 'pengingat_belajar',
          targetRoute: '/hardware-solution',
          receivedAt: DateTime.now(),
          isRead: _readIds.contains('hw-solution-unlocked'),
        );
        _history.insert(0, item);
      }
    }
  }

  /// Tandai notifikasi spesifik telah dibaca dan simpan secara persisten
  static Future<void> markAsRead(String id) async {
    if (_history.isEmpty) return;
    final item = _history.firstWhere(
      (n) => n.id == id,
      orElse: () => _history.first,
    );
    if (item.id == id) {
      if (id.startsWith('user:') && !item.isRead) {
        unawaited(_syncRead('${id.substring('user:'.length)}/read'));
      }
      item.isRead = true;
      _readIds.add(id);
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setStringList(_readStorageKey, _readIds.toList());
      } catch (e) {
        debugPrint('[PushNotificationService] Error saving read state: $e');
      }
    }
  }

  /// Tells the server, without making the user wait for it.
  static Future<void> _syncRead(String path) async {
    if (SessionManager.currentToken == null) return;
    try {
      await _client().post('/user/notifications/$path');
    } catch (e) {
      debugPrint('[PushNotificationService] Read status not synced: $e');
    }
  }

  /// Tandai semua notifikasi telah dibaca
  static Future<void> markAllAsRead() async {
    if (_history.any((n) => !n.isRead && n.id.startsWith('user:'))) {
      unawaited(_syncRead('read-all'));
    }
    for (final item in _history) {
      item.isRead = true;
      _readIds.add(item.id);
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_readStorageKey, _readIds.toList());
    } catch (e) {
      debugPrint('[PushNotificationService] Error saving all read: $e');
    }
  }

  /// Minta izin notifikasi lalu daftarkan perangkat ini. False jika push belum aktif.
  static Future<bool> enablePush() => FirebasePushBridge.registerCurrentToken(
    registerPushToken,
    askPermission: true,
  );

  static void _registerAfterLogin() {
    if (SessionManager.isLoggedIn.value) {
      // The server moves them to the personal inbox; the next fetch brings back the rest.
      _history.removeWhere((n) => n.id.startsWith('broadcast:'));
      unawaited(FirebasePushBridge.registerCurrentToken(registerPushToken));
    }
  }

  /// Registrasi token push perangkat ke backend LMS (LMS-28)
  static Future<bool> registerPushToken(String pushToken) async {
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null) {
      return false;
    }
    try {
      final res = await _client().post(
        '/lms/notifications/push-token',
        data: {
          'device_id': OfflineMediaManager.currentDeviceId,
          'push_token': pushToken,
          'platform': defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
        },
      );
      return pushRegistered = res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Cabut token push perangkat saat logout atau dinonaktifkan (LMS-28)
  static Future<bool> revokePushToken() async {
    if (SessionManager.currentToken == null) return false;
    try {
      final res = await _client().post(
        '/lms/notifications/push-token/revoke',
        data: {'device_id': OfflineMediaManager.currentDeviceId},
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Verifikasi deep-link LMS ke server sebelum membuka layar tujuan (LMS-28 / D14)
  static Future<LmsDeepLinkResolution> resolveLmsDeepLink(
    PushNotificationItem item,
  ) async {
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null ||
        SessionManager.currentToken!.isEmpty) {
      return const LmsDeepLinkResolution(
        allowed: false,
        errorCode: 'unauthenticated',
        message: 'Silakan masuk terlebih dahulu untuk membuka materi belajar.',
      );
    }

    try {
      final res = await _client().post(
        '/lms/notifications/resolve-deep-link',
        data: {'deep_link': item.target ?? ''},
      );
      final data = Map<String, dynamic>.from(
        (res.data is Map && res.data['data'] is Map)
            ? res.data['data'] as Map
            : (res.data as Map? ?? const {}),
      );
      final allowed = data['allowed'] == true;


      return LmsDeepLinkResolution(
        allowed: allowed,
        message: 'Akses terverifikasi.',
        // "route" alone carries no ids.
        route: (data['deep_link'] ?? data['route'])?.toString(),
      );
    } on DioException catch (e) {
      if (e.response == null) {
        return const LmsDeepLinkResolution(
          allowed: false,
          errorCode: 'network_error',
          message: 'Tidak dapat memverifikasi akses LMS saat ini.',
        );
      }
      final raw = e.response?.data;
      final code = raw is Map
          ? (raw['error_code']?.toString() ?? 'access_denied')
          : 'access_denied';
      final msg = raw is Map
          ? (raw['message']?.toString() ??
                'Anda tidak memiliki akses ke halaman LMS ini.')
          : 'Anda tidak memiliki akses ke halaman LMS ini.';
      return LmsDeepLinkResolution(
        allowed: false,
        errorCode: code,
        message: msg,
      );
    } catch (_) {
      return const LmsDeepLinkResolution(
        allowed: false,
        errorCode: 'network_error',
        message: 'Tidak dapat memverifikasi akses LMS saat ini.',
      );
    }
  }

  /// Sinkronisasi notifikasi langsung dari Backend Laravel API
  static Future<void> fetchNotificationsFromBackend() async {
    final dio = _client();
    final version = SessionManager.sessionVersion;

    // 1. Jika pengguna sedang login, ambil inbox notifikasi autentikasi (/user/notifications)
    if (SessionManager.isLoggedIn.value &&
        SessionManager.currentToken != null &&
        SessionManager.currentToken!.isNotEmpty) {
      // The server sends 20 per page; older pages follow, up to 10 pages.
      // Pages that arrived are kept when a later one fails.
      final all = [];
      try {
        for (var page = 1, last = 1; page <= last && page <= 10; page++) {
          final userRes = await dio.get(
            '/user/notifications',
            queryParameters: {'page': page},
          );
          final body = userRes.data;
          if (body is! Map || body['data'] is! List) break;
          all.addAll(body['data'] as List);
          final meta = body['meta'];
          last = meta is Map ? (meta['last_page'] as num?)?.toInt() ?? 1 : 1;
        }
      } catch (e) {
        debugPrint(
          '[PushNotificationService] Notice: fetching user notifications: $e',
        );
      }
      // A reply for the previous account must not reach the next one.
      if (version == SessionManager.sessionVersion && all.isNotEmpty) {
        _mergeNotifications(all, 'user');
      }
    }

    // 2. Ambil broadcast notifikasi umum (/notifications)
    try {
      final res = await dio.get('/notifications');
      if (res.data != null && res.data['data'] is List) {
        _mergeNotifications(res.data['data'] as List, 'broadcast');
      }
    } catch (e) {
      debugPrint(
        '[PushNotificationService] Notice: fetching notifications: $e',
      );
    }
  }

  static void _mergeNotifications(List list, String source) {
    final existing = {for (final item in _history) item.id: item};
    for (final raw in list.reversed) {
      if (raw is! Map) continue;
      final item = PushNotificationItem.fromPayload(
        Map<String, dynamic>.from(raw),
        source: source,
      );
      if (_readIds.contains(item.id)) {
        item.isRead = true;
      }
      final known = existing[item.id];
      if (known == null) {
        _history.insert(0, item);
        existing[item.id] = item;
      } else if (item.isRead) {
        known.isRead = true;
      }
    }
  }

  /// Handler saat pesan FCM masuk di foreground / background
  static void handleIncomingMessage(
    Map<String, dynamic> payload, {
    BuildContext? context,
  }) {
    final item = PushNotificationItem.fromPayload(payload);
    if (_readIds.contains(item.id)) {
      item.isRead = true;
    }
    _history.insert(0, item);
    _notificationStreamController.add(item);

    if (context != null && context.mounted) {
      showForegroundBanner(context, item);
    }
  }

  /// Menampilkan popup / snackbar interaktif saat ada pesan promosi masuk ketika app terbuka
  static void showForegroundBanner(
    BuildContext context,
    PushNotificationItem item,
  ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF1B4F9B),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.campaign_rounded, color: Colors.amber, size: 24),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    item.body,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                  ),
                ],
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'BUKA',
          textColor: Colors.amber,
          onPressed: () => openNotificationTarget(item, context: context),
        ),
      ),
    );
  }

  /// Melakukan deep-link / eksternal redirect saat user menekan notifikasi
  static Future<LmsDeepLinkResolution?> openNotificationTarget(
    PushNotificationItem item, {
    BuildContext? context,
  }) async {
    await markAsRead(item.id);
    final target = item.target;
    if (target == null) return null;
    if (item.needsServerCheck) {
      final resolution = await resolveLmsDeepLink(item);
      if (context == null || !context.mounted) return resolution;
      final route = resolution.route;
      if (resolution.allowed && route != null && route.isNotEmpty) {
        if (GoRouter.maybeOf(context) != null) {
          context.push(route);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Membuka halaman: $route')),
          );
        }
      } else if (!resolution.allowed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resolution.message),
            backgroundColor: ThemeManager.tokens(context).statusDanger,
          ),
        );
      }
      return resolution;
    }
    if (SafeLink.classify(target) == SafeLinkKind.external) {
      await SafeLink.open(null, target);
    } else if (context != null && context.mounted) {
      await AdLinkHandler.open(context, target);
    }
    return null;
  }

  /// Dialog riwayat notifikasi untuk pengguna
  static void showNotificationHistoryDialog(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          builder: (context, scrollController) {
            final notifs = notifications;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(top: 12, bottom: 20),
                    decoration: BoxDecoration(
                      color: tokens.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const SirkuitIcon(SirkuitIconName.bell, size: 22),
                          const SizedBox(width: 8),
                          Text(
                            "Pemberitahuan",
                            style: SirkuitTypography.titleMd(
                              tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.pop(ctx);
                          await markAllAsRead();
                        },
                        child: Text(
                          "Tandai Semua Dibaca",
                          style: SirkuitTypography.labelSm(tokens.textBrand),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: notifs.isEmpty
                        ? Center(
                            child: Text(
                              "Tidak ada notifikasi",
                              style: SirkuitTypography.bodyMd(
                                tokens.textSecondary,
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: notifs.length,
                            itemBuilder: (context, index) {
                              final notif = notifs[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                elevation: 0,
                                color: notif.isRead
                                    ? tokens.bgSurfaceRaised
                                    : tokens.bgBrandSubtle,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  side: BorderSide(color: tokens.borderDefault),
                                ),
                                child: ListTile(
                                  leading: SirkuitIcon(
                                    notif.targetRoute != null
                                        ? SirkuitIconName.bell
                                        : SirkuitIconName.megaphone,
                                    size: 22,
                                  ),
                                  title: Text(
                                    notif.title,
                                    style: SirkuitTypography.labelLg(
                                      tokens.textPrimary,
                                    ).copyWith(fontSize: 13),
                                  ),
                                  subtitle: Text(
                                    notif.body,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: SirkuitTypography.bodySm(
                                      tokens.textSecondary,
                                    ).copyWith(fontSize: 11),
                                  ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    size: 18,
                                    color: tokens.textTertiary,
                                  ),
                                  onTap: () async {
                                    Navigator.pop(ctx);
                                    await openNotificationTarget(
                                      notif,
                                      context: context,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
