import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'offline_vault.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

class OfflinePolicyException implements Exception {
  final String code;
  final String message;

  const OfflinePolicyException(this.code, this.message);

  @override
  String toString() => 'OfflinePolicyException($code): $message';
}

/// Manifest Item Materi Belajar Offline (Legacy compatibility)
class OfflineLessonManifest {
  final String materialId;
  final String title;
  final String courseType; // 'free_class', 'android', 'iphone', 'bundling'
  final String duration;
  final String
  encryptedPayload; // Legacy serialized field; never used for playback.
  final String downloadedAt;
  final String integrityChecksum;
  bool isRevoked;

  OfflineLessonManifest({
    required this.materialId,
    required this.title,
    required this.courseType,
    required this.duration,
    required this.encryptedPayload,
    required this.downloadedAt,
    required this.integrityChecksum,
    this.isRevoked = false,
  });

  Map<String, dynamic> toMap() => {
    'material_id': materialId,
    'title': title,
    'course_type': courseType,
    'duration': duration,
    'encrypted_payload': encryptedPayload,
    'downloaded_at': downloadedAt,
    'integrity_checksum': integrityChecksum,
    'is_revoked': isRevoked,
  };

  factory OfflineLessonManifest.fromMap(Map<String, dynamic> map) {
    return OfflineLessonManifest(
      materialId: map['material_id']?.toString() ?? '',
      title: map['title'] ?? '',
      courseType: (map['course_type'] ?? 'free_class').toString().toLowerCase(),
      duration: map['duration'] ?? '00:00',
      encryptedPayload: map['encrypted_payload'] ?? '',
      downloadedAt: map['downloaded_at'] ?? '',
      integrityChecksum: map['integrity_checksum'] ?? '',
      isRevoked: map['is_revoked'] == true,
    );
  }
}

class OfflinePdfLicense {
  final String licenseId;
  final int userId;
  final String deviceId;
  final int materialId;
  final int? courseId;
  final int contentRevision;
  final String sha256;
  final int sizeBytes;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final String status; // 'active', 'revoked', 'expired'
  final String downloadUrl;
  final String? localFilePath;
  final String title;
  final int pageCount;
  final int lastSequence;
  final DateTime lastVerifiedServerTime;

  const OfflinePdfLicense({
    required this.licenseId,
    required this.userId,
    required this.deviceId,
    required this.materialId,
    this.courseId,
    required this.contentRevision,
    required this.sha256,
    required this.sizeBytes,
    required this.issuedAt,
    required this.expiresAt,
    required this.status,
    required this.downloadUrl,
    this.localFilePath,
    this.title = 'Bacaan tersimpan',
    this.pageCount = 1,
    this.lastSequence = 0,
    required this.lastVerifiedServerTime,
  });

  OfflinePdfLicense copyWith({
    String? status,
    DateTime? expiresAt,
    int? contentRevision,
    String? sha256,
    int? sizeBytes,
    String? localFilePath,
    DateTime? lastVerifiedServerTime,
  }) {
    return OfflinePdfLicense(
      licenseId: licenseId,
      title: title,
      pageCount: pageCount,
      lastSequence: lastSequence,
      userId: userId,
      deviceId: deviceId,
      materialId: materialId,
      courseId: courseId,
      contentRevision: contentRevision ?? this.contentRevision,
      sha256: sha256 ?? this.sha256,
      sizeBytes: sizeBytes ?? this.sizeBytes,
      issuedAt: issuedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      status: status ?? this.status,
      downloadUrl: downloadUrl,
      localFilePath: localFilePath ?? this.localFilePath,
      lastVerifiedServerTime:
          lastVerifiedServerTime ?? this.lastVerifiedServerTime,
    );
  }

  Map<String, dynamic> toMap() => {
    'license_id': licenseId,
    'title': title,
    'page_count': pageCount,
    'last_sequence': lastSequence,
    'user_id': userId,
    'device_id': deviceId,
    'material_id': materialId,
    'course_id': courseId,
    'content_revision': contentRevision,
    'material_revision': contentRevision,
    'source_hash': sha256,
    'sha256': sha256,
    'size_bytes': sizeBytes,
    'issued_at': issuedAt.toIso8601String(),
    'expires_at': expiresAt.toIso8601String(),
    'status': status,
    'download_url': downloadUrl,
    'local_file_path': localFilePath,
    'last_verified_server_time': lastVerifiedServerTime.toIso8601String(),
  };

