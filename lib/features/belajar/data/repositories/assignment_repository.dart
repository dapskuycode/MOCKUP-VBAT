import 'dart:typed_data';
import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/session_manager.dart';

class AssignmentFailure implements Exception {
  final String message;
  final bool retryable;
  final int? statusCode;
  const AssignmentFailure(
    this.message, {
    this.retryable = false,
    this.statusCode,
  });
}

class AssignmentFileItem {
  final String id;
  final String originalName;
  final String mimeType;
  final int sizeBytes;
  final String status;
  final String? reason;
  final int? pageCount;
  final String? downloadUrl;

  const AssignmentFileItem({
    required this.id,
    required this.originalName,
    required this.mimeType,
    required this.sizeBytes,
    required this.status,
    this.reason,
    this.pageCount,
    this.downloadUrl,
  });

  bool get isReady => status == 'ready';
  bool get isRejected => status == 'rejected';
  bool get isPendingScan => status == 'quarantine' || status == 'scanning';
}

class AssignmentDraftData {
  final String textBody;
  final List<String> uploadIds;
  final List<AssignmentFileItem> files;
  final int version;
  final bool allowResubmit;
  final DateTime? resubmitDeadlineAt;
  final String? lastReturnFeedback;
  final DateTime? updatedAt;

  const AssignmentDraftData({
    required this.textBody,
    required this.uploadIds,
    required this.files,
    required this.version,
    required this.allowResubmit,
    this.resubmitDeadlineAt,
    this.lastReturnFeedback,
    this.updatedAt,
  });
}

class AssignmentSubmissionData {
  final int id;
  final int assignmentId;
  final int version;
  final String receiptCode;
  final String? textBody;
  final List<AssignmentFileItem> files;
  final String status;
  final String gradeStatus;
  final double? score;
  final double? scorePercent;
  final bool isPassed;
  final String? feedback;
  final bool isLate;
  final DateTime? submittedAt;
  final String? submittedAtWib;
  final DateTime? returnedAt;
  final bool resubmitAllowed;
  final DateTime? resubmitDeadlineAt;

  const AssignmentSubmissionData({
    required this.id,
    required this.assignmentId,
    required this.version,
    required this.receiptCode,
    required this.textBody,
    required this.files,
    required this.status,
    required this.gradeStatus,
    required this.score,
    required this.scorePercent,
    required this.isPassed,
    required this.feedback,
    required this.isLate,
    required this.submittedAt,
    required this.submittedAtWib,
    required this.returnedAt,
    required this.resubmitAllowed,
    required this.resubmitDeadlineAt,
  });
}

class AssignmentDetailData {
  final int id;
  final int courseId;
  final int moduleId;
  final String code;
  final String title;
  final String instructions;
  final String status;
  final bool isRequired;
  final double maxScore;
  final double passingScore;
  final double weight;
  final List<String> allowedMimes;
  final int maxFiles;
  final int maxFileBytes;
  final bool requiresText;
  final bool requiresAttachment;
  final DateTime? dueAt;
  final String? dueAtWib;
  final bool lateSubmissionAllowed;
  final DateTime? lateUntil;
  final bool canSubmit;
  final String studentState;
  final AssignmentDraftData draft;
  final AssignmentSubmissionData? latestSubmission;
  final List<AssignmentSubmissionData> submissionHistory;

  const AssignmentDetailData({
    required this.id,
    required this.courseId,
    required this.moduleId,
    required this.code,
    required this.title,
    required this.instructions,
    required this.status,
    required this.isRequired,
    required this.maxScore,
    required this.passingScore,
    required this.weight,
    required this.allowedMimes,
    required this.maxFiles,
    required this.maxFileBytes,
    required this.requiresText,
    required this.requiresAttachment,
    required this.dueAt,
    required this.dueAtWib,
    required this.lateSubmissionAllowed,
    required this.lateUntil,
    required this.canSubmit,
    required this.studentState,
    required this.draft,
    required this.latestSubmission,
    required this.submissionHistory,
  });
}

