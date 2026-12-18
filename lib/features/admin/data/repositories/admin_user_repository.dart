import 'package:dio/dio.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';

class AdminUserRecord {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? phone;
  final String? membershipNumber;
  final String membershipStatus;
  final DateTime? createdAt;

  const AdminUserRecord({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone,
    this.membershipNumber,
    this.membershipStatus = 'none',
    this.createdAt,
  });

  factory AdminUserRecord.fromJson(Map<String, dynamic> json) {
    return AdminUserRecord(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'student',
      phone: json['phone']?.toString(),
      membershipNumber: json['membership_number']?.toString(),
      membershipStatus: json['membership_status']?.toString() ?? 'none',
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  static const List<String> allowedRoles = [
    'student',
    'technician',
    'instructor',
    'sponsor',
    'super_admin',
  ];

  static String roleLabel(String role) {
    return switch (role) {
      'super_admin' => 'Super Admin',
      'instructor' => 'Instruktur',
      'technician' => 'Teknisi',
      'sponsor' => 'Sponsor',
      _ => 'Siswa',
    };
  }
}

class AdminUserPageResult {
  final List<AdminUserRecord> items;
  final int currentPage;
  final int lastPage;
  final int total;

  const AdminUserPageResult({
    required this.items,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });
}

class AdminUserApiException implements Exception {
  final int? statusCode;
  final String message;
  final Map<String, String> fieldErrors;

  const AdminUserApiException({
    this.statusCode,
    required this.message,
    this.fieldErrors = const {},
  });

  @override
  String toString() => message;
}

class AdminUserRepository {
  final ApiClient api;

  AdminUserRepository({ApiClient? api}) : api = api ?? ApiClient(dio: Dio());

  Future<AdminUserPageResult> listUsers({
    String? search,
    String? role,
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final res = await api.get(
        '/admin/users',
        queryParameters: {
          'page': page,
          'per_page': perPage,
          if (search != null && search.trim().isNotEmpty)
            'search': search.trim(),
          if (role != null && role.trim().isNotEmpty) 'role': role.trim(),
        },
      );
      final body = res.data is Map
          ? Map<String, dynamic>.from(res.data as Map)
          : <String, dynamic>{};
      final rawList = body['data'] is List ? body['data'] as List : const [];
      final meta = body['meta'] is Map
          ? Map<String, dynamic>.from(body['meta'] as Map)
          : <String, dynamic>{};

      return AdminUserPageResult(
        items: rawList
            .whereType<Map>()
            .map((e) => AdminUserRecord.fromJson(Map<String, dynamic>.from(e)))
            .toList(growable: false),
        currentPage: (meta['current_page'] as num?)?.toInt() ?? page,
        lastPage: (meta['last_page'] as num?)?.toInt() ?? 1,
        total: (meta['total'] as num?)?.toInt() ?? rawList.length,
      );
    } on DioException catch (e) {
      throw _mapError(e, 'Gagal memuat daftar pengguna.');
    }
  }

  Future<AdminUserRecord> createUser({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required String role,
    String? phone,
  }) async {
    try {
      final res = await api.post(
        '/admin/users',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
          'role': role,
          if (phone != null && phone.trim().isNotEmpty) 'phone': phone.trim(),
        },
      );
      final body = Map<String, dynamic>.from(res.data as Map);
      return AdminUserRecord.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    } on DioException catch (e) {
      throw _mapError(e, 'Gagal menambahkan pengguna.');
    }
  }

  Future<AdminUserRecord> updateUser(
    int id, {
    required String name,
    required String email,
    required String role,
    String? phone,
    String? password,
    String? passwordConfirmation,
  }) async {
    try {
      final res = await api.put(
        '/admin/users/$id',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'role': role,
          'phone': (phone != null && phone.trim().isNotEmpty)
              ? phone.trim()
              : null,
          if (password != null && password.isNotEmpty) ...{
            'password': password,
            'password_confirmation': passwordConfirmation ?? '',
          },
        },
      );
      final body = Map<String, dynamic>.from(res.data as Map);
      return AdminUserRecord.fromJson(
        Map<String, dynamic>.from(body['data'] as Map),
      );
    } on DioException catch (e) {
      throw _mapError(e, 'Gagal memperbarui data pengguna.');
    }
  }

  Future<void> deleteUser(int id) async {
    try {
      await api.dio.delete('/admin/users/$id');
    } on DioException catch (e) {
      throw _mapError(e, 'Gagal menghapus pengguna.');
    }
  }

  Future<void> grantMembership(
    int userId, {
    required String purchaseType,
    int? durationMonths,
    required String reason,
  }) async {
    try {
      await api.post(
        '/admin/users/$userId/membership',
        data: {
          'purchase_type': purchaseType,
          'duration_months': ?durationMonths,
          'reason': reason.trim(),
        },
      );
    } on DioException catch (e) {
      throw _mapError(e, 'Gagal mengaktifkan membership pengguna.');
    }
  }

  AdminUserApiException _mapError(DioException e, String fallback) {
    final int? status = e.response?.statusCode;
    final dynamic raw = e.response?.data;
    String message = fallback;
    final Map<String, String> fieldErrors = {};

    if (raw is Map) {
      if (raw['message'] is String && (raw['message'] as String).isNotEmpty) {
        message = raw['message'] as String;
      }
      if (raw['errors'] is Map) {
        final errorsMap = raw['errors'] as Map;
        for (final entry in errorsMap.entries) {
          final key = entry.key.toString();
          final val = entry.value;
          if (val is List && val.isNotEmpty) {
            fieldErrors[key] = val.first.toString();
          } else if (val != null) {
            fieldErrors[key] = val.toString();
          }
        }
      }
    } else if (status == 403) {
      message = 'Akses ditolak. Hanya Super Admin yang diizinkan.';
    } else if (status == 401) {
      message = 'Sesi berakhir. Silakan masuk kembali.';
    }

    return AdminUserApiException(
      statusCode: status,
      message: message,
      fieldErrors: fieldErrors,
    );
  }
}