  factory OfflinePdfLicense.fromServerMap(
    Map<String, dynamic> map, {
    required int fallbackUserId,
    String? localFilePath,
  }) {
    final serverTime =
        DateTime.tryParse(map['server_time']?.toString() ?? '') ??
        DateTime.tryParse(map['issued_at']?.toString() ?? '') ??
        DateTime.now().toUtc();
    return OfflinePdfLicense(
      licenseId: map['license_id']?.toString() ?? '',
      title: map['title'] as String? ?? 'Bacaan tersimpan',
      pageCount: map['page_count'] as int? ?? 1,
      lastSequence: map['last_sequence'] as int? ?? 0,
      userId: map['user_id'] is int
          ? map['user_id'] as int
          : int.tryParse(map['user_id']?.toString() ?? '') ?? fallbackUserId,
      deviceId: map['device_id']?.toString() ?? '',
      materialId: map['material_id'] is int
          ? map['material_id'] as int
          : int.tryParse(map['material_id']?.toString() ?? '') ?? 0,
      courseId: map['course_id'] is int
          ? map['course_id'] as int
          : int.tryParse(map['course_id']?.toString() ?? ''),
      contentRevision:
          (map['material_revision'] ?? map['content_revision']) is int
          ? (map['material_revision'] ?? map['content_revision']) as int
          : int.tryParse(
                  (map['material_revision'] ?? map['content_revision'])
                          ?.toString() ??
                      '',
                ) ??
                1,
      sha256: (map['source_hash'] ?? map['sha256'])?.toString() ?? '',
      sizeBytes: map['size_bytes'] is int
          ? map['size_bytes'] as int
          : int.tryParse(map['size_bytes']?.toString() ?? '') ?? 0,
      issuedAt:
          DateTime.tryParse(map['issued_at']?.toString() ?? '') ?? serverTime,
      expiresAt:
          DateTime.tryParse(map['expires_at']?.toString() ?? '') ??
          serverTime.add(const Duration(days: 7)),
      status: map['status']?.toString() ?? 'active',
      downloadUrl: map['download_url']?.toString() ?? '',
      localFilePath: localFilePath ?? map['local_file_path']?.toString(),
      lastVerifiedServerTime:
          DateTime.tryParse(
            map['last_verified_server_time']?.toString() ?? '',
          ) ??
          serverTime,
    );
  }
}

class OfflineSyncEvent {
  final String licenseId;
  final bool confirmRead;
  final String eventId;
  final int userId;
  final String deviceId;
  final int materialId;
  final int? courseId;
  final int contentRevision;
  final int sequence;
  final int pageNumber;
  final int pageCount;
  final double scrollRatio;
  final int activeSecondsDelta;
  final DateTime occurredAt;
  final String status; // 'queued', 'accepted', 'rejected'
  final String? reasonCode;
  final String? message;

  const OfflineSyncEvent({
    this.licenseId = '',
    this.confirmRead = false,
    required this.eventId,
    required this.userId,
    required this.deviceId,
    required this.materialId,
    this.courseId,
    required this.contentRevision,
    required this.sequence,
    required this.pageNumber,
    required this.pageCount,
    required this.scrollRatio,
    required this.activeSecondsDelta,
    required this.occurredAt,
    this.status = 'queued',
    this.reasonCode,
    this.message,
  });

  OfflineSyncEvent copyWith({
    String? status,
    String? reasonCode,
    String? message,
  }) {
    return OfflineSyncEvent(
      eventId: eventId,
      licenseId: licenseId,
      confirmRead: confirmRead,
      userId: userId,
      deviceId: deviceId,
      materialId: materialId,
      courseId: courseId,
      contentRevision: contentRevision,
      sequence: sequence,
      pageNumber: pageNumber,
      pageCount: pageCount,
      scrollRatio: scrollRatio,
      activeSecondsDelta: activeSecondsDelta,
      occurredAt: occurredAt,
      status: status ?? this.status,
      reasonCode: reasonCode ?? this.reasonCode,
      message: message ?? this.message,
    );
  }

  Map<String, dynamic> toPayload() => {
    'event_id': eventId,
    'material_id': materialId,
    'content_revision': contentRevision,
    'sequence': sequence,
    'page': pageNumber,
    'license_id': licenseId,
    'event_type': 'reading_progress',
    'confirm_read': confirmRead,
    'page_count': pageCount,
    'scroll_ratio': scrollRatio,
    'active_seconds_delta': activeSecondsDelta,
    'occurred_at': occurredAt.toUtc().toIso8601String(),
  };
}

class OfflineSyncResult {
  final int acceptedCount;
  final int rejectedCount;
  final List<OfflineSyncEvent> events;

  const OfflineSyncResult({
    required this.acceptedCount,
    required this.rejectedCount,
    required this.events,
  });
}

