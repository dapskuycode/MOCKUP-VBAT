import 'package:flutter/foundation.dart';
import '../../../../core/utils/session_manager.dart';
import '../../data/repositories/playback_repository.dart'
    show playbackRequestId;
import '../../data/repositories/reading_repository.dart';

class ReadingController extends ChangeNotifier {
  final ReadingRepository repository;
  final int materialId;
  final int _epoch = SessionManager.sessionVersion;
  final String _startKey = playbackRequestId();
  ReadingSnapshot? snapshot;
  Uint8List? bytes;
  ReadingFailure? failure;
  bool busy = false, rendered = false, _closed = false;
  int page = 1;
  Map<String, dynamic>? _pending;
  bool get current => !_closed && _epoch == SessionManager.sessionVersion;
  bool get canConfirm =>
      current &&
      rendered &&
      !busy &&
      failure == null &&
      snapshot != null &&
      page == snapshot!.pageCount &&
      snapshot!.resumePage == page &&
      snapshot!.reachedEnd &&
      !snapshot!.completed;
  bool get pending => _pending != null;
  ReadingController(this.repository, this.materialId) {
    SessionManager.isLoggedIn.addListener(_accountChanged);
  }
  void _accountChanged() {
    if (!current || !SessionManager.isLoggedIn.value) {
      bytes = null;
      snapshot = null;
      rendered = false;
      busy = false;
      _pending = null;
      failure = const ReadingFailure(
        'Sesi akun berubah. Buka kembali setelah masuk.',
      );
      notifyListeners();
    }
  }

  Future<void> load() async {
    if (!current || busy) return;
    await _run(() async {
      final doc = await repository.start(materialId, _startKey);
      if (current) {
        snapshot = doc.snapshot;
        bytes = doc.bytes;
        page = doc.snapshot.resumePage;
      }
    });
  }

  void ready(int pageCount) {
    if (!current || snapshot == null) return;
    if (pageCount != snapshot!.pageCount) {
      failure = const ReadingFailure(
        'Jumlah halaman tidak cocok dengan server.',
      );
      bytes = null;
      notifyListeners();
      return;
    }
    rendered = true;
    reportPage(page);
  }

  Future<void> reportPage(int value) async {
    if (!current ||
        snapshot == null ||
        value < 1 ||
        value > snapshot!.pageCount) {
      return;
    }
    page = value;
    if (!rendered || busy || failure != null || _pending != null) return;
    do {
      final target = page;
      _pending = Map.unmodifiable({
        'event_id': playbackRequestId(),
        'sequence': snapshot!.sequence + 1,
        'page': target,
        'confirm_read': false,
      });
      await _send();
      if (!current || failure != null || page == target) break;
    } while (true);
  }

  Future<void> confirm() async {
    if (!canConfirm) return;
    _pending = Map.unmodifiable({
      'event_id': playbackRequestId(),
      'sequence': snapshot!.sequence + 1,
      'page': page,
      'confirm_read': true,
    });
    await _send();
  }

  Future<void> retry() async {
    if (!current || busy || failure?.retryable != true) return;
    if (_pending == null) {
      await load();
      return;
    }
    await _send();
    if (failure == null && snapshot != null && snapshot!.resumePage != page) {
      await reportPage(page);
    }
  }

  void renderFailed() {
    failure = const ReadingFailure(
      'PDF tidak dapat dibaca. Buka ulang atau hubungi pengelola.',
    );
    bytes = null;
    rendered = false;
    notifyListeners();
  }

  Future<void> _send() async {
    if (!current || busy || snapshot == null || _pending == null) return;
    final body = _pending!;
    final session = snapshot!;
    await _run(() async {
      final result = await repository.event(session, body);
      if (current) {
        snapshot = result;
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
    } on ReadingFailure catch (e) {
      if (current) {
        failure = e;
        if (!e.retryable) bytes = null;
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
    bytes = null;
    SessionManager.isLoggedIn.removeListener(_accountChanged);
    super.dispose();
  }
}
