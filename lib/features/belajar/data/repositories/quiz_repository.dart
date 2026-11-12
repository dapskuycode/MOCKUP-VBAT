import 'package:dio/dio.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/session_manager.dart';

class QuizFailure implements Exception {
  final String message;
  final bool retryable;
  const QuizFailure(this.message, {this.retryable = false});
}

class QuizOption {
  final String label;
  final String value;
  const QuizOption(this.label, this.value);
}

class QuizQuestionData {
  final int id;
  final String text;
  final String type;
  final int points;
  final List<QuizOption> options;
  const QuizQuestionData(
    this.id,
    this.text,
    this.options, {
    this.type = 'mcq',
    this.points = 1,
  });
}

class QuizAttemptData {
  final int id, quizId, version, passingScore, maxAttempts;
  final String title, status;
  final DateTime serverTime;
  final DateTime? deadline;
  final double? score;
  final int? timeLimitMinutes;
  final String gradeStatus, gradingPolicy;
  final List<Map<String, dynamic>> feedback;
  final bool passed;
  final List<QuizQuestionData> questions;
  final Map<int, String?> answers;
  final Set<int> flagged;
  bool get active => status == 'active';
  const QuizAttemptData({
    required this.id,
    required this.quizId,
    required this.version,
    required this.title,
    required this.status,
    required this.serverTime,
    required this.deadline,
    required this.score,
    required this.gradeStatus,
    required this.gradingPolicy,
    required this.feedback,
    required this.passed,
    required this.questions,
    required this.answers,
    required this.flagged,
    required this.passingScore,
    required this.maxAttempts,
    required this.timeLimitMinutes,
  });
}

class QuizOverview {
  final int id, passingScore, maxAttempts;
  final int? timeLimitMinutes, remaining;
  final double? bestScore;
  final String gradingPolicy;
  final String title;
  final bool canStart, passed;
  final QuizAttemptData? attempt;
  const QuizOverview(
    this.id,
    this.title,
    this.passingScore,
    this.maxAttempts,
    this.timeLimitMinutes,
    this.remaining,
    this.bestScore,
    this.canStart,
    this.passed,
    this.attempt,
    this.gradingPolicy,
  );
}

class QuizRepository {
  final ApiClient api;
  QuizRepository(this.api);

  Future<QuizOverview> overview(int quizId) async {
    final data = await _request('/lms/quizzes/$quizId');
    final quiz = _map(data['quiz']);
    if (_int(quiz['id']) != quizId ||
        !['highest', 'latest', 'average'].contains(quiz['grading_policy']) ||
        data['can_start'] is! bool ||
        data['passed'] is! bool) {
      throw const QuizFailure('Data kuis tidak valid.');
    }
    final attempt = data['attempt'] == null
        ? null
        : _attempt(_map(data['attempt']), quizId);
    return QuizOverview(
      quizId,
      _text(quiz['title']),
      _int(quiz['passing_score'], min: 0, max: 100),
      _int(quiz['max_attempts'], min: 0, max: 10),
      _nullableInt(quiz['time_limit_minutes'], 1, 240),
      _nullableInt(data['remaining_attempts'], 0, 10),
      _score(data['best_score']),
      data['can_start'] as bool,
      data['passed'] as bool,
      attempt,
      quiz['grading_policy'] as String,
    );
  }

  Future<QuizAttemptData> start(int quizId, String requestId) async => _attempt(
    await _request(
      '/lms/quizzes/$quizId/attempts',
      body: {'request_id': requestId},
    ),
    quizId,
  );
  Future<QuizAttemptData> read(int quizId, int id) async =>
      _attempt(await _request('/lms/attempts/$id'), quizId, id: id);
  Future<QuizAttemptData> mutate(
    int quizId,
    int id,
    String operation,
    Map<String, dynamic> body,
  ) async {
    final value = _attempt(
      await _request('/lms/attempts/$id/$operation', body: body),
      quizId,
      id: id,
    );
    if (value.active &&
        value.version != (body['expected_version'] as int) + 1) {
      throw const QuizFailure(
        'Attempt berubah di sesi lain. Muat ulang untuk meninjau jawaban.',
      );
    }
    return value;
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final version = SessionManager.sessionVersion;
    if (!SessionManager.isLoggedIn.value ||
        SessionManager.currentToken == null) {
      throw const QuizFailure('Silakan masuk kembali.');
    }
    try {
      final response = body == null
          ? await api.get(path)
          : await api.post(path, data: body);
      if (version != SessionManager.sessionVersion ||
          !SessionManager.isLoggedIn.value) {
        throw const QuizFailure('Sesi akun berubah. Buka ulang kuis.');
      }
      final envelope = _map(response.data);
      if (envelope['success'] != true) throw const FormatException();
      return _map(envelope['data']);
    } on QuizFailure {
      rethrow;
    } on DioException catch (e) {
      if (version != SessionManager.sessionVersion) {
        throw const QuizFailure('Sesi akun berubah.');
      }
      final status = e.response?.statusCode;
      if (status == 401) await SessionManager.logout(revoke: false);
      final retryable = status == null || status == 429 || status >= 500;
      throw QuizFailure(
        retryable
            ? 'Belum tersimpan. Periksa koneksi lalu coba lagi.'
            : status == 409
            ? 'Attempt berubah atau batas percobaan tercapai. Muat ulang kuis.'
            : 'Kuis tidak tersedia, prasyarat belum selesai, atau akses berakhir.',
        retryable: retryable,
      );
    } catch (_) {
      throw const QuizFailure('Respons kuis tidak valid. Muat ulang kuis.');
    }
  }