/// Offline media requires downloaded bytes and a server-issued license (LMS-27 / K6 / D15).
class OfflineMediaManager {
  static const String _storageKey = 'encrypted_offline_manifests';
  static const String _licensesKey = 'lms_offline_pdf_licenses_v1';
  static const int clockSkewToleranceSeconds = 300; // 5 minutes

  static String currentDeviceId = 'vbat-device-default';

  @visibleForTesting
  static Directory? storageRootOverride;

  @visibleForTesting
  static Dio? dioOverride;

  // Key: "$userId:$deviceId:$materialId"
  static final Map<String, OfflinePdfLicense> _licenses = {};
  static final Map<String, Uint8List> _memoryBytes = {};
  static final List<OfflineSyncEvent> _syncQueue = [];
  static int _epoch = 0;
  static final changes = ValueNotifier<int>(0);
  static int? _offlineOwner;
  static String? _boundTokenHash;
  static DateTime? _lastOpenedAt;
  static int? get offlineOwnerId => _offlineOwner;
  static int? get _owner => SessionManager.userId ?? _offlineOwner;
  static String? _fingerprint(String? token) =>
      token == null ? null : sha256.convert(utf8.encode(token)).toString();
  static void _persist() {
    if (_offlineOwner == null ||
        _boundTokenHash == null ||
        OfflineVault.root == null) {
      return;
    }
    OfflineVault.writeManifest({
      'owner': _offlineOwner,
      'token_hash': _boundTokenHash,
      'origin': SessionManager.apiBaseUrl,
      'last_opened_at': _lastOpenedAt?.toIso8601String(),
      'licenses': _licenses.values.map((l) => l.toMap()).toList(),
      'events': _syncQueue
          .map(
            (e) => {
              ...e.toPayload(),
              'user_id': e.userId,
              'device_id': e.deviceId,
              'course_id': e.courseId,
              'content_revision': e.contentRevision,
              'page_count': e.pageCount,
              'scroll_ratio': e.scrollRatio,
              'active_seconds_delta': e.activeSecondsDelta,
              'status': e.status,
              'reason_code': e.reasonCode,
              'message': e.message,
            },
          )
          .toList(),
    });
  }

  static List<OfflineLessonManifest> get manifests => const [];

  static List<OfflinePdfLicense> get activeLicensesForCurrentUser {
    final uid = _owner;
    if (uid == null) return const [];
    return _licenses.values
        .where((l) => l.userId == uid && l.deviceId == currentDeviceId)
        .toList(growable: false);
  }

  static List<OfflineSyncEvent> get pendingEventsForCurrentUser {
    final uid = _owner;
    if (uid == null) return const [];
    return _syncQueue
        .where(
          (e) =>
              e.userId == uid &&
              e.deviceId == currentDeviceId &&
              e.status == 'queued',
        )
        .toList(growable: false);
  }

  static List<OfflineSyncEvent> get rejectedEventsForCurrentUser {
    final uid = _owner;
    if (uid == null) return const [];
    return _syncQueue
        .where(
          (e) =>
              e.userId == uid &&
              e.deviceId == currentDeviceId &&
              e.status == 'rejected',
        )
        .toList(growable: false);
  }

  static Future<void> init() async {
    final epoch = _epoch;
    try {
      final device = await OfflineVault.init(override: storageRootOverride);
      if (currentDeviceId == 'vbat-device-default') currentDeviceId = device;
      final token =
          SessionManager.currentToken ??
          await OfflineVault.storage.read(key: 'vbat_auth_token');
      if (epoch != _epoch) return;
      final data = OfflineVault.readManifest();
      if (data == null) return;
      if (data['token_hash'] != _fingerprint(token) ||
          token == null ||
          data['origin'] != SessionManager.apiBaseUrl ||
          (SessionManager.userId != null &&
              data['owner'] != SessionManager.userId)) {
        return;
      }
      _offlineOwner = data['owner'] as int;
      _boundTokenHash = data['token_hash'] as String;
      _lastOpenedAt = DateTime.tryParse(
        data['last_opened_at'] as String? ?? '',
      );
      _licenses.clear();
      _syncQueue.clear();
      for (final raw in data['licenses'] as List) {
        final l = OfflinePdfLicense.fromServerMap(
          Map<String, dynamic>.from(raw as Map),
          fallbackUserId: _offlineOwner!,
        );
        if (l.userId == _offlineOwner &&
            l.deviceId == currentDeviceId &&
            l.localFilePath ==
                OfflineVault.file('pdf-${l.materialId}.enc').path) {
          _licenses[_keyFor(l.userId, l.deviceId, l.materialId)] = l;
        }
      }
      for (final raw in data['events'] as List) {
        final m = Map<String, dynamic>.from(raw as Map);
        if (m['user_id'] != _offlineOwner ||
            m['device_id'] != currentDeviceId) {
          continue;
        }
        _syncQueue.add(
          OfflineSyncEvent(
            eventId: m['event_id'],
            userId: m['user_id'],
            deviceId: m['device_id'],
            materialId: m['material_id'],
            contentRevision: m['content_revision'],
            sequence: m['sequence'],
            pageNumber: m['page'],
            pageCount: m['page_count'],
            scrollRatio: (m['scroll_ratio'] as num).toDouble(),
            activeSecondsDelta: m['active_seconds_delta'],
            occurredAt: DateTime.parse(m['occurred_at']),
            licenseId: m['license_id'],
            confirmRead: m['confirm_read'] ?? false,
            status: m['status'],
            reasonCode: m['reason_code'],
            message: m['message'],
          ),
        );
      }
    } catch (_) {
      _offlineOwner = null;
      _licenses.clear();
      _syncQueue.clear();
    }
  }

