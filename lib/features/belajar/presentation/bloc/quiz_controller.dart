import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/utils/session_manager.dart';
import '../../data/repositories/playback_repository.dart'
    show playbackRequestId;
import '../../data/repositories/quiz_repository.dart';

class QuizController extends ChangeNotifier {
  final QuizRepository repository;
  final int quizId;
  final int _accountVersion = SessionManager.sessionVersion;
  QuizOverview? overview;
  QuizAttemptData? attempt;
  Map<int, String?> selected = {};
  Set<int> flagged = {};
  QuizFailure? failure;
  int answerEpoch = 0;
  bool busy = false;
  bool _closed = false;
  bool _submitWanted = false;
  String? _operation;
  Map<String, dynamic>? _body;
  Timer? _debounce;
  final Stopwatch _clock = Stopwatch();
  bool get current =>
      !_closed && _accountVersion == SessionManager.sessionVersion;
  bool get canAnswer =>
      current &&
      attempt?.active == true &&
      failure == null &&
      !_submitWanted &&
      _operation != 'read' &&
      !deadlineReached;
  bool get dirty =>
      attempt != null &&
      (!mapEquals(selected, attempt!.answers) ||
          !setEquals(flagged, attempt!.flagged));
  bool get hasPending => _operation != null;
  bool get deadlineReached =>
      remainingSeconds != null && remainingSeconds! <= 0;
  int? get remainingSeconds {
    if (attempt?.deadline == null) return null;
    return (attempt!.deadline!
                .difference(attempt!.serverTime.add(_clock.elapsed))
                .inMilliseconds /
            1000)
        .ceil();
  }

  QuizController(this.repository, this.quizId) {
    SessionManager.isLoggedIn.addListener(_accountChanged);
  }

  void _accountChanged() {
    if (!current || !SessionManager.isLoggedIn.value) {
      _debounce?.cancel();
      busy = false;
      overview = null;
      attempt = null;
      selected = {};
      flagged = {};
      _operation = null;
      _body = null;
      failure = const QuizFailure(
        'Sesi akun berubah. Silakan masuk dan buka ulang kuis.',
      );
      notifyListeners();
    }
  }

  Future<void> load() async {
    if (!current || busy) return;
    _submitWanted = false;
    _operation = 'overview';
    _body = null;
    await _perform();
  }

  Future<void> start() async {
    if (!current || busy || overview?.canStart != true) return;
    _operation = 'start';
    _body = {'request_id': playbackRequestId()};
    await _perform();
  }

  void choose(int id, String? value) {
    if (!canAnswer ||
        !attempt!.questions.any(
          (q) =>
              q.id == id &&
              (value == null ||
                  (q.type == 'mcq'
                      ? q.options.any((o) => o.value == value)
                      : value.length <= 5000)),
        )) {
      return;
    }
    selected = {...selected, id: value};
    if (value == null) answerEpoch++;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), flush);
    notifyListeners();
  }

  void toggleFlag(int id) {
    if (!canAnswer || !attempt!.questions.any((q) => q.id == id)) return;
    flagged = {...flagged};
    if (!flagged.add(id)) flagged.remove(id);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), flush);
    notifyListeners();
  }

  Future<void> submit() async {
    if (!current || busy || failure != null || attempt?.active != true) return;
    _submitWanted = true;
    await flush();
  }

  Future<void> flush() async {
    _debounce?.cancel();
    if (!current || busy || failure != null || _operation != null) return;
    while (current && attempt?.active == true && failure == null) {
      if (dirty) {
        _operation = 'answers';
        _body = {
          'request_id': playbackRequestId(),
          'expected_version': attempt!.version,
          'flagged_question_ids': flagged.toList()..sort(),
          'answers': selected.entries
              .map((e) => {'question_id': e.key, 'value': e.value})
              .toList(),
        };
      } else if (_submitWanted) {
        _operation = 'submit';
        _body = {
          'request_id': playbackRequestId(),
          'expected_version': attempt!.version,
        };
      } else {
        break;
      }
      await _perform();
    }
  }

  Future<void> retry() async {
    if (!current || busy || failure?.retryable != true || _operation == null) {
      return;
    }
    await _perform();
    if (failure == null) await flush();
  }

  Future<void> refreshAccess() async {
    if (!current ||
        busy ||
        failure != null ||
        _operation != null ||
        attempt?.active != true) {
      return;
    }
    await flush();
    if (!current ||
        busy ||
        failure != null ||
        _operation != null ||
        attempt?.active != true) {
      return;
    }
    _operation = 'read';
    _body = null;
    await _perform();
  }

  Future<void> checkDeadline() async {
    if (!current ||
        busy ||
        failure != null ||
        _operation != null ||
        attempt?.active != true ||
        !deadlineReached) {
      return;
    }
    _operation = 'read';
    _body = null;
    await _perform();
  }

  Future<void> _perform() async {
    if (!current || busy || _operation == null) return;
    busy = true;
    failure = null;
    notifyListeners();
    final operation = _operation!;
    try {
      if (operation == 'overview') {
        final result = await repository.overview(quizId);
        if (!current) return;
        overview = result;
        attempt = result.attempt;
        selected = {...?result.attempt?.answers};
        answerEpoch++;
        flagged = {...?result.attempt?.flagged};
      } else {
        final result = operation == 'start'
            ? await repository.start(quizId, _body!['request_id'] as String)
            : operation == 'read'
            ? await repository.read(quizId, attempt!.id)
            : await repository.mutate(quizId, attempt!.id, operation, _body!);
        if (!current) return;
        attempt = result;
        if (!result.active) overview = null;
        if (operation == 'start' || operation == 'read' || !result.active) {
          selected = {...result.answers};
          answerEpoch++;
          flagged = {...result.flagged};
        }
      }
      _clock
        ..reset()
        ..start();
      _operation = null;
      _body = null;
      if (attempt?.active != true) _submitWanted = false;
    } on QuizFailure catch (e) {
      if (current) {
        failure = e;
      }
    } catch (_) {
      if (current) {
        failure = const QuizFailure('Data kuis tidak valid. Muat ulang kuis.');
      }
    } finally {
      if (current) {
        busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _closed = true;
    SessionManager.isLoggedIn.removeListener(_accountChanged);
    _debounce?.cancel();
    _clock.stop();
    super.dispose();
  }
}
