import 'package:flutter/foundation.dart';
import '../../../../core/utils/session_manager.dart';
import '../../data/repositories/playback_repository.dart';

class PlaybackTracker extends ChangeNotifier {
  final PlaybackRepository repository;
  final int materialId;
  final int _accountVersion = SessionManager.sessionVersion;
  String _requestId = playbackRequestId();
  PlaybackSnapshot? snapshot;
  PlaybackFailure? failure;
  Map<String, dynamic>? _pending;
  bool busy = false;
  bool _closed = false;
  bool get _current =>
      !_closed && _accountVersion == SessionManager.sessionVersion;
  bool get canPlay => _current && snapshot != null && failure == null && !busy;
  bool get hasPending => _pending != null;

  PlaybackTracker(this.repository, this.materialId);

  Future<void> start({bool fresh = false}) async {
    if (!_current || busy) return;
    if (fresh) {
      _requestId = playbackRequestId();
      _pending = null;
    }
    await _run(() async {
      final result = await repository.start(materialId, _requestId);
      if (_current) snapshot = result;
    });
  }

  Future<void> report(double position, String state) async {
    if (!canPlay || _pending != null || !position.isFinite || position < 0) {
      return;
    }
    _pending = Map.unmodifiable({
      'event_id': playbackRequestId(),
      'sequence': snapshot!.sequence + 1,
      'position_seconds': position,
      'state': state,
    });
    await retry();
  }

  Future<void> retry() async {
    if (!_current || busy || snapshot == null || _pending == null) return;
    final session = snapshot!;
    final event = _pending!;
    await _run(() async {
      final response = await repository.event(session, event);
      if (_current) {
        snapshot = response;
        _pending = null;
      }
    });
  }

  Future<void> _run(Future<void> Function() action) async {
    busy = true;
    failure = null;
    notifyListeners();
    try {
      await action();
    } on PlaybackFailure catch (e) {
      if (_current) failure = e;
    } finally {
      if (_current) {
        busy = false;
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }
}
