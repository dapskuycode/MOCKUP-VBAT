import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_pool.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_widget.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'support/fake_video_player_platform.dart';

/// BUG-002: hanya preview yang terlihat >= 60% yang membuat pemutar video,
/// dan pemutar dilepas saat keluar layar atau widget dibuang.
void main() {
  late FakeVideoPlayerPlatform platform;
  late VideoPreviewPool<VideoPlayerController> pool;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    VideoAutoplaySettings.mode.value = VideoAutoplayMode.wifiOnly;
    platform = FakeVideoPlayerPlatform();
    VideoPlayerPlatform.instance = platform;
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    pool = VideoPreviewPool<VideoPlayerController>(
      maxActive: 1,
      disposer: (c) => c.dispose(),
    );
  });

  Widget preview(int i) => VideoPreviewWidget(
        videoUrl: 'assets/videos/promo_$i.mp4',
        fallbackImage: 'assets/images/missing_$i.jpg',
        pool: pool,
      );

  // Each item is one full screen high (test screen is 800x600).
  Widget list() => MaterialApp(
        home: ListView.builder(
          itemCount: 12,
          itemBuilder: (_, i) => SizedBox(height: 600, child: preview(i)),
        ),
      );

  // VideoPlayerController.dispose awaits StreamSubscription.cancel(), whose
  // root-zone future resumes outside FakeAsync, so let real async run.
  Future<void> flushDisposals(WidgetTester tester) =>
      tester.runAsync(() => Future<void>.delayed(Duration.zero));

  Future<void> tearDownTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await flushDisposals(tester);
    await tester.pump(Duration.zero); // fire the pool's re-selection timer from the last release
  }

  testWidgets('offscreen_previews_never_create_controller', (tester) async {
    await tester.pumpWidget(list());
    await tester.pumpAndSettle();

    expect(platform.created.length, lessThanOrEqualTo(1));
    expect(pool.activeCount, 1);
    await tearDownTree(tester);
  });

  testWidgets('scrolling_out_of_view_disposes_controller', (tester) async {
    await tester.pumpWidget(list());
    await tester.pumpAndSettle();
    final firstId = platform.created.single;

    await tester.drag(find.byType(ListView), const Offset(0, -700));
    await tester.pumpAndSettle();
    await flushDisposals(tester);

    expect(platform.disposed, contains(firstId));
    expect(pool.activeCount, lessThanOrEqualTo(1));
    await tearDownTree(tester);
  });

  testWidgets('disposing_active_preview_releases_pool_slot', (tester) async {
    await tester.pumpWidget(MaterialApp(home: preview(0)));
    await tester.pumpAndSettle();
    expect(pool.activeCount, 1);

    await tester.pumpWidget(const SizedBox());
    await flushDisposals(tester);

    expect(pool.activeCount, 0);
    expect(platform.disposed, platform.created);
  });

  // BUG-042: two cards fully visible side by side must not steal the slot.
  testWidgets('two_visible_previews_create_only_one_controller', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Row(children: [
        Expanded(child: preview(0)),
        Expanded(child: preview(1)),
      ]),
    ));
    await tester.pumpAndSettle();
    await flushDisposals(tester);
    await tester.pumpAndSettle();

    expect(platform.created.length, 1);
    expect(platform.disposed, isEmpty);
    expect(pool.activeCount, 1);
    await tearDownTree(tester);
  });

  testWidgets('inactive_preview_shows_thumbnail_and_play_icon', (tester) async {
    // Only 300 of 600 px on screen: 0.5 < activationFraction.
    await tester.pumpWidget(MaterialApp(
      home: Stack(children: [
        Positioned(left: 0, right: 0, top: 300, height: 600, child: preview(0)),
      ]),
    ));
    await tester.pumpAndSettle();

    expect(platform.created, isEmpty);
    expect(find.byType(Image), findsOneWidget);
    // Top-right label icon (100:5934) + centered play icon.
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.byIcon(Icons.play_circle_filled_rounded), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    await tearDownTree(tester);
  });

  testWidgets('hero_priority_wins_over_standard_preview_card', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Row(children: [
        Expanded(
          child: VideoPreviewWidget(
            videoUrl: 'assets/videos/feed.mp4',
            fallbackImage: 'assets/images/missing_0.jpg',
            priority: 0,
            pool: pool,
          ),
        ),
        Expanded(
          child: VideoPreviewWidget(
            videoUrl: 'assets/videos/hero.mp4',
            fallbackImage: 'assets/images/missing_1.jpg',
            priority: 10,
            pool: pool,
          ),
        ),
      ]),
    ));
    await tester.pumpAndSettle();
    await flushDisposals(tester);
    await tester.pumpAndSettle();

    expect(platform.created.length, 1);
    expect(pool.activeCount, 1);
    await tearDownTree(tester);
  });

  testWidgets('autoplay_off_and_mute_controls_work_per_spec', (tester) async {
    await VideoAutoplaySettings.setMode(VideoAutoplayMode.off);
    await tester.pumpWidget(MaterialApp(home: preview(0)));
    await tester.pumpAndSettle();
    expect(platform.created, isEmpty);

    await VideoAutoplaySettings.setMode(VideoAutoplayMode.wifiOnly);
    await tester.pumpWidget(MaterialApp(
      home: VideoPreviewWidget(
        videoUrl: 'assets/videos/hero_ctrl.mp4',
        fallbackImage: 'assets/images/missing_0.jpg',
        showMuteButton: true,
        showProgressBar: true,
        pool: pool,
      ),
    ));
    await tester.pumpAndSettle();
    await flushDisposals(tester);
    await tester.pumpAndSettle();

    expect(platform.created.length, 1);
    expect(find.byIcon(Icons.volume_off_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.volume_off_rounded));
    await tester.pump();
    expect(find.byIcon(Icons.volume_up_rounded), findsOneWidget);
    await tearDownTree(tester);
  });
}
