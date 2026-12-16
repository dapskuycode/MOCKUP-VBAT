import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'video_preview_pool.dart';

class VideoPreviewWidget extends StatefulWidget {
  /// Minimum visible fraction before a preview creates and plays its video.
  static const double activationFraction = 0.6;

  final String videoUrl;
  final String fallbackImage;
  final bool showPromoBadge;

  @visibleForTesting
  final VideoPreviewPool<VideoPlayerController>? pool;

  const VideoPreviewWidget({
    super.key,
    required this.videoUrl,
    required this.fallbackImage,
    this.showPromoBadge = true,
    this.pool,
  });

  @override
  State<VideoPreviewWidget> createState() => _VideoPreviewWidgetState();
}

class _VideoPreviewWidgetState extends State<VideoPreviewWidget> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;

  VideoPreviewPool<VideoPlayerController> get _pool =>
      widget.pool ?? videoPreviewPool;

  @override
  void didUpdateWidget(covariant VideoPreviewWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      // The detector key changes with the URL, so its next report re-activates.
      _deactivate(oldWidget.pool ?? videoPreviewPool);
      _hasError = false;
    }
  }

  VideoPlayerController _createController() {
    final options = VideoPlayerOptions(mixWithOthers: true);
    return widget.videoUrl.startsWith('http')
        ? VideoPlayerController.networkUrl(
            Uri.parse(widget.videoUrl),
            videoPlayerOptions: options,
          )
        : VideoPlayerController.asset(
            widget.videoUrl,
            videoPlayerOptions: options,
          );
  }

  /// Called by the pool once this card wins the single playback slot.
  void _activate() {
    if (!mounted || _controller != null || _hasError) return;

    try {
      final controller = _pool.acquire(
        this,
        _createController,
        onEvicted: _onEvicted,
      );
      setState(() => _controller = controller);
      controller.initialize().then((_) {
        if (!mounted || _controller != controller) return;
        controller.setVolume(0.0); // Muted required for browser autoplay
        controller.setLooping(true);
        controller.play();
        setState(() => _isInitialized = true);
      }).catchError((e) {
        debugPrint("Video init error: $e");
        if (!mounted || _controller != controller) return;
        _deactivate(_pool);
        setState(() => _hasError = true);
      });
    } catch (e) {
      debugPrint("Video setup error: $e");
      _deactivate(_pool);
      if (mounted) setState(() => _hasError = true);
    }
  }

  /// Disposes the controller (not just pause) so its decoder memory is freed.
  void _deactivate(VideoPreviewPool<VideoPlayerController> pool) {
    _controller = null;
    _isInitialized = false;
    pool.release(this);
  }

  void _onEvicted() {
    if (!mounted) return;
    setState(() {
      _controller = null;
      _isInitialized = false;
    });
  }

  @override
  void dispose() {
    _deactivate(_pool);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      // State identity keeps keys unique when several cards share one URL.
      key: ValueKey<Object>((this, widget.videoUrl)),
      onVisibilityChanged: (info) {
        if (!mounted) return;
        // The pool picks the single most-visible card (BUG-042).
        _pool.reportVisibility(
          this,
          info.visibleFraction,
          threshold: VideoPreviewWidget.activationFraction,
          onSelected: _activate,
        );
        if (info.visibleFraction < VideoPreviewWidget.activationFraction &&
            _controller != null) {
          setState(() => _deactivate(_pool));
        }
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background placeholder while loading or error
          widget.fallbackImage.startsWith('http')
              ? Image.network(
                  widget.fallbackImage,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Icon(
                        Icons.videocam_rounded,
                        color: Colors.white54,
                        size: 40,
                      ),
                    ),
                  ),
                )
              : Image.asset(
                  widget.fallbackImage.isNotEmpty ? widget.fallbackImage : 'assets/images/PHOTO-2026-07-22-20-21-55.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.black87,
                    child: const Center(
                      child: Icon(
                        Icons.videocam_rounded,
                        color: Colors.white54,
                        size: 40,
                      ),
                    ),
                  ),
                ),

          // Video Player
          if (_isInitialized && _controller != null)
            AnimatedOpacity(
              opacity: _isInitialized ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 250),
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _controller!.value.size.width > 0 ? _controller!.value.size.width : 400,
                  height: _controller!.value.size.height > 0 ? _controller!.value.size.height : 200,
                  child: IgnorePointer(
                    child: VideoPlayer(_controller!),
                  ),
                ),
              ),
            ),

          // Inactive preview: static thumbnail with a play hint
          if (_controller == null && !_hasError)
            const Center(
              child: Icon(
                Icons.play_circle_filled_rounded,
                color: Colors.white70,
                size: 48,
              ),
            ),

          // Loading indicator when preparing video
          if (_controller != null && !_isInitialized && !_hasError)
            Container(
              color: Colors.black.withValues(alpha: 0.3),
              child: const Center(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white,
                  ),
                ),
              ),
            ),

          // Video Badge Overlay
          if (widget.showPromoBadge)
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.65),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.play_circle_filled_rounded,
                      color: Colors.redAccent,
                      size: 14,
                    ),
                    SizedBox(width: 4),
                    Text(
                      "VIDEO PROMO",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
