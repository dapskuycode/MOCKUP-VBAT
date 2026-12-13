import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

/// Caps how many video players exist at once (BUG-002: OutOfMemoryError when
/// every preview card created its own controller). When full, the oldest
/// owner is evicted: its value is disposed and its [onEvicted] is called.
///
/// It also coordinates which card plays (BUG-042): cards report their
/// visibility via [reportVisibility]; after [debounce] without new reports the
/// single most-visible eligible card is selected. An evicted card is blocked
/// until its visibility drops below the threshold, so two visible cards do not
/// keep stealing the slot from each other. Every pending dispose is awaited
/// before the winner is told to create its controller.
class VideoPreviewPool<T> {
  VideoPreviewPool({
    required this.maxActive,
    required this.disposer,
    this.debounce = Duration.zero,
  });

  final int maxActive;
  final Future<void> Function(T) disposer;
  final Duration debounce;

  // Insertion-ordered, so the first key is the oldest owner.
  final Map<Object, ({T value, VoidCallback onEvicted})> _active = {};
  final Map<Object, ({double fraction, VoidCallback onSelected})> _candidates = {};
  final Set<Object> _blocked = {};
  final Set<Future<void>> _pendingDisposals = {};
  Timer? _timer;
  bool _selecting = false;
  bool _selectAgain = false;

  int get activeCount => _active.length;

  T acquire(Object owner, T Function() create, {required VoidCallback onEvicted}) {
    final existing = _active[owner];
    if (existing != null) return existing.value;
    while (_active.length >= maxActive) {
      final oldest = _active.remove(_active.keys.first)!;
      _dispose(oldest.value);
      oldest.onEvicted();
    }
    final value = create();
    _active[owner] = (value: value, onEvicted: onEvicted);
    return value;
  }

  Future<void> release(Object owner) async {
    _candidates.remove(owner);
    _blocked.remove(owner);
    final entry = _active.remove(owner);
    if (entry == null) return;
    // The slot is free: cards evicted while still visible may compete again.
    _blocked.clear();
    if (_candidates.isNotEmpty) _scheduleSelection();
    await _dispose(entry.value);
  }

  /// Report [owner]'s visible fraction. At or above [threshold] it is a
  /// candidate (skipped while blocked after an eviction); below it, it stops
  /// being one and is unblocked. [onSelected] runs when it wins the slot.
  void reportVisibility(
    Object owner,
    double fraction, {
    required double threshold,
    required VoidCallback onSelected,
  }) {
    if (fraction < threshold) {
      _candidates.remove(owner);
      _blocked.remove(owner);
    } else {
      _candidates[owner] = (fraction: fraction, onSelected: onSelected);
    }
    _scheduleSelection();
  }

  void _scheduleSelection() {
    _timer?.cancel();
    _timer = Timer(debounce, _runSelection);
  }

  // Serializes selections: a report that lands mid-selection re-runs it after.
  Future<void> _runSelection() async {
    if (_selecting) {
      _selectAgain = true;
      return;
    }
    _selecting = true;
    try {
      do {
        _selectAgain = false;
        await _select();
      } while (_selectAgain);
    } finally {
      _selecting = false;
    }
  }

  Future<void> _select() async {
    final eligible = _candidates.entries.where((e) => !_blocked.contains(e.key));
    if (eligible.isEmpty) return;
    final winner = eligible
        .reduce((a, b) => b.value.fraction > a.value.fraction ? b : a)
        .key;
    if (_active.containsKey(winner)) return;

    while (_active.length >= maxActive) {
      final loser = _active.keys.first;
      final entry = _active.remove(loser)!;
      _blocked.add(loser); // keeps its report, so it can return once unblocked
      entry.onEvicted();
      _dispose(entry.value);
    }
    await Future.wait(_pendingDisposals.toList());

    // The winner may have scrolled away or been disposed while we waited.
    final current = _candidates[winner];
    if (current != null && !_blocked.contains(winner) && _active.length < maxActive) {
      current.onSelected();
    }
  }

  Future<void> _dispose(T value) {
    final done = disposer(value).catchError((Object e) {
      debugPrint('[VideoPreviewPool] dispose error: $e');
    });
    _pendingDisposals.add(done);
    done.whenComplete(() => _pendingDisposals.remove(done));
    return done;
  }
}

final videoPreviewPool = VideoPreviewPool<VideoPlayerController>(
  maxActive: 1,
  disposer: (c) => c.dispose(),
  debounce: const Duration(milliseconds: 300),
);