class CourseGradeItemData {
  final String key;
  final String kind;
  final int id;
  final int? moduleId;
  final String title;
  final bool isRequired;
  final double maxScore;
  final double passingScore;
  final double weight;
  final String status;
  final double? score;
  final double? scorePercent;
  final bool isPassed;
  final bool isLate;

  const CourseGradeItemData({
    required this.key,
    required this.kind,
    required this.id,
    required this.moduleId,
    required this.title,
    required this.isRequired,
    required this.maxScore,
    required this.passingScore,
    required this.weight,
    required this.status,
    required this.score,
    required this.scorePercent,
    required this.isPassed,
    required this.isLate,
  });
}

class CourseGradesData {
  final int courseId;
  final String courseTitle;
  final double? weightedScorePercent;
  final int publishedCount;
  final int pendingCount;
  final int returnedCount;
  final int notSubmittedCount;
  final int totalAssessments;
  final List<CourseGradeItemData> items;

  const CourseGradesData({
    required this.courseId,
    required this.courseTitle,
    required this.weightedScorePercent,
    required this.publishedCount,
    required this.pendingCount,
    required this.returnedCount,
    required this.notSubmittedCount,
    required this.totalAssessments,
    required this.items,
  });
}

class AssignmentRepository {
  final ApiClient api;
  AssignmentRepository({ApiClient? api})
    : api = api ?? ApiClient(dio: Dio());

