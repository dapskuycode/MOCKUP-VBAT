import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/session_manager.dart';

class MaterialFailure implements Exception {
  final String message;
  const MaterialFailure(this.message);
}

class MaterialProgress {
  final String sourceHash;
  final bool reachedEnd, completed;
  const MaterialProgress(this.sourceHash, this.reachedEnd, this.completed);
}

class MaterialContent {
  final int id;
  final String materialType, title, sourceHash;
  final String? contentText, externalUrl;
  final bool reachedEnd, completed;
  const MaterialContent({
    required this.id,
    required this.materialType,
    required this.title,
    this.contentText,
    this.externalUrl,
    required this.sourceHash,
    required this.reachedEnd,
    required this.completed,
  });
}

/// Text and external-link materials: `GET /lms/materials/{id}/content`,
/// `POST /lms/materials/{id}/complete {step, source_hash}`.
class MaterialCompletionRepository {
  final ApiClient api;
  MaterialCompletionRepository([ApiClient? api])
    : api = api ?? ApiClient(dio: Dio());

  Future<MaterialContent> fetch(int materialId) => _guard(() async {
    final data = _data(
      (await api.get('/lms/materials/$materialId/content')).data,
    );
    final progress = _progress(data, materialId);
    final type = data['material_type'];
    final title = data['title'];
    final text = data['content_text'];
    final url = data['external_url'];
    final uri = url is String ? Uri.tryParse(url) : null;
    final valid = switch (type) {
      'text_content' => text is String,
      'external_link' =>
        uri != null &&
            (uri.scheme == 'https' || uri.scheme == 'http') &&
            uri.host.isNotEmpty,
      _ => false,
    };
    if (!valid || title is! String || title.trim().isEmpty) {
      throw const FormatException();
    }
    return MaterialContent(
      id: materialId,
      materialType: type as String,
      title: title,
      contentText: type == 'text_content' ? text as String : null,
      externalUrl: type == 'external_link' ? url as String : null,
      sourceHash: progress.sourceHash,
      reachedEnd: progress.reachedEnd,
      completed: progress.completed,
    );
  });

  Future<MaterialProgress> mark(
    int materialId,
    String step,
    String sourceHash,
  ) => _guard(() async {
    final response = await api.post(
      '/lms/materials/$materialId/complete',
      data: {'step': step, 'source_hash': sourceHash},
    );
    final progress = _progress(_data(response.data), materialId);
    if (progress.sourceHash != sourceHash) throw const FormatException();
    return progress;
  });

  Future<T> _guard<T>(Future<T> Function() request) async {
    final epoch = SessionManager.sessionVersion;
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null) {
      throw const MaterialFailure('Silakan masuk kembali.');
    }
    try {
      final result = await request();
      if (epoch != SessionManager.sessionVersion ||
          !SessionManager.isLoggedIn.value) {
        throw const MaterialFailure('Sesi akun berubah.');
      }
      return result;
    } on MaterialFailure {
      rethrow;
    } on DioException catch (e) {
      if (epoch != SessionManager.sessionVersion) {
        throw const MaterialFailure('Sesi akun berubah.');
      }
      final status = e.response?.statusCode;
      if (status == 401) {
        await SessionManager.logout(revoke: false);
        throw const MaterialFailure('Sesi berakhir. Silakan masuk kembali.');
      }
      if (status == 409) {
        throw const MaterialFailure('Materi sudah diperbarui, muat ulang.');
      }
      final body = e.response?.data;
      final message = body is Map ? body['message'] : null;
      if ((status == 403 || status == 422) &&
          message is String &&
          message.trim().isNotEmpty) {
        throw MaterialFailure(message);
      }
      throw MaterialFailure(
        status == null || status == 429 || status >= 500
            ? 'Koneksi bermasalah. Periksa koneksi lalu coba lagi.'
            : 'Materi tidak dapat dibuka. Kembali ke silabus.',
      );
    } catch (_) {
      throw const MaterialFailure('Data materi tidak valid. Muat ulang.');
    }
  }

  Map<String, dynamic> _data(dynamic response) {
    final map = Map<String, dynamic>.from(response as Map);
    if (map['success'] != true) throw const FormatException();
    return Map<String, dynamic>.from(map['data'] as Map);
  }

  MaterialProgress _progress(Map<String, dynamic> data, int materialId) {
    final progress = Map<String, dynamic>.from(data['progress'] as Map);
    final hash = data['source_hash'];
    if (data['id'] != materialId ||
        hash is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
        progress['reached_end'] is! bool ||
        progress['completed'] is! bool ||
        (progress['completed'] == true && progress['reached_end'] != true)) {
      throw const FormatException();
    }
    return MaterialProgress(
      hash,
      progress['reached_end'] as bool,
      progress['completed'] as bool,
    );
  }
}
