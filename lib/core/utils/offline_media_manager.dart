import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/offline_vault.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

class OfflinePolicyException implements Exception {
  final String code;
  final String message;

  const OfflinePolicyException(this.code, this.message);

  @override
  String toString() => 'OfflinePolicyException($code): $message';
}

int? _int(Object? v) => v is int ? v : int.tryParse(v?.toString() ?? '');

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

  String? get fileName => localFilePath?.split(RegExp(r'[/\\]')).last;

  OfflinePdfLicense copyWith({
    String? localFilePath,
    int? lastSequence,
    DateTime? lastVerifiedServerTime,
  }) => OfflinePdfLicense(
    licenseId: licenseId,
    userId: userId,
    deviceId: deviceId,
    materialId: materialId,
    courseId: courseId,
    contentRevision: contentRevision,
    sha256: sha256,
    sizeBytes: sizeBytes,
    issuedAt: issuedAt,
    expiresAt: expiresAt,
    status: status,
    downloadUrl: downloadUrl,
    localFilePath: localFilePath ?? this.localFilePath,
    title: title,
    pageCount: pageCount,
    lastSequence: lastSequence ?? this.lastSequence,
    lastVerifiedServerTime:
        lastVerifiedServerTime ?? this.lastVerifiedServerTime,
  );

  Map<String, dynamic> toMap() => {
    'license_id': licenseId,
    'title': title,
    'page_count': pageCount,
    'last_sequence': lastSequence,
    'user_id': userId,
    'device_id': deviceId,
    'material_id': materialId,
    'course_id': courseId,
    'material_revision': contentRevision,
    'source_hash': sha256,
    'size_bytes': sizeBytes,
    'issued_at': issuedAt.toUtc().toIso8601String(),
    'expires_at': expiresAt.toUtc().toIso8601String(),
    'status': status,
    'download_url': downloadUrl,
    'file': fileName,
    'last_verified_server_time': lastVerifiedServerTime
        .toUtc()
        .toIso8601String(),
  };

  /// Reads the server license (`source_hash`, `material_revision`) and the older names.
  factory OfflinePdfLicense.fromServerMap(
    Map<String, dynamic> map, {
    required int fallbackUserId,
    String? localFilePath,
    DateTime? serverTime,
  }) {
    final issued = DateTime.tryParse(map['issued_at']?.toString() ?? '');
    final seen =
        serverTime ??
        DateTime.tryParse(map['last_verified_server_time']?.toString() ?? '') ??
        DateTime.tryParse(map['server_time']?.toString() ?? '') ??
        issued ??
        DateTime.now().toUtc();
    return OfflinePdfLicense(
      licenseId: map['license_id']?.toString() ?? '',
      title: map['title']?.toString() ?? 'Bacaan tersimpan',
      pageCount: _int(map['page_count']) ?? 1,
      lastSequence: _int(map['last_sequence']) ?? 0,
      userId: _int(map['user_id']) ?? fallbackUserId,
      deviceId: map['device_id']?.toString() ?? '',
      materialId: _int(map['material_id']) ?? 0,
      courseId: _int(map['course_id']),
      contentRevision:
          _int(map['material_revision'] ?? map['content_revision']) ?? 1,
      sha256: (map['source_hash'] ?? map['sha256'])?.toString() ?? '',
      sizeBytes: _int(map['size_bytes']) ?? 0,
      issuedAt: issued ?? seen,
      expiresAt:
          DateTime.tryParse(map['expires_at']?.toString() ?? '') ?? seen,
      status: map['status']?.toString() ?? 'active',
      downloadUrl: map['download_url']?.toString() ?? '',
      localFilePath: localFilePath,
      lastVerifiedServerTime: seen,
    );
  }
}

class OfflineSyncEvent {
  final String eventId;
  final String licenseId;
  final bool confirmRead;
  final int userId;
  final String deviceId;
  final int materialId;
  final int contentRevision;
  final int sequence;
  final int pageNumber;
  final int pageCount;

  /// Sent exactly as first stored, so a retry is the same event to the server.
  final String occurredAt;
  final String status; // 'queued', 'accepted', 'rejected'
  final String? reasonCode;
  final String? message;

  const OfflineSyncEvent({
    required this.eventId,
    required this.licenseId,
    this.confirmRead = false,
    required this.userId,
    required this.deviceId,
    required this.materialId,
    required this.contentRevision,
    required this.sequence,
    required this.pageNumber,
    required this.pageCount,
    required this.occurredAt,
    this.status = 'queued',
    this.reasonCode,
    this.message,
  });

  OfflineSyncEvent copyWith({
    String? status,
    String? reasonCode,
    String? message,
  }) => OfflineSyncEvent(
    eventId: eventId,
    licenseId: licenseId,
    confirmRead: confirmRead,
    userId: userId,
    deviceId: deviceId,
    materialId: materialId,
    contentRevision: contentRevision,
    sequence: sequence,
    pageNumber: pageNumber,
    pageCount: pageCount,
    occurredAt: occurredAt,
    status: status ?? this.status,
    reasonCode: reasonCode ?? this.reasonCode,
    message: message ?? this.message,
  );

