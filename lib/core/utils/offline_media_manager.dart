import 'package:shared_preferences/shared_preferences.dart';

/// Manifest Item Materi Belajar Offline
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

/// Offline media requires downloaded bytes and a server-issued license (LMS-27).
class OfflineMediaManager {
  static const String _storageKey = 'encrypted_offline_manifests';
  static List<OfflineLessonManifest> get manifests => const [];

  static Future<void> init() => clearForSession();
  static void clearMemory() {}
  static Future<void> clearForSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  static Future<bool> downloadLesson({
    required String materialId,
    required String title,
    required String courseType,
    required String videoUrl,
    required String duration,
  }) async => false;

  static Future<void> auditOfflineEntitlements() => clearForSession();
  static bool canPlayOffline(String materialId) => false;
  static String? getDecryptedOfflineUrl(String materialId) => null;
  static Future<void> removeLesson(String materialId) => clearForSession();
  static bool isDownloaded(String materialId) => false;
}
