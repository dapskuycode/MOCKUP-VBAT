import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';

import 'video_preview_pool.dart';

class VideoPreviewWidget extends StatefulWidget {
  /// Fraksi visibilitas minimum sebelum preview mulai memutar video (>= 60%).
  static const double activationFraction = 0.6;

  /// Fraksi histeresis minimum sebelum preview aktif dihentikan (< 30%, Figma `100:5898`).
  static const double deactivationFraction = 0.3;

  /// Batas maksimum pengulangan klip preview otomatis (maks. 3x, Figma `100:5898`).
  static const int defaultMaxLoops = 3;

  final String videoUrl;
  final String fallbackImage;
  final bool showPromoBadge;
  final bool showMuteButton;
  final bool showProgressBar;
  final bool initialMuted;
  final int priority;
  final int maxLoops;
  final String durationLabel;

  @visibleForTesting
  final VideoPreviewPool<VideoPlayerController>? pool;

  const VideoPreviewWidget({
    super.key,
    required this.videoUrl,
    required this.fallbackImage,
    this.showPromoBadge = true,
    this.showMuteButton = false,
    this.showProgressBar = false,
    this.initialMuted = true,
    this.priority = 0,
    this.maxLoops = defaultMaxLoops,
    this.durationLabel = '0:10',
    this.pool,
  });

  @override
  State<VideoPreviewWidget> createState() => _VideoPreviewWidgetState();
}