  /// The fields `POST /lms/offline/sync` validates and hashes.
  Map<String, dynamic> toPayload() => {
    'event_id': eventId,
    'license_id': licenseId,
    'material_id': materialId,
    'sequence': sequence,
    'event_type': 'reading_progress',
    'occurred_at': occurredAt,
    'page': pageNumber,
    'confirm_read': confirmRead,
  };

  Map<String, dynamic> toMap() => {
    ...toPayload(),
    'user_id': userId,
    'device_id': deviceId,
    'material_revision': contentRevision,
    'page_count': pageCount,
    'status': status,
    'reason_code': reasonCode,
    'message': message,
  };

  factory OfflineSyncEvent.fromMap(Map<String, dynamic> m) => OfflineSyncEvent(
    eventId: m['event_id'] as String,
    licenseId: m['license_id'] as String,
    confirmRead: m['confirm_read'] == true,
    userId: m['user_id'] as int,
    deviceId: m['device_id'] as String,
    materialId: m['material_id'] as int,
    contentRevision: m['material_revision'] as int,
    sequence: m['sequence'] as int,
    pageNumber: m['page'] as int,
    pageCount: m['page_count'] as int,
    occurredAt: m['occurred_at'] as String,
    status: m['status'] as String,
    reasonCode: m['reason_code'] as String?,
    message: m['message'] as String?,
  );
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

/// Offline PDFs: server license, encrypted bytes on disk, and a reading-event
/// queue, all bound to one account, its session token and this install.
class OfflineMediaManager {
  static const String _deviceIdKey = 'vbat_device_id';
  static const String _defaultDeviceId = 'vbat-device-default';
  static const int clockSkewToleranceSeconds = 300; // 5 minutes
  static const int maxFileBytes = 10 * 1024 * 1024;

  /// The server's limit for the offline PDFs of one account on one device.
  static const int quotaBytes = 100 * 1024 * 1024;
  static const int _keptRejections = 50;

  static String currentDeviceId = _defaultDeviceId;

  @visibleForTesting
  static Directory? storageRootOverride;

  @visibleForTesting
  static Dio? dioOverride;

  // Key: "$userId:$deviceId:$materialId"
  static final Map<String, OfflinePdfLicense> _licenses = {};
  static final List<OfflineSyncEvent> _syncQueue = [];

  /// Bumped whenever the library or the queue changes.
  static final changes = ValueNotifier<int>(0);
  static int _epoch = 0;
  static int? _offlineOwner;
  static String? _boundTokenHash;

  /// Latest time this vault has seen from the server or the phone; the clock
  /// may not go back before it.
  static DateTime? _seen;
  static Future<OfflineSyncResult>? _syncing;
  static Timer? _retry;

  static int? get _owner => SessionManager.userId ?? _offlineOwner;
  static String _fingerprint(String token) =>
      sha256.convert(utf8.encode(token)).toString();

  static List<OfflinePdfLicense> get activeLicensesForCurrentUser {
    final uid = _owner;
    if (uid == null) return const [];
    return _licenses.values
        .where((l) => l.userId == uid && l.deviceId == currentDeviceId)
        .toList(growable: false);
  }

  static List<OfflineSyncEvent> _events(String status) {
    final uid = _owner;
    if (uid == null) return const [];
    return _syncQueue
        .where(
          (e) =>
              e.userId == uid &&
              e.deviceId == currentDeviceId &&
              e.status == status,
        )
        .toList(growable: false);
  }

  static List<OfflineSyncEvent> get pendingEventsForCurrentUser =>
      _events('queued');

  static List<OfflineSyncEvent> get rejectedEventsForCurrentUser =>
      _events('rejected');

  static void _changed() => changes.value++;

  /// Restores the library of the stored session from disk. It does not log
  /// anyone in: without a verified session only these PDFs can be read.
  static Future<void> init() async {
    final epoch = _epoch;
    await ensureDeviceId();
    try {
      final prefs = await SharedPreferences.getInstance();
      // Earlier versions kept metadata here and never wrote files.
      await prefs.remove('encrypted_offline_manifests');
      await prefs.remove('lms_offline_pdf_licenses_v1');
      await OfflineVault.open(override: storageRootOverride);
    } catch (_) {
      return; // No storage on this platform or in this test.
    }
    try {
      if (!OfflineVault.file(OfflineVault.manifestName).existsSync()) {
        OfflineVault.sweep(const {});
        return;
      }
      final token =
          SessionManager.currentToken ??
          await OfflineVault.storage.read(key: 'vbat_auth_token');
      if (!await OfflineVault.loadKey(create: false)) throw StateError('key');
      if (epoch != _epoch) return;
      final data = OfflineVault.readManifest()!;
      final uid = SessionManager.userId;
      if (token == null ||
          data['token_hash'] != _fingerprint(token) ||
          data['origin'] != SessionManager.apiBaseUrl ||
          (uid != null && data['owner'] != uid)) {
        throw StateError('other_session');
      }
      _load(data);
    } catch (_) {
      // Another account, a changed file, a lost key or an older format.
      await clearForSession();
    }
  }

