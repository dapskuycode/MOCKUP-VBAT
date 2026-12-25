import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/app_config_store.dart';
import '../../../../core/utils/session_manager.dart';

class ResultsFailure implements Exception {
  final String message;
  const ResultsFailure(this.message);
}

class ResultsPageData {
  final List<Map<String, dynamic>> items;
  final int page, lastPage;
  const ResultsPageData(this.items, this.page, this.lastPage);
}

/// What the server tells anyone about a certificate its owner made public.
class CertificateCheck {
  final String learnerName, courseTitle, number, type;
  final DateTime issuedAt;
  final DateTime? expiresAt, revokedAt;
  final bool isValid, isRevoked;
  const CertificateCheck({
    required this.learnerName,
    required this.courseTitle,
    required this.number,
    required this.type,
    required this.issuedAt,
    required this.expiresAt,
    required this.isValid,
    required this.isRevoked,
    this.revokedAt,
  });
}

/// What the server tells anyone about a membership card (KTA).
class MembershipCheck {
  /// Masked by the server, for example "Andi T.".
  final String maskedName, number;
  final DateTime issuedAt;
  final DateTime? expiresAt;
  final bool isActive;
  const MembershipCheck({
    required this.maskedName,
    required this.number,
    required this.issuedAt,
    required this.expiresAt,
    required this.isActive,
  });
}

class ResultsRepository {
  final ApiClient api;
  ResultsRepository(this.api);
  Future<ResultsPageData> load(String section, int page, {int? courseId}) =>
      _guard(() async {
        if (![
              'dashboard',
              'history',
              'credentials',
              'hardware',
            ].contains(section) ||
            page < 1) {
          throw const FormatException();
        }
        if (section == 'hardware' && courseId != null) {
          final d = await _get('/lms/courses/$courseId/outcome');
          _course(d);
          if ((d['course'] as Map)['id'] != courseId) {
            throw const FormatException();
          }
          return ResultsPageData([d], 1, 1);
        }
        final actual = section == 'hardware' ? 'dashboard' : section;
        final d = await _get('/lms/$actual', page: page);
        final rows = (d[actual == 'dashboard' ? 'courses' : 'items'] as List)
            .map((r) => _map(r))
            .toList(growable: false);
        for (final row in rows) {
          if (actual == 'dashboard') {
            _course(row);
          } else if (actual == 'history') {
            _history(row);
          } else {
            _credential(row);
          }
        }
        if (actual == 'credentials') await _hideUntrustedLinks(rows);
        if (_id(d['page']) != page) throw const FormatException();
        return ResultsPageData(rows, page, _id(d['last_page']));
      });
  Future<Map<String, dynamic>> issue(int courseId) => _guard(() async {
    final r = await api.post('/lms/courses/$courseId/certificate');
    final d = _data(r.data);
    _credential(d);
    await _hideUntrustedLinks([d]);
    return d;
  });