  static void clearMemory() {
    _epoch++;
    changes.value++;
    _licenses.clear();
    _memoryBytes.clear();
    _syncQueue.clear();
    _offlineOwner = null;
    _boundTokenHash = null;
    _lastOpenedAt = null;
  }

  static Future<void> clearForSession() async {
    clearMemory();
    await OfflineVault.clear();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
    await prefs.remove(_licensesKey);
  }

  static String _keyFor(int userId, String deviceId, int materialId) =>
      '$userId:$deviceId:$materialId';

  static Dio _client() {
    if (dioOverride != null) {
      dioOverride!.options.headers['Authorization'] =
          'Bearer ${SessionManager.currentToken}';
      return dioOverride!;
    }
    final token = SessionManager.currentToken;
    final options = BaseOptions(
      baseUrl: SessionManager.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Accept': 'application/json',
        'X-Request-Id': ApiClient.nextRequestId(),
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      },
    );
    return Dio(options);
  }

  /// Video lessons (especially YouTube) are strictly online-only per K6/D15.
  static Future<bool> downloadLesson({
    required String materialId,
    required String title,
    required String courseType,
    required String videoUrl,
    required String duration,
  }) async => false;

  static void guardMaterialTypeAllowedForOffline(String materialType) {
    if (materialType.trim().toLowerCase() == 'youtube_video') {
      throw const OfflinePolicyException(
        'offline_youtube_not_allowed',
        'Video YouTube hanya dapat diputar secara online.',
      );
    }
    if (materialType.trim().toLowerCase() != 'pdf_document') {
      throw const OfflinePolicyException(
        'offline_material_not_supported',
        'Hanya materi PDF/E-Book berlisensi yang dapat diunduh untuk mode offline.',
      );
    }
  }

  static void guardAssessmentOnlineOnly({required bool isOffline}) {
    if (isOffline) {
      throw const OfflinePolicyException(
        'offline_assessment_not_allowed',
        'Kuis dan tugas akhir wajib dikerjakan secara online.',
      );
    }
  }

  /// Requests an offline license for a PDF material, downloads its bytes,
  /// verifies SHA-256 integrity, and stores the licensed artifact.
  static Future<OfflinePdfLicense> downloadLicensedPdf({
    required int materialId,
    String materialType = 'pdf_document',
    String deviceName = 'VBAT Mobile',
    String platform = 'unknown',
    String title = 'Bacaan tersimpan',
    String appVersion = '1.0.0',
  }) async {
    guardMaterialTypeAllowedForOffline(materialType);
    final uid = SessionManager.userId;
    final token = SessionManager.currentToken;
    if (!SessionManager.isLoggedIn.value ||
        uid == null ||
        token == null ||
        token.isEmpty) {
      throw const OfflinePolicyException(
        'unauthenticated',
        'Sesi login diperlukan untuk mengunduh materi offline.',
      );
    }

    final epoch = _epoch;
    await init();
    if (epoch != _epoch) {
      throw const OfflinePolicyException(
        'session_changed',
        'Sesi akun berubah.',
      );
    }
    final dio = _client();

    Response licenseRes;
    try {
      licenseRes = await dio.post(
        '/lms/materials/$materialId/offline-license',
        data: {
          'request_id': OfflineVault.uuid(),
          'device_id': currentDeviceId,
          'device_name': deviceName,
          'platform': platform,
          'app_version': appVersion,
        },
      );
    } on DioException catch (e) {
      final data = e.response?.data;
      final code = data is Map
          ? (data['error_code']?.toString() ?? 'license_denied')
          : 'license_denied';
      final msg = data is Map
          ? (data['message']?.toString() ??
                'Gagal menerbitkan lisensi offline.')
          : 'Gagal menerbitkan lisensi offline.';
      throw OfflinePolicyException(code, msg);
    }

    final payload = Map<String, dynamic>.from(
      (licenseRes.data is Map && licenseRes.data['data'] is Map)
          ? licenseRes.data['data'] as Map
          : (licenseRes.data as Map? ?? const {}),
    );
    payload['title'] = title;
    final license = OfflinePdfLicense.fromServerMap(
      payload,
      fallbackUserId: uid,
    );

    if (license.licenseId.isEmpty ||
        !RegExp(r'^[a-zA-Z0-9-]+$').hasMatch(license.licenseId) ||
        license.userId != uid ||
        license.deviceId != currentDeviceId ||
        license.materialId != materialId ||
        license.status != 'active' ||
        license.sizeBytes <= 0 ||
        license.sizeBytes > 10 * 1024 * 1024 ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(license.sha256)) {
      throw const OfflinePolicyException(
        'invalid_license',
        'Respons lisensi server tidak lengkap.',
      );
    }

    // Download binary PDF content
    Response<List<int>> downloadRes;
    final cancel = CancelToken();
    try {
      downloadRes = await dio.get<List<int>>(
        '/lms/offline/licenses/${license.licenseId}/file',
        cancelToken: cancel,
        queryParameters: {'device_id': currentDeviceId},
        options: Options(
          responseType: ResponseType.bytes,
          followRedirects: false,
        ),
        onReceiveProgress: (received, total) {
          if (received > license.sizeBytes || total > license.sizeBytes) {
            cancel.cancel('download_too_large');
          }
        },
      );
    } on DioException catch (e) {
      String code = 'download_failed';
      String msg = 'Gagal mengunduh berkas PDF offline.';
      final raw = e.response?.data;
      if (raw is Map) {
        code = raw['error_code']?.toString() ?? code;
        msg = raw['message']?.toString() ?? msg;
      } else if (raw is List<int>) {
        try {
          final decoded = jsonDecode(utf8.decode(raw));
          if (decoded is Map) {
            code = decoded['error_code']?.toString() ?? code;
            msg = decoded['message']?.toString() ?? msg;
          }
        } catch (_) {}
      }
      throw OfflinePolicyException(code, msg);
    }

    final bytes = Uint8List.fromList(downloadRes.data ?? const <int>[]);
    final computedSha256 = sha256.convert(bytes).toString().toLowerCase();
    final headerSha256 = downloadRes.headers
        .value('X-LMS-SHA256')
        ?.toLowerCase();
    final expectedSha256 = license.sha256.toLowerCase();

    if (epoch != _epoch ||
        uid != SessionManager.userId ||
        !SessionManager.isLoggedIn.value) {
      throw const OfflinePolicyException(
        'session_changed',
        'Sesi akun berubah.',
      );
    }
    if (bytes.length != license.sizeBytes ||
        bytes.length < 5 ||
        String.fromCharCodes(bytes.take(5)) != '%PDF-' ||
        computedSha256 != expectedSha256 ||
        (headerSha256 != null &&
            headerSha256.isNotEmpty &&
            computedSha256 != headerSha256)) {
      throw const OfflinePolicyException(
        'checksum_mismatch',
        'Integritas berkas PDF gagal diverifikasi (SHA-256 tidak cocok).',
      );
    }

    final file = OfflineVault.file('pdf-$materialId.enc');
    file.writeAsBytesSync(OfflineVault.encode(bytes), flush: true);
    final savedFilePath = file.path;
    final storedLicense = license.copyWith(localFilePath: savedFilePath);
    final key = _keyFor(uid, currentDeviceId, materialId);
    _licenses[key] = storedLicense;
    for (var i = 0; i < _syncQueue.length; i++) {
      final event = _syncQueue[i];
      if (event.materialId == materialId &&
          event.status == 'queued' &&
          event.contentRevision != storedLicense.contentRevision) {
        _syncQueue[i] = event.copyWith(
          status: 'rejected',
          reasonCode: 'revision_mismatch',
          message: 'Dokumen berubah. Buka dan baca ulang versi terbaru.',
        );
      }
    }
    _memoryBytes[key] = bytes;
    _offlineOwner = uid;
    _boundTokenHash = _fingerprint(SessionManager.currentToken);
    _persist();
    return storedLicense;
  }

  static OfflinePdfLicense? getLicenseForMaterial(int materialId) {
    final uid = _owner;
    if (uid == null) return null;
    return _licenses[_keyFor(uid, currentDeviceId, materialId)];
  }

  /// Validates account, device, revocation, clock rollback, expiry, and SHA-256
  /// before returning the offline PDF bytes.
  static Uint8List openOfflinePdfBytes(
    int materialId, {
    DateTime? now,
    int? expectedUserId,
    String? expectedDeviceId,
  }) {
    if (expectedUserId != null && expectedUserId != _owner) {
      throw const OfflinePolicyException(
        'account_mismatch',
        'Akun tidak sesuai.',
      );
    }
    final uid = expectedUserId ?? _owner;
    final devId = expectedDeviceId ?? currentDeviceId;
    if (uid == null ||
        (_offlineOwner != uid && !SessionManager.isLoggedIn.value)) {
      throw const OfflinePolicyException(
        'unauthenticated',
        'Sesi login diperlukan untuk membuka materi offline.',
      );
    }

    // Check if any license exists for this material under a different account or device first
    final exactKey = _keyFor(uid, devId, materialId);
    OfflinePdfLicense? license = _licenses[exactKey];

    if (license == null) {
      final otherUserLicense = _licenses.values
          .where((l) => l.materialId == materialId && l.userId != uid)
          .firstOrNull;
      if (otherUserLicense != null) {
        throw const OfflinePolicyException(
          'account_mismatch',
          'Berkas offline ini terikat pada akun lain.',
        );
      }

      final otherDeviceLicense = _licenses.values
          .where(
            (l) =>
                l.materialId == materialId &&
                l.userId == uid &&
                l.deviceId != devId,
          )
          .firstOrNull;
      if (otherDeviceLicense != null) {
        throw const OfflinePolicyException(
          'device_mismatch',
          'Lisensi offline tidak berlaku untuk perangkat ini.',
        );
      }

      throw const OfflinePolicyException(
        'license_not_found',
        'Materi belum diunduh untuk mode offline.',
      );
    }

    if (license.userId != uid) {
      throw const OfflinePolicyException(
        'account_mismatch',
        'Berkas offline ini terikat pada akun lain.',
      );
    }

    if (license.deviceId != devId) {
      throw const OfflinePolicyException(
        'device_mismatch',
        'Lisensi offline tidak berlaku untuk perangkat ini.',
      );
    }

    if (license.status != 'active') {
      throw const OfflinePolicyException(
        'license_revoked',
        'Lisensi offline telah dicabut.',
      );
    }

    final checkTime = (now ?? DateTime.now()).toUtc();
    final earliestAllowed = license.lastVerifiedServerTime.toUtc().subtract(
      const Duration(seconds: clockSkewToleranceSeconds),
    );
    if (checkTime.isBefore(earliestAllowed) ||
        (_lastOpenedAt != null &&
            checkTime.isBefore(
              _lastOpenedAt!.subtract(const Duration(seconds: 300)),
            ))) {
      throw const OfflinePolicyException(
        'clock_rollback_detected',
        'Jam perangkat mundur melebihi batas toleransi keamanan (5 menit). Hubungkan ke internet untuk verifikasi ulang.',
      );
    }

    if (!checkTime.isBefore(license.expiresAt.toUtc())) {
      throw const OfflinePolicyException(
        'license_expired',
        'Masa berlaku lisensi offline telah berakhir. Silakan perbarui lisensi saat online.',
      );
    }

    Uint8List? bytes;
    if (license.localFilePath != null) {
      final file = File(license.localFilePath!);
      if (!file.existsSync()) {
        throw const OfflinePolicyException(
          'file_missing',
          'Berkas offline tidak ditemukan di penyimpanan perangkat.',
        );
      }
      try {
        bytes = OfflineVault.decode(file.readAsBytesSync());
      } catch (_) {
        throw const OfflinePolicyException(
          'checksum_mismatch',
          'Berkas offline rusak. Unduh ulang saat online.',
        );
      }
    } else {
      bytes = _memoryBytes[exactKey];
    }

    if (bytes == null || bytes.isEmpty) {
      throw const OfflinePolicyException(
        'file_missing',
        'Berkas offline tidak tersedia.',
      );
    }

    final actualSha = sha256.convert(bytes).toString().toLowerCase();
    if (actualSha != license.sha256.toLowerCase()) {
      throw const OfflinePolicyException(
        'checksum_mismatch',
        'Berkas offline rusak atau telah dimodifikasi.',
      );
    }

    if (_lastOpenedAt == null || checkTime.isAfter(_lastOpenedAt!)) {
      _lastOpenedAt = checkTime;
    }
    _persist();
    return bytes;
  }

  static Future<OfflinePdfLicense> renewPdfLicense(int materialId) async {
    final uid = SessionManager.userId;
    final epoch = _epoch;
    if (!SessionManager.isLoggedIn.value || uid == null) {
      throw const OfflinePolicyException(
        'unauthenticated',
        'Sesi login diperlukan.',
      );
    }
    final key = _keyFor(uid, currentDeviceId, materialId);
    final existing = _licenses[key];
    if (existing == null) {
      throw const OfflinePolicyException(
        'license_not_found',
        'Lisensi offline tidak ditemukan.',
      );
    }

    try {
      final res = await _client().post(
        '/lms/offline/licenses/${existing.licenseId}/renew',
        data: {'device_id': currentDeviceId},
      );
      if (epoch != _epoch ||
          uid != SessionManager.userId ||
          !SessionManager.isLoggedIn.value) {
        throw const OfflinePolicyException(
          'session_changed',
          'Sesi akun berubah.',
        );
      }
      final data = Map<String, dynamic>.from(
        (res.data is Map && res.data['data'] is Map)
            ? res.data['data'] as Map
            : (res.data as Map? ?? const {}),
      );
      data['title'] = existing.title;
      final updated = OfflinePdfLicense.fromServerMap(
        data,
        fallbackUserId: uid,
        localFilePath: existing.localFilePath,
      );
      if (updated.sha256 != existing.sha256 ||
          updated.contentRevision != existing.contentRevision) {
        _removeLocalArtifact(key);
        _persist();
        throw const OfflinePolicyException(
          'revision_mismatch',
          'Dokumen berubah. Unduh ulang.',
        );
      }
      _licenses[key] = updated;
      _persist();
      return updated;
    } on DioException catch (e) {
      final data = e.response?.data;
      final code = data is Map
          ? (data['error_code']?.toString() ?? 'renew_failed')
          : 'renew_failed';
      final msg = data is Map
          ? (data['message']?.toString() ??
                'Gagal memperbarui lisensi offline.')
          : 'Gagal memperbarui lisensi offline.';
      if (code == 'license_revoked' ||
          code == 'entitlement_inactive' ||
          [401, 403, 404, 410].contains(e.response?.statusCode)) {
        _removeLocalArtifact(key);
      }
      throw OfflinePolicyException(code, msg);
    }
  }

  static Future<void> revokePdfLicense(int materialId) async {
    final uid = SessionManager.userId;
    if (uid == null) return;
    final key = _keyFor(uid, currentDeviceId, materialId);
    final existing = _licenses[key];
    _removeLocalArtifact(key);
    if (existing != null) {
      try {
        await _client().post(
          '/lms/offline/licenses/${existing.licenseId}/revoke',
          data: {'reason': 'client_revoked'},
        );
      } catch (_) {}
    }
  }

  static Future<void> revokeDevice(String targetDeviceId) async {
    await _client().post('/lms/offline/devices/$targetDeviceId/revoke');
    final keysToRemove = _licenses.entries
        .where((e) => e.value.deviceId == targetDeviceId)
        .map((e) => e.key)
        .toList();
    for (final key in keysToRemove) {
      _removeLocalArtifact(key);
    }
  }

  static void _removeLocalArtifact(String key) {
    final existing = _licenses.remove(key);
    _memoryBytes.remove(key);
    _persist();
    if (existing?.localFilePath != null) {
      try {
        final f = File(existing!.localFilePath!);
        if (f.existsSync()) {
          f.deleteSync();
        }
      } catch (_) {}
    }
  }

  /// Queues an offline reading progress event for later synchronization.
  static OfflineSyncEvent queueReadingProgress({
    required int materialId,
    required int pageNumber,
    required int pageCount,
    required double scrollRatio,
    required int activeSecondsDelta,
    DateTime? occurredAt,
    int? contentRevision,
    int? sequence,
    String? eventId,
    bool confirmRead = false,
  }) {
    final uid = _owner;
    openOfflinePdfBytes(materialId);
    if (uid == null) {
      throw const OfflinePolicyException(
        'unauthenticated',
        'Tidak ada akun offline.',
      );
    }
    final license = _licenses[_keyFor(uid, currentDeviceId, materialId)];
    if (license == null || license.status != 'active') {
      throw const OfflinePolicyException(
        'license_not_found',
        'Lisensi offline aktif diperlukan untuk mencatat progres offline.',
      );
    }

    final previous = _syncQueue
        .where(
          (e) =>
              e.materialId == materialId &&
              e.licenseId == license.licenseId &&
              e.status != 'rejected',
        )
        .fold<int>(
          license.lastSequence,
          (v, e) => e.sequence > v ? e.sequence : v,
        );
    final seq = sequence ?? previous + 1;
    final event = OfflineSyncEvent(
      eventId: eventId ?? OfflineVault.uuid(),
      userId: uid,
      licenseId: license.licenseId,
      confirmRead: confirmRead,
      deviceId: currentDeviceId,
      materialId: materialId,
      courseId: license.courseId,
      contentRevision: contentRevision ?? license.contentRevision,
      sequence: seq,
      pageNumber: pageNumber,
      pageCount: pageCount,
      scrollRatio: scrollRatio,
      activeSecondsDelta: activeSecondsDelta,
      occurredAt: (occurredAt ?? DateTime.now()).toUtc(),
    );
    _syncQueue.add(event);
    _persist();
    return event;
  }

  /// Synchronizes all queued reading progress events for the current user & device.
  static Future<OfflineSyncResult> syncPendingEvents({
    DateTime? clientTime,
  }) async {
    final uid = SessionManager.userId;
    if (!SessionManager.isLoggedIn.value || uid == null) {
      throw const OfflinePolicyException(
        'unauthenticated',
        'Sesi login diperlukan untuk sinkronisasi progres offline.',
      );
    }

    final epoch = _epoch;
    final queued = _syncQueue
        .where(
          (e) =>
              e.userId == uid &&
              e.deviceId == currentDeviceId &&
              e.status == 'queued',
        )
        .toList();

    if (queued.isEmpty) {
      return const OfflineSyncResult(
        acceptedCount: 0,
        rejectedCount: 0,
        events: [],
      );
    }

    final res = await _client().post(
      '/lms/offline/sync',
      data: {
        'device_id': currentDeviceId,
        'client_time': (clientTime ?? DateTime.now()).toUtc().toIso8601String(),
        'events': queued.take(100).map((e) => e.toPayload()).toList(),
      },
    );

    final data = Map<String, dynamic>.from(
      (res.data is Map && res.data['data'] is Map)
          ? res.data['data'] as Map
          : (res.data as Map? ?? const {}),
    );
    if (epoch != _epoch || uid != SessionManager.userId) {
      throw const OfflinePolicyException(
        'session_changed',
        'Sesi akun berubah.',
      );
    }
    final resultsList = (data['results'] as List? ?? const []);
    final byEventId = <String, Map<String, dynamic>>{};
    for (final raw in resultsList) {
      if (raw is Map && raw['event_id'] != null) {
        byEventId[raw['event_id'].toString()] = Map<String, dynamic>.from(raw);
      }
    }

    int accepted = 0;
    int rejected = 0;
    final updatedEvents = <OfflineSyncEvent>[];

    for (var i = 0; i < _syncQueue.length; i++) {
      final current = _syncQueue[i];
      if (current.userId != uid ||
          current.deviceId != currentDeviceId ||
          current.status != 'queued') {
        continue;
      }
      final serverOutcome = byEventId[current.eventId];
      if (serverOutcome == null) continue;

      final status = serverOutcome['status']?.toString() ?? 'rejected';
      final reasonCode =
          (serverOutcome['reason'] ?? serverOutcome['reason_code'])?.toString();
      final message = serverOutcome['message']?.toString();

      if (status == 'accepted') {
        accepted++;
      } else {
        rejected++;
      }

      final next = current.copyWith(
        status: status,
        reasonCode: reasonCode,
        message: message,
      );
      _syncQueue[i] = next;
      updatedEvents.add(next);
    }

    _persist();
    return OfflineSyncResult(
      acceptedCount: data['accepted_count'] is int
          ? data['accepted_count'] as int
          : accepted,
      rejectedCount: data['rejected_count'] is int
          ? data['rejected_count'] as int
          : rejected,
      events: updatedEvents,
    );
  }

  static Future<void> removeDownloadedPdf(int materialId) async {
    final uid = _owner;
    if (uid == null) return;
    _removeLocalArtifact(_keyFor(uid, currentDeviceId, materialId));
    _persist();
  }

  static Future<void> auditOfflineEntitlements() async {
    await init();
    if (!SessionManager.isLoggedIn.value) return;
    for (final license in activeLicensesForCurrentUser.toList()) {
      await renewPdfLicense(license.materialId);
    }
  }

  static bool canPlayOffline(String materialId) {
    final id = int.tryParse(materialId);
    if (id == null) return false;
    try {
      openOfflinePdfBytes(id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static String? getDecryptedOfflineUrl(String materialId) => null;

  static Future<void> removeLesson(String materialId) async {
    final id = int.tryParse(materialId);
    if (id != null) {
      await revokePdfLicense(id);
    } else {
      await clearForSession();
    }
  }

  static bool isDownloaded(String materialId) {
    final id = int.tryParse(materialId);
    if (id == null) return false;
    return getLicenseForMaterial(id) != null;
  }
}