  Future<T> _guard<T>(Future<T> Function() action) async {
    final version = SessionManager.sessionVersion;
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null) {
      throw const AssignmentFailure('Silakan masuk kembali untuk melanjutkan.');
    }
    try {
      final result = await action();
      if (version != SessionManager.sessionVersion ||
          !SessionManager.isLoggedIn.value) {
        throw const AssignmentFailure('Sesi telah berubah.');
      }
      return result;
    } on AssignmentFailure {
      rethrow;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      if (code == 401 && version == SessionManager.sessionVersion) {
        await SessionManager.logout(revoke: false);
      }
      final serverMessage = _extractErrorMessage(e.response?.data);
      throw AssignmentFailure(
        switch (code) {
          401 => 'Sesi berakhir. Silakan masuk kembali.',
          403 =>
            serverMessage ??
                'Tugas belum terbuka. Selesaikan prasyarat terlebih dahulu.',
          404 => 'Tugas tidak tersedia atau belum diterbitkan.',
          409 =>
            serverMessage ??
                'Status tugas telah berubah di server. Muat ulang halaman.',
          422 =>
            serverMessage ??
                'Isian atau lampiran tugas belum memenuhi syarat.',
          429 => 'Terlalu banyak permintaan. Tunggu sebentar lalu coba lagi.',
          _ =>
            serverMessage ??
                'Gagal terhubung ke server tugas. Coba lagi.',
        },
        retryable: code == null || code >= 500 || code == 429,
        statusCode: code,
      );
    } catch (_) {
      throw const AssignmentFailure('Data tugas dari server tidak valid.');
    }
  }

  Future<AssignmentDetailData> detail(int assignmentId) => _guard(() async {
    if (assignmentId < 1) throw const FormatException();
    final res = await api.get('/lms/assignments/$assignmentId');
    return _parseDetail(_data(res.data), assignmentId);
  });

  Future<AssignmentDetailData> saveDraft(
    int assignmentId, {
    required String requestId,
    int? expectedVersion,
    required String textBody,
    required List<String> uploadIds,
  }) => _guard(() async {
    if (assignmentId < 1 || requestId.trim().isEmpty) {
      throw const FormatException();
    }
    final payload = <String, dynamic>{
      'request_id': requestId,
      'text_body': textBody,
      'upload_ids': uploadIds,
    };
    if (expectedVersion != null) {
      payload['expected_version'] = expectedVersion;
    }
    final res = await api.put(
      '/lms/assignments/$assignmentId/draft',
      data: payload,
    );
    return _parseDetail(_data(res.data), assignmentId);
  });

  Future<AssignmentDetailData> submit(
    int assignmentId, {
    required String requestId,
    String? textBody,
    List<String>? uploadIds,
  }) => _guard(() async {
    if (assignmentId < 1 || requestId.trim().isEmpty) {
      throw const FormatException();
    }
    final payload = <String, dynamic>{'request_id': requestId};
    if (textBody != null) payload['text_body'] = textBody;
    if (uploadIds != null) payload['upload_ids'] = uploadIds;
    final res = await api.post(
      '/lms/assignments/$assignmentId/submit',
      data: payload,
    );
    return _parseDetail(_data(res.data), assignmentId);
  });

  Future<AssignmentFileItem> uploadAttachment({
    required String fileName,
    required Uint8List bytes,
    String? mimeType,
  }) => _guard(() async {
    if (fileName.trim().isEmpty || bytes.isEmpty) {
      throw const AssignmentFailure('Berkas lampiran tidak boleh kosong.');
    }
    final form = FormData.fromMap({
      'purpose': 'assignment_submission',
      'file': MultipartFile.fromBytes(bytes, filename: fileName),
    });
    final res = await api.post('/lms/uploads', data: form);
    return _parseUploadFile(_data(res.data));
  });

  Future<AssignmentFileItem> checkUploadStatus(String uploadId) =>
      _guard(() async {
        if (uploadId.trim().isEmpty) throw const FormatException();
        final res = await api.get('/lms/uploads/$uploadId');
        return _parseUploadFile(_data(res.data));
      });

  Future<CourseGradesData> courseGrades(int courseId) => _guard(() async {
    if (courseId < 1) throw const FormatException();
    final res = await api.get('/lms/courses/$courseId/grades');
    return _parseCourseGrades(_data(res.data), courseId);
  });

  static Map<String, dynamic> _data(dynamic raw) {
    final map = Map<String, dynamic>.from(raw as Map);
    if (map['success'] != true || map['data'] is! Map) {
      throw const FormatException();
    }
    return Map<String, dynamic>.from(map['data'] as Map);
  }

  static AssignmentDetailData _parseDetail(
    Map<String, dynamic> d,
    int expectedId,
  ) {
    final id = _id(d['id']);
    if (id != expectedId || d.containsKey('rubric')) {
      throw const FormatException();
    }
    final state = _str(d['student_state']);
    if (![
      'not_started',
      'draft',
      'submitted',
      'returned',
      'graded',
    ].contains(state)) {
      throw const FormatException();
    }
    final status = _str(d['status']);
    if (!['published', 'closed'].contains(status)) {
      throw const FormatException();
    }
    final draftMap = Map<String, dynamic>.from(d['draft'] as Map);
    final draftFiles = (draftMap['files'] as List? ?? const [])
        .map((f) => _parseUploadFile(Map<String, dynamic>.from(f as Map)))
        .toList(growable: false);
    final uploadIds = (draftMap['upload_ids'] as List? ?? const [])
        .map((e) => _str(e))
        .toList(growable: false);

    final draft = AssignmentDraftData(
      textBody: draftMap['text_body'] as String? ?? '',
      uploadIds: uploadIds,
      files: draftFiles,
      version: _int(draftMap['version'], min: 1),
      allowResubmit: _bool(draftMap['allow_resubmit']),
      resubmitDeadlineAt: _dt(draftMap['resubmit_deadline_at']),
      lastReturnFeedback: draftMap['last_return_feedback'] as String?,
      updatedAt: _dt(draftMap['updated_at']),
    );

    final latest = d['latest_submission'] == null
        ? null
        : _parseSubmission(
            Map<String, dynamic>.from(d['latest_submission'] as Map),
            id,
          );
    final history = (d['submission_history'] as List? ?? const [])
        .map(
          (item) => _parseSubmission(
            Map<String, dynamic>.from(item as Map),
            id,
          ),
        )
        .toList(growable: false);

    return AssignmentDetailData(
      id: id,
      courseId: _id(d['course_id']),
      moduleId: _id(d['module_id']),
      code: _str(d['code']),
      title: _str(d['title']),
      instructions: _str(d['instructions']),
      status: status,
      isRequired: _bool(d['is_required']),
      maxScore: _num(d['max_score'], min: 1, max: 1000),
      passingScore: _num(d['passing_score'], min: 0, max: 100),
      weight: _num(d['weight'], min: 0, max: 100),
      allowedMimes: (d['allowed_mimes'] as List? ?? const [])
          .map((e) => _str(e))
          .toList(growable: false),
      maxFiles: _int(d['max_files'], min: 1, max: 10),
      maxFileBytes: _int(d['max_file_bytes'], min: 1024),
      requiresText: _bool(d['requires_text']),
      requiresAttachment: _bool(d['requires_attachment']),
      dueAt: _dt(d['due_at']),
      dueAtWib: d['due_at_wib'] as String?,
      lateSubmissionAllowed: _bool(d['late_submission_allowed']),
      lateUntil: _dt(d['late_until']),
      canSubmit: _bool(d['can_submit']),
      studentState: state,
      draft: draft,
      latestSubmission: latest,
      submissionHistory: history,
    );
  }

  static AssignmentSubmissionData _parseSubmission(
    Map<String, dynamic> s,
    int expectedAssignmentId,
  ) {
    final assignmentId = _id(s['assignment_id']);
    if (assignmentId != expectedAssignmentId ||
        s.containsKey('draft_score') ||
        s.containsKey('assignment_snapshot')) {
      throw const FormatException();
    }
    final subStatus = _str(s['status']);
    final gradeStatus = _str(s['grade_status']);
    if (!['submitted', 'returned', 'graded'].contains(subStatus) ||
        !['pending_review', 'published', 'returned'].contains(gradeStatus)) {
      throw const FormatException();
    }
    final score = s['score'] == null
        ? null
        : _num(s['score'], min: 0, max: 1000);
    final scorePercent = s['score_percent'] == null
        ? null
        : _num(s['score_percent'], min: 0, max: 100);
    if (gradeStatus != 'published' && (score != null || scorePercent != null)) {
      throw const FormatException();
    }
    final files = (s['files'] as List? ?? const [])
        .map(
          (f) => _parseSubmissionFile(Map<String, dynamic>.from(f as Map)),
        )
        .toList(growable: false);

    return AssignmentSubmissionData(
      id: _id(s['id']),
      assignmentId: assignmentId,
      version: _int(s['version'], min: 1),
      receiptCode: _str(s['receipt_code']),
      textBody: s['text_body'] as String?,
      files: files,
      status: subStatus,
      gradeStatus: gradeStatus,
      score: score,
      scorePercent: scorePercent,
      isPassed: _bool(s['is_passed']),
      feedback: s['feedback'] as String?,
      isLate: _bool(s['is_late']),
      submittedAt: _dt(s['submitted_at']),
      submittedAtWib: s['submitted_at_wib'] as String?,
      returnedAt: _dt(s['returned_at']),
      resubmitAllowed: _bool(s['resubmit_allowed']),
      resubmitDeadlineAt: _dt(s['resubmit_deadline_at']),
    );
  }

  static AssignmentFileItem _parseUploadFile(Map<String, dynamic> f) {
    final status = _str(f['status']);
    if (!['quarantine', 'scanning', 'ready', 'rejected'].contains(status) ||
        f.containsKey('path')) {
      throw const FormatException();
    }
    return AssignmentFileItem(
      id: _str(f['id']),
      originalName: _str(f['original_name']),
      mimeType: _str(f['mime_type']),
      sizeBytes: _int(f['size_bytes'], min: 1),
      status: status,
      reason: f['reason'] as String?,
      pageCount: f['page_count'] == null
          ? null
          : _int(f['page_count'], min: 1),
    );
  }

  static AssignmentFileItem _parseSubmissionFile(Map<String, dynamic> f) {
    if (f.containsKey('storage_path') || f.containsKey('path')) {
      throw const FormatException();
    }
    return AssignmentFileItem(
      id: _str(f['upload_id']),
      originalName: _str(f['original_name']),
      mimeType: _str(f['mime_type']),
      sizeBytes: _int(f['size_bytes'], min: 1),
      status: 'ready',
      pageCount: f['page_count'] == null
          ? null
          : _int(f['page_count'], min: 1),
      downloadUrl: f['download_url'] as String?,
    );
  }

  static CourseGradesData _parseCourseGrades(
    Map<String, dynamic> d,
    int expectedCourseId,
  ) {
    final course = Map<String, dynamic>.from(d['course'] as Map);
    final courseId = _id(course['id']);
    if (courseId != expectedCourseId) throw const FormatException();
    final summary = Map<String, dynamic>.from(d['summary'] as Map);
    final itemsRaw = d['items'] as List? ?? const [];
    final items = itemsRaw.map((raw) {
      final item = Map<String, dynamic>.from(raw as Map);
      if (item.containsKey('draft_score') ||
          item.containsKey('has_draft_grade')) {
        throw const FormatException();
      }
      final status = _str(item['status']);
      if (![
        'not_submitted',
        'pending_review',
        'returned',
        'published',
      ].contains(status)) {
        throw const FormatException();
      }
      final score = item['score'] == null
          ? null
          : _num(item['score'], min: 0, max: 1000);
      final scorePercent = item['score_percent'] == null
          ? null
          : _num(item['score_percent'], min: 0, max: 100);
      if (status != 'published' && (score != null || scorePercent != null)) {
        throw const FormatException();
      }
      return CourseGradeItemData(
        key: _str(item['key']),
        kind: _str(item['kind']),
        id: _id(item['id']),
        moduleId: item['module_id'] == null ? null : _id(item['module_id']),
        title: _str(item['title']),
        isRequired: _bool(item['is_required']),
        maxScore: _num(item['max_score'], min: 1, max: 1000),
        passingScore: _num(item['passing_score'], min: 0, max: 100),
        weight: _num(item['weight'], min: 0, max: 100),
        status: status,
        score: score,
        scorePercent: scorePercent,
        isPassed: _bool(item['is_passed']),
        isLate: _bool(item['is_late']),
      );
    }).toList(growable: false);

    return CourseGradesData(
      courseId: courseId,
      courseTitle: _str(course['title']),
      weightedScorePercent: summary['weighted_score_percent'] == null
          ? null
          : _num(summary['weighted_score_percent'], min: 0, max: 100),
      publishedCount: _int(summary['published_count'], min: 0),
      pendingCount: _int(summary['pending_count'], min: 0),
      returnedCount: _int(summary['returned_count'], min: 0),
      notSubmittedCount: _int(summary['not_submitted_count'], min: 0),
      totalAssessments: _int(summary['total_assessments'], min: 0),
      items: items,
    );
  }

  static String? _extractErrorMessage(dynamic raw) {
    if (raw is Map) {
      if (raw['errors'] is Map) {
        final errors = raw['errors'] as Map;
        for (final val in errors.values) {
          if (val is List && val.isNotEmpty && val.first is String) {
            return val.first as String;
          }
        }
      }
      if (raw['message'] is String &&
          (raw['message'] as String).trim().isNotEmpty) {
        return raw['message'] as String;
      }
    }
    return null;
  }

  static int _id(dynamic v) => _int(v, min: 1);
  static int _int(dynamic v, {required int min, int max = 1000000000}) {
    if (v is! int || v < min || v > max) throw const FormatException();
    return v;
  }

  static double _num(dynamic v, {required double min, required double max}) {
    if (v is! num || !v.isFinite || v < min || v > max) {
      throw const FormatException();
    }
    return v.toDouble();
  }

  static String _str(dynamic v) {
    if (v is! String || v.trim().isEmpty) throw const FormatException();
    return v;
  }

  static bool _bool(dynamic v) {
    if (v is! bool) throw const FormatException();
    return v;
  }

  static DateTime? _dt(dynamic v) {
    if (v == null) return null;
    if (v is! String || v.trim().isEmpty) throw const FormatException();
    return DateTime.parse(v);
  }
}

