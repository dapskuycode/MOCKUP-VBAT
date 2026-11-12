import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/session_manager.dart';

class ReadingFailure implements Exception {
  final String message;
  final bool retryable;
  const ReadingFailure(this.message, {this.retryable = false});
}

class ReadingSnapshot {
  final String id, sourceHash;
  final int sequence, pageCount, resumePage;
  final double percent;
  final bool completed, reachedEnd;
  const ReadingSnapshot(
    this.id,
    this.sourceHash,
    this.sequence,
    this.pageCount,
    this.resumePage,
    this.percent,
    this.completed,
    this.reachedEnd,
  );
}

class ReadingDocument {
  final ReadingSnapshot snapshot;
  final Uint8List bytes;
  const ReadingDocument(this.snapshot, this.bytes);
}

class ReadingRepository {
  final ApiClient api;
  ReadingRepository(this.api);
  Future<ReadingDocument> start(int materialId, String key) => _guard(() async {
    final response = await api.post(
      '/lms/materials/$materialId/reading',
      data: {'request_id': key},
    );
    final data = _data(response.data);
    final snapshot = _snapshot(data);
    final url = Uri.parse(data['media_url'] as String);
    final base = Uri.parse(api.dio.options.baseUrl);
    final path =
        '${base.path.replaceFirst(RegExp(r'/$'), '')}/media/serve/pdf/$materialId';
    final size = _int(data['size_bytes'], 1, 10 * 1024 * 1024);
    if (url.scheme != base.scheme ||
        url.host != base.host ||
        url.port != base.port ||
        url.userInfo.isNotEmpty ||
        url.fragment.isNotEmpty ||
        url.path != path) {
      throw const ReadingFailure('Alamat dokumen tidak valid.');
    }
    final cancel = CancelToken();
    final file = await api.dio.get<List<int>>(
      url.toString(),
      cancelToken: cancel,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: false,
      ),
      onReceiveProgress: (received, total) {
        if (received > size || total > size) {
          cancel.cancel('file_size_mismatch');
        }
      },
    );
    final bytes = Uint8List.fromList(file.data ?? []);
    if (bytes.length != size ||
        bytes.length < 5 ||
        String.fromCharCodes(bytes.take(5)) != '%PDF-' ||
        sha256.convert(bytes).toString() != snapshot.sourceHash) {
      throw const ReadingFailure(
        'Isi PDF tidak cocok dengan sesi. Buka ulang bacaan.',
      );
    }
    return ReadingDocument(snapshot, bytes);
  });
  Future<ReadingSnapshot> event(
    ReadingSnapshot snapshot,
    Map<String, dynamic> body,
  ) => _guard(() async {
    final response = await api.post(
      '/lms/reading/${snapshot.id}/events',
      data: body,
    );
    final result = _snapshot(_data(response.data));
    if (result.id != snapshot.id ||
        result.sourceHash != snapshot.sourceHash ||
        result.pageCount != snapshot.pageCount ||
        result.sequence != body['sequence']) {
      throw const ReadingFailure(
        'Sesi atau urutan bacaan berubah. Buka ulang bacaan.',
      );
    }
    return result;
  });
  Future<T> _guard<T>(Future<T> Function() request) async {
    final epoch = SessionManager.sessionVersion;
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null) {
      throw const ReadingFailure('Silakan masuk kembali.');
    }
    try {
      final result = await request();
      if (epoch != SessionManager.sessionVersion ||
          !SessionManager.isLoggedIn.value) {
        throw const ReadingFailure('Sesi akun berubah.');
      }
      return result;
    } on ReadingFailure {
      rethrow;
    } on DioException catch (e) {
      if (epoch != SessionManager.sessionVersion) {
        throw const ReadingFailure('Sesi akun berubah.');
      }
      if (e.type == DioExceptionType.cancel &&
          e.message == 'file_size_mismatch') {
        throw const ReadingFailure(
          'Ukuran dokumen berubah. Buka ulang bacaan.',
        );
      }
      final status = e.response?.statusCode;
      if (status == 401) await SessionManager.logout(revoke: false);
      final retryable = status == null || status == 429 || status >= 500;
      throw ReadingFailure(
        retryable
            ? 'Progres bacaan belum tersimpan. Periksa koneksi lalu coba lagi.'
            : 'Dokumen, sesi, atau akses berubah. Buka ulang dari silabus.',
        retryable: retryable,
      );
    } catch (_) {
      throw const ReadingFailure(
        'Data dokumen tidak valid. Buka ulang bacaan.',
      );
    }
  }

  Map<String, dynamic> _data(dynamic response) {
    final map = Map<String, dynamic>.from(response as Map);
    if (map['success'] != true) throw const FormatException();
    return Map<String, dynamic>.from(map['data'] as Map);
  }

  ReadingSnapshot _snapshot(Map<String, dynamic> data) {
    final progress = Map<String, dynamic>.from(data['progress'] as Map);
    final id = data['session_id'] as String;
    final hash = data['source_hash'] as String;
    final pages = _int(data['page_count'], 1, 1000);
    final percent = (progress['percent'] as num).toDouble();
    if (!RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id) ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(hash) ||
        progress['completed'] is! bool ||
        progress['reached_end'] is! bool ||
        progress['available'] != true ||
        !percent.isFinite ||
        percent < 0 ||
        percent > 100 ||
        (progress['completed'] == true && progress['reached_end'] != true)) {
      throw const FormatException();
    }
    return ReadingSnapshot(
      id,
      hash,
      _int(data['sequence'], 0, 2147483647),
      pages,
      _int(data['resume_page'], 1, pages),
      percent,
      progress['completed'] as bool,
      progress['reached_end'] as bool,
    );
  }

  int _int(dynamic value, int min, int max) {
    if (value is! int || value < min || value > max) {
      throw const FormatException();
    }
    return value;
  }
}
