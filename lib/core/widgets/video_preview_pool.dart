import 'package:flutter/foundation.dart';
import 'package:video_player/video_player.dart';

/// Caps how many video players exist at once (BUG-002: OutOfMemoryError when
/// every preview card created its own controller). When full, the oldest
/// owner is evicted: its value is disposed and its [onEvicted] is called.
class VideoPreviewPool<T> {
  VideoPreviewPool({required this.maxActive, required this.disposer});

  final int maxActive;
  final Future<void> Function(T) disposer;

  // Insertion-ordered, so the first key is the oldest owner.
  final Map<Object, ({T value, VoidCallback onEvicted})> _active = {};

  int get activeCount => _active.length;

  T acquire(Object owner, T Function() create, {required VoidCallback onEvicted}) {
    final existing = _active[owner];
    if (existing != null) return existing.value;
    while (_active.length >= maxActive) {
      final oldest = _active.remove(_active.keys.first)!;
      disposer(oldest.value);
      oldest.onEvicted();
    }
    final value = create();
    _active[owner] = (value: value, onEvicted: onEvicted);
    return value;
  }

  Future<void> release(Object owner) async {
    final entry = _active.remove(owner);
    if (entry != null) await disposer(entry.value);
  }
}

final videoPreviewPool = VideoPreviewPool<VideoPlayerController>(
  maxActive: 1,
  disposer: (c) => c.dispose(),
);
