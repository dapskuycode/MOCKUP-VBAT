import 'dart:async';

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

  // BUG-042: koordinator memilih satu kartu paling terlihat.
  group('reportVisibility', () {
    const threshold = 0.6;
    const debounce = Duration(milliseconds: 300);
    late VideoPreviewPool<_FakePlayer> pool;
    late List<String> log;

    setUp(() {
      log = [];
      pool = VideoPreviewPool<_FakePlayer>(
        maxActive: 1,
        disposer: (p) async => p.disposeCount++,
        debounce: debounce,
      );
    });

    // Mirrors the widget: on selection, acquire the slot.
    void report(String owner, double fraction) {
      pool.reportVisibility(owner, fraction, threshold: threshold, onSelected: () {
        log.add('select $owner');
        pool.acquire(owner, _FakePlayer.new, onEvicted: () => log.add('evict $owner'));
      });
    }

    testWidgets('picks_most_visible_after_debounce', (tester) async {
      report('a', 0.7);
      report('b', 0.9);
      report('c', 0.5); // below threshold, never a candidate
      await tester.pump(const Duration(milliseconds: 299));
      expect(log, isEmpty);

      await tester.pump(const Duration(milliseconds: 1));
      expect(log, ['select b']);
      expect(pool.activeCount, 1);
    });

    testWidgets('new_report_restarts_debounce', (tester) async {
      report('a', 0.7);
      await tester.pump(const Duration(milliseconds: 200));
      report('a', 0.8);
      await tester.pump(const Duration(milliseconds: 200));
      expect(log, isEmpty);
      await tester.pump(const Duration(milliseconds: 100));
      expect(log, ['select a']);
    });

    testWidgets('evicted_card_waits_until_it_drops_below_threshold', (tester) async {
      report('a', 0.7);
      await tester.pump(debounce);
      report('b', 0.9);
      await tester.pump(debounce);
      expect(log, ['select a', 'evict a', 'select b']);

      // a becomes the most visible but is blocked: no ping-pong.
      report('a', 1.0);
      report('b', 0.65);
      await tester.pump(debounce);
      expect(log.length, 3);

      // a leaves, comes back, and b has since left the screen: a may play again.
      report('a', 0.1);
      report('b', 0.0);
      await pool.release('b');
      report('a', 0.8);
      await tester.pump(debounce);
      expect(log.last, 'select a');
      expect(pool.activeCount, 1);
    });

    testWidgets('blocked_visible_card_takes_over_when_active_leaves', (tester) async {
      report('a', 0.7);
      await tester.pump(debounce);
      report('b', 0.9);
      await tester.pump(debounce);
      expect(log, ['select a', 'evict a', 'select b']);

      // b scrolls away; a never left the screen and must not stay blocked.
      report('b', 0.0);
      await pool.release('b');
      await tester.pump(debounce);
      expect(log.last, 'select a');
      expect(pool.activeCount, 1);
    });

    testWidgets('winner_waits_for_pending_dispose', (tester) async {
      final pending = Completer<void>();
      pool = VideoPreviewPool<_FakePlayer>(
        maxActive: 1,
        disposer: (_) => pending.future,
        debounce: debounce,
      );
      report('a', 0.7);
      await tester.pump(debounce);
      report('b', 0.9);
      await tester.pump(debounce);
      expect(log, ['select a', 'evict a']); // b not created yet

      pending.complete();
      await tester.pump();
      expect(log.last, 'select b');
    });

    testWidgets('released_candidate_is_not_selected', (tester) async {
      report('a', 0.9);
      await pool.release('a'); // e.g. widget disposed before the debounce fired
      await tester.pump(debounce);
      expect(log, isEmpty);
    });
  });
}