  static void _load(Map<String, dynamic> data) {
    _offlineOwner = data['owner'] as int;
    _boundTokenHash = data['token_hash'] as String;
    _seen = DateTime.tryParse(data['seen']?.toString() ?? '');
    _licenses.clear();
    _syncQueue.clear();
    for (final raw in data['licenses'] as List) {
      final map = Map<String, dynamic>.from(raw as Map);
      final name = map['file']?.toString();
      if (name == null || !OfflineVault.file(name).existsSync()) continue;
      final l = OfflinePdfLicense.fromServerMap(
        map,
        fallbackUserId: _offlineOwner!,
        localFilePath: OfflineVault.file(name).path,
      );
      if (l.userId == _offlineOwner && l.deviceId == currentDeviceId) {
        _licenses[_keyFor(l.userId, l.deviceId, l.materialId)] = l;
      }
    }
    for (final raw in data['events'] as List) {
      final e = OfflineSyncEvent.fromMap(Map<String, dynamic>.from(raw));
      if (e.userId == _offlineOwner && e.deviceId == currentDeviceId) {
        _syncQueue.add(e);
      }
    }
    OfflineVault.sweep({
      OfflineVault.manifestName,
      for (final l in _licenses.values) l.fileName!,
    });
    _changed();
  }

  /// After a sign-in. The same account keeps its library and unsent reading
  /// under the new token. Another account's licenses are freed with the token
  /// they were bound to, where it still works, and its data is deleted. Then
  /// licenses the server still counts for this device but the phone lost
  /// (after a 401, for example) are freed too.
  static Future<void> adoptSession({String? previousToken}) async {
    final uid = SessionManager.userId;
    final token = SessionManager.currentToken;
    if (uid == null || token == null) return;
    clearMemory();
    final epoch = _epoch;
    Map<String, dynamic>? data;
    try {
      await OfflineVault.open(override: storageRootOverride);
      if (await OfflineVault.loadKey(create: false)) {
        data = OfflineVault.readManifest();
      }
    } catch (_) {}
    if (epoch != _epoch) return;
    if (data != null &&
        data['owner'] == uid &&
        data['origin'] == SessionManager.apiBaseUrl) {
      try {
        _load(data);
        _boundTokenHash = _fingerprint(token);
        _persist();
      } catch (_) {
        await clearForSession();
      }
    } else {
      if (data != null &&
          previousToken != null &&
          data['token_hash'] == _fingerprint(previousToken)) {
        await _revokeIds(
          [
            for (final l in data['licenses'] as List)
              (l as Map)['license_id'].toString(),
          ],
          'account_switch',
          previousToken,
        );
      }
      await clearForSession();
    }
    // Not awaited: a slow server must not hold the sign-in.
    unawaited(reconcileWithServer());
    unawaited(syncWhenOnline());
  }

