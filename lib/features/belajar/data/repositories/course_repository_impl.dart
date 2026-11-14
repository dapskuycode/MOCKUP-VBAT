import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/session_manager.dart';
import '../../domain/entities/course_entity.dart';
import '../../domain/repositories/course_repository.dart';

class CourseRepositoryImpl implements CourseRepository {
  final ApiClient apiClient;
  CourseRepositoryImpl({required this.apiClient});

  Future<Either<Failure, T>> _request<T>(Future<T> Function() action) async {
    final version = SessionManager.sessionVersion;
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null) {
      return const Left(ServerFailure('Silakan masuk untuk melihat kelas.'));
    }
    try {
      final result = await action();
      if (version != SessionManager.sessionVersion ||
          !SessionManager.isLoggedIn.value) {
        return const Left(
          ServerFailure('Sesi telah berubah. Muat ulang kelas.'),
        );
      }
      return Right(result);
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401 && version == SessionManager.sessionVersion) {
        await SessionManager.logout(revoke: false);
      }
      return Left(
        ServerFailure(
          code == 401
              ? 'Sesi berakhir. Silakan masuk kembali.'
              : code == 404
              ? 'Kelas tidak tersedia atau belum diterbitkan.'
              : 'Kelas gagal dimuat. Periksa koneksi lalu coba lagi.',
        ),
      );
    } catch (_) {
      return const Left(
        ServerFailure('Data kelas tidak valid. Coba muat ulang.'),
      );
    }
  }

  @override
  Future<Either<Failure, CoursePage>> getCourses({
    String scope = 'mine',
    int page = 1,
  }) => _request(() async {
    if (!['mine', 'catalog'].contains(scope) || page < 1) {
      throw const FormatException();
    }
    final response = await apiClient.get(
      '/lms/courses',
      queryParameters: {'scope': scope, 'page': page, 'per_page': 20},
    );
    final json = _map(response.data);
    if (json['success'] != true || json['data'] is! List) {
      throw const FormatException();
    }
    final meta = _map(json['meta']);
    if (meta['scope'] != scope || _int(meta['current_page']) != page) {
      throw const FormatException();
    }
    final courses = (json['data'] as List)
        .map((item) => _course(_map(item)))
        .toList(growable: false);
    if (courses.map((c) => c.id).toSet().length != courses.length) {
      throw const FormatException();
    }
    return CoursePage(courses, scope, page, _int(meta['last_page']));
  });

  @override
  Future<Either<Failure, CourseSyllabus>> getSyllabus(int courseId) => _request(
    () async {
      if (courseId < 1) throw const FormatException();
      final response = await apiClient.get('/lms/courses/$courseId');
      final json = _map(response.data);
      if (json['success'] != true) throw const FormatException();
      final data = _map(json['data']);
      final course = _course(_map(data['course']));
      if (course.id != courseId || data['modules'] is! List) {
        throw const FormatException();
      }
      final modules = <CourseModule>[];
      final moduleIds = <int>{};
      for (final raw in data['modules'] as List) {
        final module = _map(raw);
        final id = _int(module['id']);
        if (!moduleIds.add(id) || module['activities'] is! List) {
          throw const FormatException();
        }
        final keys = <String>{};
        final activities = <CourseActivity>[];
        for (final rawActivity in module['activities'] as List) {
          final a = _map(rawActivity);
          final kind = _string(a['kind']);
          final activityId = _int(a['id']);
          if (!['material', 'quiz', 'assignment'].contains(kind) ||
              !keys.add('$kind:$activityId') ||
              _int(a['course_id']) != courseId ||
              _int(a['module_id']) != id ||
              a['can_open'] is! bool) {
            throw const FormatException();
          }
          final type = a['material_type'] as String?;
          if (kind == 'material' &&
              ![
                'youtube_video',
                'pdf_document',
                'text_content',
                'external_link',
              ].contains(type)) {
            throw const FormatException();
          }
          activities.add(
            CourseActivity(
              id: activityId,
              courseId: courseId,
              moduleId: id,
              kind: kind,
              title: _string(a['title']),
              materialType: type,
              canOpen:
                  a['can_open'] == true &&
                  course.access.hasAccess &&
                  ((kind == 'material' &&
                          ['youtube_video', 'pdf_document'].contains(type)) ||
                      kind == 'quiz' ||
                      kind == 'assignment'),
              reason: _string(a['reason']),
              required: a['is_required'] == true,
              progressPercent:
                  a['progress'] is Map && a['progress']['available'] == true
                  ? _percent(a['progress']['percent'])
                  : null,
              completed:
                  a['progress'] is Map && a['progress']['completed'] == true,
              pendingReview:
                  a['progress'] is Map &&
                  a['progress']['pending_review'] == true,
              returned:
                  a['progress'] is Map && a['progress']['returned'] == true,
            ),
          );
        }
        modules.add(
          CourseModule(
            id,
            _string(module['title']),
            module['description'] as String? ?? '',
            List.unmodifiable(activities),
            progressPercent:
                module['progress'] is Map &&
                    module['progress']['available'] == true
                ? _percent(module['progress']['percent'])
                : null,
          ),
        );
      }
      CourseActivity? next;
      if (data['next_unit'] != null) {
        final ref = _map(data['next_unit']);
        final matches = modules
            .expand((m) => m.activities)
            .where(
              (a) =>
                  a.id == ref['id'] &&
                  a.kind == ref['kind'] &&
                  a.moduleId == ref['module_id'] &&
                  a.courseId == ref['course_id'],
            )
            .toList();
        if (matches.length != 1) throw const FormatException();
        next = matches.single;
      }
      return CourseSyllabus(course, List.unmodifiable(modules), nextUnit: next);
    },
  );

  static CourseEntity _course(Map<String, dynamic> json) {
    final access = _map(json['access']);
    final progress = _map(json['progress']);
    final state = _string(access['state']);
    if (access['has_access'] is! bool ||
        ![
          'accessible',
          'locked_entitlement',
          'locked_prerequisite',
          'expired',
          'revoked',
          'not_started',
          'unavailable',
        ].contains(state) ||
        (access['has_access'] == true) != (state == 'accessible') ||
        progress['available'] is! bool) {
      throw const FormatException();
    }
    DateTime? expires;
    if (access['expires_at'] != null) {
      expires = DateTime.parse(access['expires_at'] as String);
    }
    final type = _string(json['type']);
    if (![
      'android',
      'iphone',
      'free_class',
      'hardware_solution',
    ].contains(type)) {
      throw const FormatException();
    }
    return CourseEntity(
      id: _int(json['id']),
      title: _string(json['title']),
      description: json['description'] as String? ?? '',
      type: type,
      imageUrl: json['cover_url'] as String?,
      totalModules: _int(json['module_count'], zero: true),
      totalMaterials: _int(json['material_count'], zero: true),
      revision: _int(json['revision']),
      access: CourseAccess(
        access['has_access'] as bool,
        state,
        _string(access['reason']),
        expires,
      ),
      progressAvailable: progress['available'] == true,
      progressPercent: progress['available'] == true
          ? _percent(progress['percent'])
          : null,
    );
  }

  static double _percent(dynamic value) {
    if (value is! num || !value.isFinite || value < 0 || value > 100) {
      throw const FormatException();
    }
    return value.toDouble();
  }

  static Map<String, dynamic> _map(dynamic value) =>
      Map<String, dynamic>.from(value as Map);
  static int _int(dynamic value, {bool zero = false}) {
    if (value is! int || value < (zero ? 0 : 1)) throw const FormatException();
    return value;
  }

  static String _string(dynamic value) {
    if (value is! String || value.trim().isEmpty) throw const FormatException();
    return value;
  }
}
