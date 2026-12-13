import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_pool.dart';

class _FakePlayer {
  int disposeCount = 0;
}

/// BUG-002: pool membatasi jumlah pemutar video aktif.
void main() {
  test('pool_keeps_at_most_one_active_controller', () {
    final players = <_FakePlayer>[];
    var evicted = 0;
    final pool = VideoPreviewPool<_FakePlayer>(
      maxActive: 1,
      disposer: (p) async => p.disposeCount++,
    );

    for (var i = 0; i < 12; i++) {
      pool.acquire(Object(), () {
        final p = _FakePlayer();
        players.add(p);
        return p;
      }, onEvicted: () => evicted++);
    }

    expect(pool.activeCount, 1);
    expect(players.where((p) => p.disposeCount == 1).length, 11);
    expect(players.last.disposeCount, 0);
    expect(evicted, 11);
  });

  test('release_disposes_and_frees_slot', () async {
    final pool = VideoPreviewPool<_FakePlayer>(
      maxActive: 1,
      disposer: (p) async => p.disposeCount++,
    );
    final owner = Object();
    final player = pool.acquire(owner, _FakePlayer.new, onEvicted: () {});

    expect(identical(pool.acquire(owner, _FakePlayer.new, onEvicted: () {}), player), isTrue);
    await pool.release(owner);

    expect(pool.activeCount, 0);
    expect(player.disposeCount, 1);
    await pool.release(owner); // releasing twice is a no-op
    expect(player.disposeCount, 1);
  });
}