  /// Frees the licenses the server counts for this device that the phone no
  /// longer has, so they stop filling the quota, and deletes the copies the
  /// server revoked.
  /// An answer that arrives after the session changed is dropped.
  static Future<void> reconcileWithServer() async {
    final token = SessionManager.currentToken;
    if (!SessionManager.isLoggedIn.value || token == null) return;
    final epoch = _epoch;
    try {
      final res = await _client().get(
        '/lms/offline/licenses',
        queryParameters: {'device_id': currentDeviceId},
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (epoch != _epoch || SessionManager.currentToken != token) return;
      _see(_serverDate(res));
      _persistQuietly();
      final kept = {
        for (final l in activeLicensesForCurrentUser) l.licenseId,
      };
      final rows = _data(res.data)['licenses'];
      // An admin or device revoke ends the copy here too, not at its expiry.
      final revoked = {
        if (rows is List)
          for (final r in rows.whereType<Map>())
            if (r['status'] == 'revoked') r['license_id'],
      };
      for (final e in _licenses.entries.toList()) {
        if (revoked.contains(e.value.licenseId)) _remove(e.key);
      }
      await _revokeIds(
        [
          if (rows is List)
            for (final r in rows.whereType<Map>())
              if (r['status'] == 'active' &&
                  r['device_id'] == currentDeviceId &&
                  !kept.contains(r['license_id']) &&
                  !_downloading.contains(_int(r['material_id'])))
                r['license_id'].toString(),
        ],
        'client_missing',
        token,
      );
    } catch (_) {}
  }

  /// The server keeps one push token and one license slot per device, so every install needs its own id.
  static Future<String>? _deviceIdLoad;

  /// The id of this install, loaded once; callers that start together share
  /// one load, so two ids are never made.
  static Future<String> ensureDeviceId() async {
    if (currentDeviceId != _defaultDeviceId) return currentDeviceId;
    return _deviceIdLoad ??= _loadDeviceId().then((id) {
      currentDeviceId = id;
      return id;
    }).whenComplete(() => _deviceIdLoad = null);
  }

  /// It lives in its own file, which Android backup skips
  /// (res/xml/backup_rules.xml), so a restored phone gets a new id.
  static Future<String> _loadDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    File? file;
    try {
      final dir =
          storageRootOverride?.parent ?? await getApplicationSupportDirectory();
      file = File('${dir.path}/$_deviceIdKey');
      final stored = file.existsSync() ? file.readAsStringSync().trim() : '';
      if (stored.isNotEmpty) return stored;
    } catch (_) {
      file = null; // No file storage here; the preferences keep it.
    }
    final random = Random.secure();
    // Earlier versions kept it in the preferences, which backup copies.
    final id =
        prefs.getString(_deviceIdKey) ??
        'vbat-${List.generate(16, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
    try {
      file!.parent.createSync(recursive: true);
      file.writeAsStringSync(id, flush: true);
      await prefs.remove(_deviceIdKey);
    } catch (_) {
      await prefs.setString(_deviceIdKey, id);
    }
    return id;
  }

  /// Forgets the library in memory only; [init] reads it again from disk.
  static void clearMemory() {
    _epoch++;
    _retry?.cancel();
    _licenses.clear();
    _syncQueue.clear();
    _offlineOwner = null;
    _boundTokenHash = null;
    _seen = null;
    _changed();
  }

  /// Logout, another account or a refused session: files, manifest and key go.
  static Future<void> clearForSession() async {
    clearMemory();
    try {
      await OfflineVault.open(override: storageRootOverride);
    } catch (_) {}
    try {
      await OfflineVault.clear();
    } catch (_) {}
  }

  static void _persist() {
    if (_offlineOwner == null || _boundTokenHash == null) return;
    OfflineVault.writeManifest({
      'owner': _offlineOwner,
      'token_hash': _boundTokenHash,
      'origin': SessionManager.apiBaseUrl,
      'seen': _seen?.toIso8601String(),
      'licenses': _licenses.values.map((l) => l.toMap()).toList(),
      'events': _syncQueue.map((e) => e.toMap()).toList(),
    });
  }

  /// Server time moves the latest time forward, and also back when a phone
  /// clock that ran ahead pushed it past the tolerance: the server decides.
  static void _see(DateTime? time) {
    if (time == null) return;
    if (_seen == null ||
        time.isAfter(_seen!) ||
        _seen!.difference(time).inSeconds > clockSkewToleranceSeconds) {
      _seen = time.toUtc();
    }
  }

  static String _keyFor(int userId, String deviceId, int materialId) =>
      '$userId:$deviceId:$materialId';

  static Dio _client() {
    final token = SessionManager.currentToken;
    final dio =
        dioOverride ??
        Dio(
          BaseOptions(
            baseUrl: SessionManager.apiBaseUrl,
            connectTimeout: const Duration(seconds: 10),
            receiveTimeout: const Duration(seconds: 30),
          ),
        );
    dio.options.headers.addAll({
      'Accept': 'application/json',
      'X-Request-Id': ApiClient.nextRequestId(),
      'Authorization': 'Bearer $token',
    });
    return dio;
  }

  /// Turns a failed request into a message; a 401 ends the session, which
  /// also deletes this library.
  static OfflinePolicyException _failure(DioException e, String fallback) {
    final response = e.response;
    if (response == null) {
      return const OfflinePolicyException(
        'network',
        'Tidak dapat terhubung ke server. Periksa koneksi internet lalu coba lagi.',
      );
    }
    if (response.statusCode == 401) {
      SessionManager.endRefusedSession(
        e.requestOptions.headers['Authorization'],
      );
      return const OfflinePolicyException(
        'unauthenticated',
        'Sesi berakhir. Silakan masuk kembali.',
      );
    }
    Object? data = response.data;
    if (data is List<int>) {
      try {
        data = jsonDecode(utf8.decode(data));
      } catch (_) {}
    }
    final map = data is Map ? data : const {};
    return OfflinePolicyException(
      map['error_code']?.toString() ?? 'http_${response.statusCode}',
      map['message']?.toString() ?? fallback,
    );
  }