  QuizAttemptData _attempt(Map<String, dynamic> d, int quizId, {int? id}) {
    try {
      if (_int(d['quiz_id']) != quizId ||
          (id != null && _int(d['id']) != id) ||
          ![
            'active',
            'submitted',
            'expired',
            'invalidated',
          ].contains(d['status']) ||
          !['highest', 'latest', 'average'].contains(d['grading_policy']) ||
          d['passed'] is! bool) {
        throw const FormatException();
      }
      final questions = <QuizQuestionData>[];
      final ids = <int>{};
      for (final item in d['questions'] as List) {
        final q = _map(item);
        final qid = _int(q['id']);
        final type = q['question_type'] as String? ?? 'mcq';
        if (!['mcq', 'short_answer', 'case_study'].contains(type) ||
            !ids.add(qid) ||
            q.containsKey('correct_answer') ||
            q.containsKey('answer_aliases') ||
            q.containsKey('rubric')) {
          throw const FormatException();
        }
        final options = <QuizOption>[];
        final values = <String>{};
        for (final raw in q['options'] as List) {
          final option = _map(raw);
          final value = _text(option['value']);
          if (!values.add(value)) throw const FormatException();
          options.add(QuizOption(_text(option['label']), value));
        }
        if ((type == 'mcq' && (options.length < 2 || options.length > 6)) ||
            (type != 'mcq' && options.isNotEmpty)) {
          throw const FormatException();
        }
        questions.add(
          QuizQuestionData(
            qid,
            _text(q['question_text']),
            List.unmodifiable(options),
            type: type,
            points: _int(q['points'], max: 1000),
          ),
        );
      }
      if (questions.isEmpty || questions.length > 100) {
        throw const FormatException();
      }
      final answers = <int, String?>{};
      for (final entry in _map(d['answers']).entries) {
        final qid = int.parse(entry.key);
        final q = questions.singleWhere((q) => q.id == qid);
        final value = entry.value as String?;
        if (value != null &&
            (q.type == 'mcq'
                ? !q.options.any((o) => o.value == value)
                : value.length > 5000)) {
          throw const FormatException();
        }
        answers[qid] = value;
      }
      final flagged = (d['flagged_question_ids'] as List? ?? const [])
          .map((v) => _int(v))
          .toSet();
      if (!ids.containsAll(flagged)) throw const FormatException();
      final status = d['status'] as String;
      final score = _score(d['score']);
      final gradeStatus =
          d['grade_status'] as String? ??
          (score == null ? 'none' : 'published');
      if (!['none', 'pending_review', 'published'].contains(gradeStatus) ||
          (gradeStatus == 'pending_review' &&
              (score != null || d['passed'] == true))) {
        throw const FormatException();
      }
      if ((status == 'active' && (score != null || d['passed'] == true)) ||
          (['submitted', 'expired'].contains(status) &&
              score == null &&
              gradeStatus != 'pending_review')) {
        throw const FormatException();
      }
      final feedback = (d['feedback'] as List? ?? const [])
          .map((raw) {
            final value = _map(raw);
            final question = questions.singleWhere(
              (q) => q.id == _int(value['question_id']),
            );
            final points = value['points'];
            if (points is! num ||
                !points.isFinite ||
                points < 0 ||
                points > question.points ||
                value['feedback'] is! String) {
              throw const FormatException();
            }
            return value;
          })
          .toList(growable: false);
      if (gradeStatus != 'published' && feedback.isNotEmpty) {
        throw const FormatException();
      }
      return QuizAttemptData(
        id: _int(d['id']),
        quizId: quizId,
        version: _int(d['version'], min: 0),
        title: _text(d['title']),
        status: status,
        serverTime: DateTime.parse(d['server_time'] as String).toUtc(),
        deadline: d['deadline_at'] == null
            ? null
            : DateTime.parse(d['deadline_at'] as String).toUtc(),
        score: score,
        gradeStatus: gradeStatus,
        gradingPolicy: d['grading_policy'] as String,
        feedback: feedback,
        passed: d['passed'] as bool,
        questions: List.unmodifiable(questions),
        answers: Map.unmodifiable(answers),
        flagged: Set.unmodifiable(flagged),
        passingScore: _int(d['passing_score'], min: 0, max: 100),
        maxAttempts: _int(d['max_attempts'], min: 0, max: 10),
        timeLimitMinutes: _nullableInt(d['time_limit_minutes'], 1, 240),
      );
    } catch (_) {
      throw const QuizFailure('Data attempt tidak valid. Muat ulang kuis.');
    }
  }

  static double? _score(dynamic v) {
    if (v == null) return null;
    if (v is! num || !v.isFinite || v < 0 || v > 100) {
      throw const FormatException();
    }
    return v.toDouble();
  }

  static Map<String, dynamic> _map(dynamic v) =>
      Map<String, dynamic>.from(v as Map);
  static int _int(dynamic v, {int min = 1, int max = 2147483647}) {
    if (v is! int || v < min || v > max) throw const FormatException();
    return v;
  }

  static int? _nullableInt(dynamic v, int min, int max) =>
      v == null ? null : _int(v, min: min, max: max);
  static String _text(dynamic v) {
    if (v is! String || v.trim().isEmpty) throw const FormatException();
    return v;
  }
}