  /// Works without an account. Null means the server does not know [code] or
  /// its owner keeps the certificate private.
  Future<CertificateCheck?> verify(String code) async {
    // The QR holds a token; people type the printed number.
    final byToken = _uuid.hasMatch(code);
    try {
      final r = await api.get(
        byToken
            ? '/lms/credentials/verify/$code'
            : '/certificates/verify/${Uri.encodeComponent(code)}',
      );
      final d = _data(r.data);
      final expires = d['expires_at'] as String?;
      final expiresAt = expires == null ? null : DateTime.parse(expires);
      final isValid = d['is_valid'] as bool;
      final revoked = d['revoked_at'] as String?;
      final revokedAt = revoked == null ? null : DateTime.parse(revoked);
      return CertificateCheck(
        learnerName: _text(d[byToken ? 'learner_name' : 'user_name']),
        courseTitle: _text(d['course_title'] ?? d['title']),
        number: _text(d[byToken ? 'number' : 'certificate_number']),
        type: _text(d['type']),
        issuedAt: DateTime.parse(d['issued_at'] as String),
        expiresAt: expiresAt,
        isValid: isValid,
        revokedAt: revokedAt,
        // Only the token endpoint sends a status.
        isRevoked:
            d['status'] == 'revoked' ||
            revokedAt != null ||
            (!isValid &&
                (expiresAt == null || expiresAt.isAfter(DateTime.now()))),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw const ResultsFailure(
        'Sertifikat belum dapat diperiksa. Periksa koneksi lalu coba lagi.',
      );
    } catch (_) {
      throw const ResultsFailure(
        'Jawaban server tidak dapat dibaca. Coba lagi beberapa saat lagi.',
      );
    }
  }
  /// Public check of a KTA number from its QR; null when it does not exist.
  Future<MembershipCheck?> verifyMembership(String number) async {
    try {
      final r = await api.get(
        '/membership/verify/${Uri.encodeComponent(number)}',
      );
      final d = _data(r.data);
      final expires = d['expires_at'] as String?;
      if (d['is_active'] is! bool) throw const FormatException();
      return MembershipCheck(
        maskedName: _text(d['user_name']),
        number: _text(d['membership_number']),
        issuedAt: DateTime.parse(d['issued_at'] as String),
        expiresAt: expires == null ? null : DateTime.parse(expires),
        isActive: d['is_active'] as bool,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      throw const ResultsFailure(
        'KTA belum dapat diperiksa. Periksa koneksi lalu coba lagi.',
      );
    } catch (_) {
      throw const ResultsFailure(
        'Jawaban server tidak dapat dibaca. Coba lagi beberapa saat lagi.',
      );
    }
  }

  Future<void> visibility(int id, bool visible) => _guard(() async {
    final r = await api.post(
      '/lms/credentials/$id/visibility',
      data: {'is_public': visible},
    );
    _credential(_data(r.data));
  });
  Future<Uint8List> document(int id) => _guard(() async {
    final cancel = CancelToken();
    final r = await api.dio.get<List<int>>(
      '/lms/credentials/$id/document',
      cancelToken: cancel,
      options: Options(
        responseType: ResponseType.bytes,
        followRedirects: false,
      ),
      onReceiveProgress: (n, total) {
        if (n > 10 * 1024 * 1024 || total > 10 * 1024 * 1024) cancel.cancel();
      },
    );
    final data = Uint8List.fromList(r.data ?? []);
    if (data.length < 5 || String.fromCharCodes(data.take(5)) != '%PDF-') {
      throw const FormatException();
    }
    return data;
  });
  Future<Map<String, dynamic>> _get(String path, {int? page}) async => _data(
    (await api.get(
      path,
      queryParameters: page == null ? null : {'page': page},
    )).data,
  );
  Map<String, dynamic> _data(dynamic raw) {
    final d = _map(raw);
    if (d['success'] != true) throw const FormatException();
    return _map(d['data']);
  }

  Future<T> _guard<T>(Future<T> Function() action) async {
    final version = SessionManager.sessionVersion;
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null) {
      throw const ResultsFailure('Silakan masuk untuk melihat hasil belajar.');
    }
    try {
      final result = await action();
      if (version != SessionManager.sessionVersion ||
          !SessionManager.isLoggedIn.value) {
        throw const ResultsFailure('Sesi akun berubah.');
      }
      return result;
    } on ResultsFailure {
      rethrow;
    } on DioException catch (_) {
      throw const ResultsFailure(
        'Data belum dapat dimuat. Periksa sesi, akses dan koneksi.',
      );
    } catch (_) {
      throw const ResultsFailure(
        'Data hasil belajar tidak valid. Coba muat ulang.',
      );
    }
  }

  void _course(Map<String, dynamic> d) {
    final c = _map(d['course']);
    _id(c['id']);
    _text(c['title']);
    _percent(_map(d['progress'])['percent']);
    final access = _map(d['access']);
    final hardware = _map(d['hardware']);
    if (access['has_access'] is! bool ||
        hardware['has_access'] is! bool ||
        d['can_issue_certificate'] is! bool ||
        _map(d['progress'])['completed'] is! bool) {
      throw const FormatException();
    }
    _text(access['reason']);
    _text(hardware['reason']);
    for (final r in hardware['courses'] as List) {
      final value = _map(r);
      _id(value['id']);
      _text(value['title']);
    }
    if (d['certificate_id'] != null) _id(d['certificate_id']);
  }

  void _history(Map<String, dynamic> d) {
    _id(d['id']);
    _id(d['quiz_id']);
    _text(d['title']);
    if (!['published', 'pending_review', 'none'].contains(d['grade_status']) ||
        d['passed'] is! bool) {
      throw const FormatException();
    }
    if (d['score'] != null) _percent(d['score']);
    if (d['grade_status'] != 'published' &&
        (d['score'] != null || d['passed'] == true)) {
      throw const FormatException();
    }
    for (final f in d['feedback'] as List) {
      final row = _map(f);
      _id(row['question_id']);
      if (row['feedback'] is! String) throw const FormatException();
    }
  }

  void _credential(Map<String, dynamic> d) {
    _id(d['id']);
    _text(d['title']);
    _text(d['number']);
    _text(d['learner_name']);
    _text(d['type']);
    DateTime.parse(d['issued_at'] as String);
    if (d['is_valid'] is! bool ||
        d['is_public'] is! bool ||
        d['has_document'] is! bool ||
        !['valid', 'revoked'].contains(d['status'])) {
      throw const FormatException();
    }
  }

  /// The certificate itself is valid without its link, so an unknown link is
  /// dropped instead of failing the whole list.
  Future<void> _hideUntrustedLinks(List<Map<String, dynamic>> rows) async {
    bool untrusted(Map<String, dynamic> d) =>
        d['verification_url'] != null && !_trustedLink(d['verification_url']);
    if (!rows.any(untrusted)) return;
    // The public website may live on another domain than the API.
    await AppConfigStore.ensureLoaded();
    for (final row in rows.where(untrusted)) {
      row['verification_url'] = null;
    }
  }

  bool _trustedLink(Object? link) {
    final uri = link is String ? Uri.tryParse(link) : null;
    if (uri == null) return false;
    bool under(String address, String path) {
      final base = Uri.parse(address);
      return uri.scheme == base.scheme &&
          uri.host == base.host &&
          uri.port == base.port &&
          uri.path.startsWith(
            '${base.path.replaceFirst(RegExp(r'/$'), '')}$path',
          );
    }

    return under(AppConfigStore.publicWebUrl, '/verify/') &&
            _uuid.hasMatch(uri.pathSegments.last) ||
        // Servers before the public page send the API address.
        under(api.dio.options.baseUrl, '/lms/credentials/verify/');
  }

  static final _uuid = RegExp(
    r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  static Map<String, dynamic> _map(dynamic v) =>
      Map<String, dynamic>.from(v as Map);
  static int _id(dynamic v) {
    if (v is! int || v < 1) throw const FormatException();
    return v;
  }

  static String _text(dynamic v) {
    if (v is! String || v.trim().isEmpty) throw const FormatException();
    return v;
  }

  static double _percent(dynamic v) {
    if (v is! num || !v.isFinite || v < 0 || v > 100) {
      throw const FormatException();
    }
    return v.toDouble();
  }
}