  static OfflinePolicyException _storageFailure(FileSystemException e) {
    // ENOSPC on Android/iOS, ERROR_DISK_FULL and ERROR_HANDLE_DISK_FULL on Windows.
    final full = const {28, 112, 39}.contains(e.osError?.errorCode);
    return OfflinePolicyException(
      full ? 'storage_full' : 'storage_failed',
      full
          ? 'Penyimpanan perangkat penuh. Kosongkan ruang lalu coba lagi.'
          : 'Berkas tidak dapat disimpan di perangkat. Coba lagi.',
    );
  }

  static DateTime? _serverDate(Response response) {
    final header = response.headers.value('date');
    if (header == null) return null;
    try {
      return HttpDate.parse(header);
    } catch (_) {
      return null;
    }
  }

  static Map<String, dynamic> _data(Object? body) => Map<String, dynamic>.from(
    (body is Map && body['data'] is Map) ? body['data'] as Map : const {},
  );

  static String get _platform {
    if (kIsWeb) return 'web';
    if (Platform.isAndroid) return 'android';
    if (Platform.isIOS) return 'ios';
    if (Platform.isMacOS) return 'macos';
    return 'unknown';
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

  static const _sessionChanged = OfflinePolicyException(
    'session_changed',
    'Sesi akun berubah.',
  );

  /// Asks the server for a license, downloads the PDF, checks it and stores it
  /// encrypted. Also renews an existing download.
  static Future<OfflinePdfLicense> downloadLicensedPdf({
    required int materialId,
    String materialType = 'pdf_document',
    String title = 'Bacaan tersimpan',
    String deviceName = 'VBAT Mobile',
    String appVersion = '1.0.0',
  }) async {
    _downloading.add(materialId);
    try {
      return await _download(
        materialId: materialId,
        materialType: materialType,
        title: title,
        deviceName: deviceName,
        appVersion: appVersion,
      );
    } finally {
      _downloading.remove(materialId);
    }
  }

  /// Materials being downloaded now; their new license is not stored yet.
  static final _downloading = <int>{};

  static Future<OfflinePdfLicense> _download({
    required int materialId,
    required String materialType,
    required String title,
    required String deviceName,
    required String appVersion,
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
    if (OfflineVault.root == null || _offlineOwner == null) await init();
    if (_offlineOwner != null && _offlineOwner != uid) await clearForSession();
    final epoch = _epoch;
    final key = _keyFor(uid, currentDeviceId, materialId);
    final previous = _licenses[key];
    final dio = _client();

    Response licenseRes;
    try {
      licenseRes = await dio.post(
        '/lms/materials/$materialId/offline-license',
        data: {
          'request_id': OfflineVault.uuid(),
          'device_id': currentDeviceId,
          'device_name': deviceName,
          'platform': _platform,
          'app_version': appVersion,
        },
      );
    } on DioException catch (e) {
      final failure = _failure(e, 'Gagal menerbitkan lisensi offline.');
      // Access ended or the device was removed: the old copy may not stay.
      if (epoch == _epoch &&
          previous != null &&
          const {403, 404, 410}.contains(e.response?.statusCode)) {
        _remove(key);
      }
      throw failure;
    }
    if (epoch != _epoch) throw _sessionChanged;

    final payload = _data(licenseRes.data)..['title'] = title;
    final serverTime =
        _serverDate(licenseRes) ??
        DateTime.tryParse(payload['server_time']?.toString() ?? '');
    final license = OfflinePdfLicense.fromServerMap(
      payload,
      fallbackUserId: uid,
      serverTime: serverTime,
    );
    if (license.licenseId.isEmpty ||
        !RegExp(r'^[a-zA-Z0-9-]+$').hasMatch(license.licenseId) ||
        license.userId != uid ||
        license.deviceId != currentDeviceId ||
        license.materialId != materialId ||
        license.status != 'active' ||
        license.sizeBytes <= 0 ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(license.sha256)) {
      throw const OfflinePolicyException(
        'invalid_license',
        'Respons lisensi server tidak lengkap.',
      );
    }
    if (license.sizeBytes > maxFileBytes) {
      // Frees the server quota the license just took.
      unawaited(
        dio
            .post(
              '/lms/offline/licenses/${license.licenseId}/revoke',
              data: {'reason': 'client_file_too_large'},
            )
            .then((_) {}, onError: (_) {}),
      );
      throw const OfflinePolicyException(
        'file_too_large',
        'Berkas PDF lebih dari 10 MB sehingga tidak dapat disimpan offline. Baca secara online.',
      );
    }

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
      if (CancelToken.isCancel(e)) {
        throw const OfflinePolicyException(
          'checksum_mismatch',
          'Ukuran berkas PDF tidak sesuai lisensi.',
        );
      }
      throw _failure(e, 'Gagal mengunduh berkas PDF offline.');
    }

    final bytes = Uint8List.fromList(downloadRes.data ?? const <int>[]);
    final computed = sha256.convert(bytes).toString();
    final header = downloadRes.headers.value('X-LMS-SHA256')?.toLowerCase();
    if (epoch != _epoch ||
        uid != SessionManager.userId ||
        !SessionManager.isLoggedIn.value) {
      throw _sessionChanged;
    }
    if (bytes.length != license.sizeBytes ||
        bytes.length < 5 ||
        String.fromCharCodes(bytes.take(5)) != '%PDF-' ||
        computed != license.sha256.toLowerCase() ||
        (header != null && header.isNotEmpty && computed != header)) {
      throw const OfflinePolicyException(
        'checksum_mismatch',
        'Integritas berkas PDF gagal diverifikasi (SHA-256 tidak cocok).',
      );
    }

    // A new name per download: a crash before the manifest is written leaves
    // the previous copy and its manifest entry intact.
    final name = 'pdf-$materialId-${OfflineVault.uuid().substring(0, 8)}.enc';
    final previousOwner = _offlineOwner;
    final previousHash = _boundTokenHash;
    final previousSeen = _seen;
    try {
      await OfflineVault.loadKey(create: true);
      if (epoch != _epoch) throw _sessionChanged;
      OfflineVault.write(name, bytes);
      final stored = license.copyWith(
        localFilePath: OfflineVault.file(name).path,
        lastSequence: max(license.lastSequence, previous?.lastSequence ?? 0),
      );
      _licenses[key] = stored;
      _offlineOwner = uid;
      _boundTokenHash = _fingerprint(token);
      _see(serverTime);
      _persist();
    } on FileSystemException catch (e) {
      _restore(key, previous, previousOwner, previousHash, previousSeen, name);
      throw _storageFailure(e);
    } catch (e) {
      _restore(key, previous, previousOwner, previousHash, previousSeen, name);
      if (e is OfflinePolicyException) rethrow;
      throw const OfflinePolicyException(
        'storage_failed',
        'Berkas tidak dapat disimpan di perangkat. Coba lagi.',
      );
    }
    if (previous?.fileName != null) _deleteFile(previous!.fileName!);
    for (var i = 0; i < _syncQueue.length; i++) {
      final event = _syncQueue[i];
      if (event.materialId == materialId &&
          event.status == 'queued' &&
          event.contentRevision != license.contentRevision) {
        _syncQueue[i] = event.copyWith(
          status: 'rejected',
          reasonCode: 'revision_mismatch',
          message: 'Dokumen berubah. Buka dan baca ulang versi terbaru.',
        );
      }
    }
    _persistQuietly();
    _changed();
    return _licenses[key]!;
  }

  static void _restore(
    String key,
    OfflinePdfLicense? previous,
    int? owner,
    String? tokenHash,
    DateTime? seen,
    String name,
  ) {
    if (previous == null) {
      _licenses.remove(key);
    } else {
      _licenses[key] = previous;
    }
    _offlineOwner = owner;
    _boundTokenHash = tokenHash;
    _seen = seen;
    _deleteFile(name);
  }

  static void _deleteFile(String name) {
    try {
      final f = OfflineVault.file(name);
      if (f.existsSync()) f.deleteSync();
    } catch (_) {}
  }

  /// Memory stays ahead when the disk is full; the next write catches up.
  static void _persistQuietly() {
    try {
      _persist();
    } catch (_) {}
  }

  static void _remove(String key) {
    final existing = _licenses.remove(key);
    _persistQuietly();
    if (existing?.fileName != null) _deleteFile(existing!.fileName!);
    _changed();
  }

  static OfflinePdfLicense? getLicenseForMaterial(int materialId) {
    final uid = _owner;
    if (uid == null) return null;
    return _licenses[_keyFor(uid, currentDeviceId, materialId)];
  }

  /// Decrypts and verifies the PDF after [checkLicense]. Works without a
  /// verified session when the stored one owns the library.
  static Uint8List openOfflinePdfBytes(
    int materialId, {
    DateTime? now,
    int? expectedUserId,
    String? expectedDeviceId,
  }) {
    final license = checkLicense(
      materialId,
      now: now,
      expectedUserId: expectedUserId,
      expectedDeviceId: expectedDeviceId,
    );
    final file = license.fileName;
    if (file == null || !OfflineVault.file(file).existsSync()) {
      throw const OfflinePolicyException(
        'file_missing',
        'Berkas offline tidak ditemukan di penyimpanan perangkat.',
      );
    }
    Uint8List bytes;
    try {
      bytes = OfflineVault.read(file);
    } catch (_) {
      bytes = Uint8List(0);
    }
    if (sha256.convert(bytes).toString() != license.sha256.toLowerCase()) {
      throw const OfflinePolicyException(
        'checksum_mismatch',
        'Berkas offline rusak atau telah diubah. Unduh ulang saat online.',
      );
    }
    return bytes;
  }

  /// Checks account, device, clock and expiry; the reader repeats it while open.
  static OfflinePdfLicense checkLicense(
    int materialId, {
    DateTime? now,
    int? expectedUserId,
    String? expectedDeviceId,
  }) {
    if (expectedUserId != null && expectedUserId != _owner) {
      throw const OfflinePolicyException(
        'account_mismatch',
        'Berkas offline ini terikat pada akun lain.',
      );
    }
    final uid = _owner;
    final devId = expectedDeviceId ?? currentDeviceId;
    if (uid == null || _offlineOwner != uid) {
      throw const OfflinePolicyException(
        'license_not_found',
        'Materi belum diunduh untuk mode offline.',
      );
    }
    final license = _licenses[_keyFor(uid, devId, materialId)];
    if (license == null) {
      final elsewhere = _licenses.values.any(
        (l) => l.materialId == materialId && l.deviceId != devId,
      );
      throw elsewhere
          ? const OfflinePolicyException(
              'device_mismatch',
              'Lisensi offline tidak berlaku untuk perangkat ini.',
            )
          : const OfflinePolicyException(
              'license_not_found',
              'Materi belum diunduh untuk mode offline.',
            );
    }
    if (license.status != 'active') {
      throw const OfflinePolicyException(
        'license_revoked',
        'Lisensi offline telah dicabut.',
      );
    }

    final checkTime = (now ?? DateTime.now()).toUtc();
    var latest = license.lastVerifiedServerTime.toUtc();
    if (_seen != null && _seen!.isAfter(latest)) latest = _seen!;
    if (checkTime.isBefore(
      latest.subtract(const Duration(seconds: clockSkewToleranceSeconds)),
    )) {
      throw const OfflinePolicyException(
        'clock_rollback_detected',
        'Jam perangkat mundur lebih dari 5 menit. Perbaiki jam atau hubungkan ke internet untuk verifikasi ulang.',
      );
    }
    // Kept before the expiry check, so a clock set back cannot reopen a
    // license the phone already saw expire.
    if (_seen == null || checkTime.isAfter(_seen!)) {
      _seen = checkTime;
      _persistQuietly();
    }
    // Within the tolerance the clock still counts as the latest time seen.
    final effective = checkTime.isAfter(latest) ? checkTime : latest;
    if (!effective.isBefore(license.expiresAt.toUtc())) {
      throw const OfflinePolicyException(
        'license_expired',
        'Masa berlaku lisensi offline telah berakhir. Hubungkan ke internet lalu perbarui lisensi.',
      );
    }
    return license;
  }

  /// Deletes every download on this phone and frees their server quota.
  static Future<void> removeAll() async {
    await _revokeAll('client_removed', SessionManager.sessionToken);
    await clearForSession();
  }

  /// Logout: frees this phone's server quota as a best effort; never waits.
  /// [token] is the one the library belongs to, verified or only restored.
  static void revokeOnLogout(String? token) =>
      unawaited(_revokeAll('logout', token));

  static Future<void> _revokeAll(String reason, String? token) =>
      _revokeIds(
        [for (final l in activeLicensesForCurrentUser) l.licenseId],
        reason,
        token,
      );

  /// Best effort, at most 5 seconds. The token goes with each request, so
  /// requests already sent keep it when the session changes.
  static Future<void> _revokeIds(
    List<String> ids,
    String reason,
    String? token,
  ) {
    token ??= SessionManager.currentToken;
    if (ids.isEmpty || token == null) return Future.value();
    final dio = _client();
    final auth = Options(headers: {'Authorization': 'Bearer $token'});
    return Future.wait([
      for (final id in ids)
        dio
            .post(
              '/lms/offline/licenses/$id/revoke',
              data: {'reason': reason},
              options: auth,
            )
            .then<void>((_) {}, onError: (_) {}),
    ]).timeout(const Duration(seconds: 5), onTimeout: () => const []);
  }

  /// Queues one reading event; it is sent when a verified session is online.
  static OfflineSyncEvent queueReadingProgress({
    required int materialId,
    required int pageNumber,
    required int pageCount,
    DateTime? occurredAt,
    int? contentRevision,
    String? eventId,
    bool confirmRead = false,
  }) {
    final uid = _owner;
    final license = uid == null
        ? null
        : _licenses[_keyFor(uid, currentDeviceId, materialId)];
    if (uid == null || license == null || license.status != 'active') {
      throw const OfflinePolicyException(
        'license_not_found',
        'Lisensi offline aktif diperlukan untuk mencatat progres offline.',
      );
    }
    final last = _syncQueue
        .where((e) => e.licenseId == license.licenseId && e.status != 'rejected')
        .fold<int>(license.lastSequence, (v, e) => max(v, e.sequence));
    final event = OfflineSyncEvent(
      eventId: eventId ?? OfflineVault.uuid(),
      licenseId: license.licenseId,
      confirmRead: confirmRead,
      userId: uid,
      deviceId: currentDeviceId,
      materialId: materialId,
      contentRevision: contentRevision ?? license.contentRevision,
      sequence: last + 1,
      pageNumber: pageNumber,
      pageCount: pageCount,
      // UTC with its `Z`; the server turns it into Jakarta time.
      occurredAt: (occurredAt ?? DateTime.now()).toUtc().toIso8601String(),
    );
    _syncQueue.add(event);
    _persistQuietly();
    _changed();
    unawaited(syncWhenOnline());
    return event;
  }

  /// Sends the queue when a verified session exists; tries again a minute
  /// after a network failure. Called on login, on resume and after each event.
  static Future<void> syncWhenOnline() async {
    _retry?.cancel();
    if (!SessionManager.isLoggedIn.value ||
        pendingEventsForCurrentUser.isEmpty) {
      return;
    }
    try {
      await syncPendingEvents();
    } on OfflinePolicyException catch (e) {
      if (e.code == 'network' || e.code.startsWith('http_5')) {
        _retry = Timer(const Duration(minutes: 1), syncWhenOnline);
      }
    } catch (_) {}
  }

  /// Sends queued events in the order they happened, 100 per request. Only one
  /// request runs at a time, and the server ignores an event it already has.
  static Future<OfflineSyncResult> syncPendingEvents({DateTime? clientTime}) =>
      _syncing ??= _sync(clientTime).whenComplete(() => _syncing = null);

  static Future<OfflineSyncResult> _sync(DateTime? clientTime) async {
    final uid = SessionManager.userId;
    if (!SessionManager.isLoggedIn.value || uid == null) {
      throw const OfflinePolicyException(
        'unauthenticated',
        'Sesi login diperlukan untuk sinkronisasi progres offline.',
      );
    }
    final epoch = _epoch;
    var accepted = 0;
    var rejected = 0;
    final updated = <OfflineSyncEvent>[];
    while (true) {
      final batch = pendingEventsForCurrentUser.take(100).toList();
      if (batch.isEmpty) break;
      Map<String, dynamic> data;
      try {
        final res = await _client().post(
          '/lms/offline/sync',
          data: {
            'device_id': currentDeviceId,
            'client_time': (clientTime ?? DateTime.now())
                .toUtc()
                .toIso8601String(),
            'events': batch.map((e) => e.toPayload()).toList(),
          },
        );
        if (epoch != _epoch || uid != SessionManager.userId) {
          throw _sessionChanged;
        }
        data = _data(res.data);
        _see(
          _serverDate(res) ??
              DateTime.tryParse(data['server_time']?.toString() ?? ''),
        );
      } on DioException catch (e) {
        final failure = _failure(e, 'Sinkronisasi progres offline ditolak.');
        if (epoch != _epoch || e.response?.statusCode != 422) throw failure;
        // The server refuses the whole request; resending it cannot succeed.
        data = {
          'results': [
            for (final event in batch)
              {
                'event_id': event.eventId,
                'status': 'rejected',
                'reason': failure.code,
                'message': failure.message,
              },
          ],
        };
      }
      final outcomes = <String, Map>{
        for (final r in (data['results'] as List? ?? const []).whereType<Map>())
          r['event_id'].toString(): r,
      };
      var progressed = false;
      for (var i = 0; i < _syncQueue.length; i++) {
        final current = _syncQueue[i];
        final outcome = outcomes[current.eventId];
        if (current.status != 'queued' || outcome == null) continue;
        progressed = true;
        final next = current.copyWith(
          status: outcome['status'] == 'accepted' ? 'accepted' : 'rejected',
          reasonCode: (outcome['reason'] ?? outcome['reason_code'])?.toString(),
          message: outcome['message']?.toString(),
        );
        _syncQueue[i] = next;
        updated.add(next);
        if (next.status == 'accepted') {
          accepted++;
          final key = _keyFor(next.userId, next.deviceId, next.materialId);
          final license = _licenses[key];
          if (license != null && license.licenseId == next.licenseId) {
            _licenses[key] = license.copyWith(
              lastSequence: max(license.lastSequence, next.sequence),
            );
          }
        } else {
          rejected++;
        }
      }
      // Accepted events are done; the newest rejections stay to be shown.
      _syncQueue.removeWhere((e) => e.status == 'accepted');
      final rejections = _syncQueue.where((e) => e.status == 'rejected');
      final extra = rejections.length - _keptRejections;
      if (extra > 0) {
        final drop = rejections.take(extra).toSet();
        _syncQueue.removeWhere(drop.contains);
      }
      _persistQuietly();
      _changed();
      if (!progressed) break;
    }
    return OfflineSyncResult(
      acceptedCount: accepted,
      rejectedCount: rejected,
      events: updated,
    );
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

  static bool isDownloaded(String materialId) {
    final id = int.tryParse(materialId);
    if (id == null) return false;
    return getLicenseForMaterial(id) != null;
  }
}
