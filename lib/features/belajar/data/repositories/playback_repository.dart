import 'dart:math';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/session_manager.dart';

String playbackRequestId() {
  final random = Random.secure();
  final bytes = List.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

class PlaybackFailure implements Exception {
  final String message;
  final bool retryable;
  const PlaybackFailure(this.message, {this.retryable = false});
}

class PlaybackSnapshot {
  final String sessionId;
  final String videoId;
  final int sequence;
  final double duration;
  final double resume;
  final double percent;
  final bool completed;
  final bool needsResync;
  const PlaybackSnapshot({
    required this.sessionId,
    required this.videoId,
    required this.sequence,
    required this.duration,
    required this.resume,
    required this.percent,
    required this.completed,
    required this.needsResync,
  });
}

class PlaybackRepository {
  final ApiClient api;
  PlaybackRepository(this.api);

  Future<PlaybackSnapshot> start(int materialId, String requestId) => _request(
    '/lms/materials/$materialId/playback',
    {'request_id': requestId},
  );

  Future<PlaybackSnapshot> event(
    PlaybackSnapshot session,
    Map<String, dynamic> event,
  ) => _request(
    '/lms/playback/${session.sessionId}/events',
    event,
    session: session,
  );

  Future<PlaybackSnapshot> _request(
    String path,
    Map<String, dynamic> body, {
    PlaybackSnapshot? session,
  }) async {
    final version = SessionManager.sessionVersion;
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null) {
      throw const PlaybackFailure('Silakan masuk kembali.');
    }
    try {
      final response = await api.post(path, data: body);
      if (version != SessionManager.sessionVersion ||
          !SessionManager.isLoggedIn.value) {
        throw const PlaybackFailure('Sesi akun telah berubah.');
      }
      final envelope = Map<String, dynamic>.from(response.data as Map);
      final data = Map<String, dynamic>.from(envelope['data'] as Map);
      final progress = Map<String, dynamic>.from(data['progress'] as Map);
      final id = data['session_id'] as String;
      final video = (data['video_id'] ?? session?.videoId) as String;
      final sequence = data['sequence'] as int;
      final duration = (data['duration_seconds'] as num).toDouble();
      final resume = (data['resume_position'] as num).toDouble();
      final percent = (progress['percent'] as num).toDouble();
      if (envelope['success'] != true ||
          !RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id) ||
          !RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(video) ||
          sequence < 0 ||
          !duration.isFinite ||
          duration <= 0 ||
          !resume.isFinite ||
          resume < 0 ||
          resume > duration ||
          !percent.isFinite ||
          percent < 0 ||
          percent > 100 ||
          progress['available'] != true ||
          progress['completed'] is! bool ||
          (session != null &&
              (session.sessionId != id ||
                  sequence != body['sequence'] ||
                  data['event_id'] != body['event_id'] ||
                  data['needs_resync'] is! bool))) {
        throw const FormatException();
      }
      return PlaybackSnapshot(
        sessionId: id,
        videoId: video,
        sequence: sequence,
        duration: duration,
        resume: resume,
        percent: percent,
        completed: progress['completed'] as bool,
        needsResync: data['needs_resync'] == true,
      );
    } on PlaybackFailure {
      rethrow;
    } on DioException catch (e) {
      if (version != SessionManager.sessionVersion) {
        throw const PlaybackFailure('Sesi akun telah berubah.');
      }
      final code = e.response?.statusCode;
      if (code == 401) await SessionManager.logout(revoke: false);
      final retryable = code == null || code == 429 || (code >= 500);
      throw PlaybackFailure(
        retryable
            ? 'Progres belum tersimpan. Video dijeda; coba sinkronkan kembali.'
            : 'Sesi video berakhir atau akses berubah. Buka sesi baru.',
        retryable: retryable,
      );
    } catch (_) {
      throw const PlaybackFailure(
        'Respons progres tidak valid. Buka sesi baru.',
      );
    }
  }
}