class _VideoPreviewWidgetState extends State<VideoPreviewWidget>
    with WidgetsBindingObserver {
  VideoPlayerController? _controller;
  VideoPlayerController? _listenedController;
  bool _isInitialized = false;
  late bool _hasError = widget.videoUrl.isEmpty;
  bool _canAutoplay = true;
  bool _finishedLoops = false;
  bool _handlingLoop = false;
  late bool _isMuted;
  int _completedLoops = 0;
  double _lastVisibleFraction = 0;

  final ValueNotifier<({Duration position, Duration duration})>
      _progressNotifier = ValueNotifier(
    (position: Duration.zero, duration: Duration.zero),
  );

  VideoPreviewPool<VideoPlayerController> get _pool =>
      widget.pool ?? videoPreviewPool;

  @override
  void initState() {
    super.initState();
    _isMuted = widget.initialMuted;
    WidgetsBinding.instance.addObserver(this);
    VideoAutoplaySettings.mode.addListener(_onAutoplaySettingsChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool isRouteCurrent = ModalRoute.of(context)?.isCurrent ?? true;
    final bool isTickerEnabled = TickerMode.valuesOf(context).enabled;
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final bool nextCanAutoplay =
        isRouteCurrent &&
        isTickerEnabled &&
        !reduceMotion &&
        !VideoAutoplaySettings.isDisabled;

    _canAutoplay = nextCanAutoplay;
    if (!_canAutoplay && _controller != null) {
      _detachListener();
      _controller = null;
      _isInitialized = false;
      _pool.release(this);
    } else if (_canAutoplay &&
        _controller == null &&
        !_finishedLoops &&
        _lastVisibleFraction >= VideoPreviewWidget.activationFraction) {
      _reportCurrentVisibility();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (_controller != null && mounted) {
        setState(() => _deactivate(_pool));
      }
    }
  }

  void _onAutoplaySettingsChanged() {
    if (!mounted) return;
    final bool nextCanAutoplay = !VideoAutoplaySettings.isDisabled &&
        (ModalRoute.of(context)?.isCurrent ?? true) &&
        TickerMode.valuesOf(context).enabled &&
        !(MediaQuery.maybeOf(context)?.disableAnimations ?? false);
    if (_canAutoplay == nextCanAutoplay) return;
    setState(() {
      _canAutoplay = nextCanAutoplay;
      if (!_canAutoplay) {
        _deactivate(_pool);
      }
    });
    if (_canAutoplay &&
        _lastVisibleFraction >= VideoPreviewWidget.activationFraction) {
      _reportCurrentVisibility();
    }
  }

  @override
  void didUpdateWidget(covariant VideoPreviewWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      // The detector key changes with the URL, so its next report re-activates.
      _deactivate(oldWidget.pool ?? videoPreviewPool);
      _hasError = widget.videoUrl.isEmpty;
      _finishedLoops = false;
      _completedLoops = 0;
    }
    if (oldWidget.initialMuted != widget.initialMuted && _controller == null) {
      _isMuted = widget.initialMuted;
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

  void _attachListener(VideoPlayerController controller) {
    if (_listenedController == controller) return;
    _detachListener();
    _listenedController = controller;
    controller.addListener(_onControllerTick);
  }

  void _detachListener() {
    _listenedController?.removeListener(_onControllerTick);
    _listenedController = null;
  }

  void _onControllerTick() {
    final controller = _controller;
    if (!mounted || controller == null) return;
    final value = controller.value;
    _progressNotifier.value = (
      position: value.position,
      duration: value.duration,
    );

    if (value.isInitialized &&
        value.duration > Duration.zero &&
        value.position >= value.duration &&
        !value.isPlaying &&
        !_handlingLoop) {
      _handlingLoop = true;
      _completedLoops++;
      if (_completedLoops < widget.maxLoops) {
        controller.seekTo(Duration.zero).then((_) {
          if (!mounted || _controller != controller) return;
          controller.play();
          _handlingLoop = false;
        }).catchError((_) {
          _handlingLoop = false;
        });
      } else {
        _handlingLoop = false;
        setState(() {
          _finishedLoops = true;
          _deactivate(_pool);
        });
      }
    }
  }

  /// Called by the pool once this card wins the single playback slot.
  void _activate() {
    if (!mounted ||
        _controller != null ||
        _hasError ||
        !_canAutoplay ||
        _finishedLoops) {
      return;
    }

    try {
      final controller = _pool.acquire(
        this,
        _createController,
        onEvicted: _onEvicted,
      );
      _completedLoops = 0;
      _handlingLoop = false;
      _attachListener(controller);
      setState(() => _controller = controller);
      controller.initialize().then((_) {
        if (!mounted || _controller != controller) return;
        controller.setVolume(_isMuted ? 0.0 : 1.0);
        controller.setLooping(false);
        controller.play();
        _progressNotifier.value = (
          position: Duration.zero,
          duration: controller.value.duration,
        );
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
    _detachListener();
    _controller = null;
    _isInitialized = false;
    _handlingLoop = false;
    _isMuted = widget.initialMuted;
    _progressNotifier.value = (
      position: Duration.zero,
      duration: Duration.zero,
    );
    pool.release(this);
  }

  void _onEvicted() {
    if (!mounted) return;
    _detachListener();
    setState(() {
      _controller = null;
      _isInitialized = false;
      _handlingLoop = false;
      _isMuted = widget.initialMuted;
      _progressNotifier.value = (
        position: Duration.zero,
        duration: Duration.zero,
      );
    });
  }

  void _reportCurrentVisibility() {
    final double effectiveFraction =
        (!_canAutoplay || _finishedLoops || _hasError) ? 0.0 : _lastVisibleFraction;
    _pool.reportVisibility(
      this,
      effectiveFraction,
      threshold: VideoPreviewWidget.activationFraction,
      onSelected: _activate,
      priority: widget.priority,
    );
  }

  void _toggleMute() {
    final controller = _controller;
    if (controller == null || !_isInitialized) return;
    setState(() {
      _isMuted = !_isMuted;
      controller.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  String _formatClock(Duration d) {
    final int totalSeconds = d.inSeconds.clamp(0, 5999);
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    VideoAutoplaySettings.mode.removeListener(_onAutoplaySettingsChanged);
    _detachListener();
    _deactivate(_pool);
    _progressNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VisibilityDetector(
      // State identity keeps keys unique when several cards share one URL.
      key: ValueKey<Object>((this, widget.videoUrl)),
      onVisibilityChanged: (info) {
        if (!mounted) return;
        _lastVisibleFraction = info.visibleFraction;
        if (info.visibleFraction < VideoPreviewWidget.deactivationFraction) {
          _finishedLoops = false;
          if (_controller != null) {
            setState(() => _deactivate(_pool));
          }
        }
        _reportCurrentVisibility();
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

          // Inactive preview: static thumbnail with a play hint (tanpa spinner di atas poster saat buffering)
          if (_controller == null && !_hasError)
            const Center(
              child: Icon(
                Icons.play_circle_filled_rounded,
                color: Colors.white70,
                size: 48,
              ),
            ),

          // Label video (Figma 100:5934: play_arrow 12dp + durasi/sisa klip)
          if (widget.showPromoBadge)
            Positioned(
              top: 10,
              right: 10,
              child: ValueListenableBuilder<
                  ({Duration position, Duration duration})>(
                valueListenable: _progressNotifier,
                builder: (context, progress, _) {
                  final String text;
                  if (_isInitialized && progress.duration > Duration.zero) {
                    final Duration remaining =
                        progress.duration > progress.position
                            ? progress.duration - progress.position
                            : Duration.zero;
                    text = _formatClock(remaining);
                  } else {
                    text = widget.durationLabel;
                  }
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.60),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          text,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

          // Tombol suara 32dp dengan area sentuh 48dp di kanan bawah (Figma 100:5930)
          if (widget.showMuteButton && _isInitialized && _controller != null)
            Positioned(
              right: 2,
              bottom: 6,
              child: Semantics(
                button: true,
                label: _isMuted ? 'Nyalakan suara' : 'Bisukan suara',
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _toggleMute,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: Center(
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _isMuted
                              ? Icons.volume_off_rounded
                              : Icons.volume_up_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Garis progres video 3px di bawah (Figma 100:5932)
          if (widget.showProgressBar && _isInitialized && _controller != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 3,
              child: ValueListenableBuilder<
                  ({Duration position, Duration duration})>(
                valueListenable: _progressNotifier,
                builder: (context, progress, _) {
                  final double ratio = progress.duration.inMilliseconds > 0
                      ? (progress.position.inMilliseconds /
                              progress.duration.inMilliseconds)
                          .clamp(0.0, 1.0)
                      : 0.0;
                  return Container(
                    color: const Color(0x4DFFFFFF),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: ratio,
                      heightFactor: 1.0,
                      child: Container(color: Colors.white),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
