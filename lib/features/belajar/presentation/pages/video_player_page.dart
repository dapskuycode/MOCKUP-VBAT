import 'dart:async';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/utils/session_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../data/repositories/playback_repository.dart';
import '../bloc/playback_tracker.dart';

class VideoPlayerPage extends StatefulWidget {
  final String? title;
  final List<Map<String, dynamic>> playlist;
  final int currentIndex;
  final bool isPreview;
  final bool isFreeClass;
  final int? materialId;
  final String? videoUrl;
  final PlaybackRepository? repository;

  const VideoPlayerPage({
    super.key,
    this.title,
    this.playlist = const [],
    this.currentIndex = 0,
    this.isPreview = false,
    this.isFreeClass = false,
    this.materialId,
    this.videoUrl,
    this.repository,
  });

  @override
  State<VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<VideoPlayerPage>
    with WidgetsBindingObserver {
  YoutubePlayerController? _controller;
  PlaybackTracker? _tracker;
  StreamSubscription<YoutubePlayerValue>? _playerEvents;
  Timer? _timer;
  int _generation = 0;
  bool _playing = false;
  bool _hasStarted = false;
  bool _loading = true;
  String? _error;

  int? get _materialId {
    if (widget.materialId != null) return widget.materialId;
    if (widget.currentIndex < 0 ||
        widget.currentIndex >= widget.playlist.length) {
      return null;
    }
    final item = widget.playlist[widget.currentIndex];
    return int.tryParse('${item['material_id'] ?? item['id'] ?? ''}');
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SessionManager.isLoggedIn.addListener(_onSessionChanged);
    if (!widget.isFreeClass) NativeSecurityService.enableSecureMode();
    _load();
  }

  void _onSessionChanged() {
    if (!SessionManager.isLoggedIn.value) {
      _block('Silakan masuk kembali untuk mengakses video.');
    }
  }

  void _block(String message) {
    _generation++;
    _timer?.cancel();
    _playerEvents?.cancel();
    _controller?.close();
    _controller = null;
    _playing = false;
    _hasStarted = false;
    if (mounted) {
      setState(() {
        _loading = false;
        _error = message;
      });
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    _timer?.cancel();
    await _playerEvents?.cancel();
    await _controller?.close();
    _controller = null;
    _tracker?.dispose();
    _tracker = null;
    _playing = false;
    _hasStarted = false;
    if (!mounted || generation != _generation) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final id = _materialId;
    if (id == null || id < 1) {
      _block('ID materi tidak valid. Pilih video dari silabus kelas.');
      return;
    }
    final tracker = PlaybackTracker(
      widget.repository ?? PlaybackRepository(ApiClient(dio: Dio())),
      id,
    );
    _tracker = tracker;
    await tracker.start();
    if (!mounted || generation != _generation) return;
    if (tracker.failure != null || tracker.snapshot == null) {
      _block(tracker.failure?.message ?? 'Sesi video belum tersedia.');
      return;
    }
    final session = tracker.snapshot!;
    final controller = YoutubePlayerController.fromVideoId(
      videoId: session.videoId,
      startSeconds: session.resume,
      autoPlay: false,
      params: const YoutubePlayerParams(
        showControls: false,
        enableKeyboard: false,
        showFullscreenButton: false,
        pointerEvents: PointerEvents.none,
      ),
    );
    _controller = controller;
    _playerEvents = controller.stream.listen((value) {
      if (generation != _generation) return;
      if (value.hasError) {
        _block('YouTube tidak dapat memutar video ini. Coba buka kembali.');
      } else if (value.playerState == PlayerState.ended && _playing) {
        _playing = false;
        _report('ended');
      }
    });
    setState(() {
      _loading = false;
    });
    // Idle heartbeats keep access checks active even while the player is paused.
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (generation == _generation) _report(_playing ? 'playing' : 'paused');
    });
  }

  Future<void> _report(String state) async {
    final controller = _controller;
    final tracker = _tracker;
    final generation = _generation;
    if (controller == null || tracker == null || !tracker.canPlay) return;
    try {
      final position = _hasStarted
          ? await controller.currentTime
          : tracker.snapshot!.resume;
      if (!mounted || generation != _generation) return;
      await tracker.report(position, state);
      if (!mounted || generation != _generation) return;
      if (tracker.failure != null || tracker.snapshot!.needsResync) {
        await controller.pauseVideo();
        _playing = false;
        if (tracker.failure != null && !tracker.failure!.retryable) {
          _block(tracker.failure!.message);
          return;
        }
        if (tracker.failure == null) {
          await controller.seekTo(seconds: tracker.snapshot!.resume);
        }
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted && generation == _generation) {
        _block('Player belum siap. Buka sesi video kembali.');
      }
    }
  }

  Future<void> _toggle() async {
    final controller = _controller;
    final tracker = _tracker;
    if (controller == null || tracker == null || !tracker.canPlay) return;
    if (_playing) {
      await controller.pauseVideo();
      _playing = false;
      await _report('paused');
    } else {
      // Establish a server anchor before advancing the player.
      await _report('playing');
      if (!mounted ||
          _controller != controller ||
          !tracker.canPlay ||
          tracker.snapshot!.needsResync) {
        return;
      }
      await controller.setPlaybackRate(1);
      await controller.playVideo();
      _hasStarted = true;
      _playing = true;
    }
    if (mounted) setState(() {});
  }

  Future<void> _retry() async {
    final tracker = _tracker;
    final controller = _controller;
    final generation = _generation;
    if (tracker == null || controller == null) return;
    await tracker.retry();
    if (!mounted || generation != _generation) return;
    if (tracker.failure != null && !tracker.failure!.retryable) {
      _block(tracker.failure!.message);
      return;
    }
    if (tracker.failure == null) {
      await controller.pauseVideo();
      await controller.seekTo(seconds: tracker.snapshot!.resume);
      _playing = false;
      // A retry may acknowledge a previously playing event; reset its anchor to paused.
      await _report('paused');
    }
    if (mounted) setState(() {});
  }

  Future<void> _rewind() async {
    final controller = _controller;
    final tracker = _tracker;
    if (controller == null || tracker == null || !tracker.canPlay) return;
    await controller.pauseVideo();
    _playing = false;
    await _report('paused');
    if (!mounted || !tracker.canPlay || _controller != controller) return;
    final target = math.max(0.0, tracker.snapshot!.resume - 10);
    await controller.seekTo(seconds: target);
    await _report('paused');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _load();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _block('Video dijeda saat aplikasi berada di latar belakang.');
    }
  }

  @override
  void dispose() {
    _generation++;
    WidgetsBinding.instance.removeObserver(this);
    SessionManager.isLoggedIn.removeListener(_onSessionChanged);
    _timer?.cancel();
    _playerEvents?.cancel();
    _controller?.close();
    _tracker?.dispose();
    NativeSecurityService.disableSecureMode();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final snapshot = _tracker?.snapshot;
    final failure = _tracker?.failure;

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        title: Text(
          widget.title ?? 'Video pembelajaran',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
      ),
      body: SafeArea(
        child: SirkuitAdaptiveBody(
          maxWidth: 780,
          padding: EdgeInsets.zero,
          child: ListView(
            padding: const EdgeInsets.all(SirkuitSpacing.s16),
            children: [
              if (_controller != null)
                Container(
                  margin: const EdgeInsets.only(bottom: SirkuitSpacing.s12),
                  padding: const EdgeInsets.all(SirkuitSpacing.s12),
                  decoration: BoxDecoration(
                    color: tokens.bgBrandSubtle,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_clock_outlined,
                        size: 18,
                        color: tokens.textBrand,
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      Expanded(
                        child: Text(
                          'Mode wajib tonton: video tidak dapat dipercepat agar progres tercatat akurat.',
                          style: SirkuitTypography.bodySm(tokens.textBrand),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_loading)
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Container(
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: Border.all(color: tokens.borderDefault),
                    ),
                    child: const Center(child: CircularProgressIndicator()),
                  ),
                )
              else if (_error != null) ...[
                Container(
                  padding: const EdgeInsets.all(SirkuitSpacing.s16),
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                    border: Border.all(color: tokens.borderDefault),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _error!,
                        style: SirkuitTypography.bodyMd(tokens.textPrimary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      FilledButton.icon(
                        onPressed: _load,
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.actionPrimary,
                          foregroundColor: tokens.actionOnPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r12,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.refresh),
                        label: const Text('Buka sesi baru'),
                      ),
                    ],
                  ),
                ),
              ] else if (_controller != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  child: YoutubePlayer(
                    controller: _controller!,
                    builder: (context, player, controller) => player,
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Wrap(
                  spacing: SirkuitSpacing.s12,
                  runSpacing: SirkuitSpacing.s8,
                  children: [
                    FilledButton.icon(
                      onPressed: _tracker?.canPlay == true ? _toggle : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.actionPrimary,
                        foregroundColor: tokens.actionOnPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r12,
                          ),
                        ),
                      ),
                      icon: Icon(_playing ? Icons.pause : Icons.play_arrow),
                      label: Text(_playing ? 'Jeda' : 'Putar'),
                    ),
                    OutlinedButton.icon(
                      onPressed: _tracker?.canPlay == true ? _rewind : null,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.textBrand,
                        side: BorderSide(color: tokens.borderStrong),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r12,
                          ),
                        ),
                      ),
                      icon: const Icon(Icons.replay_10),
                      label: const Text('Ulang 10 detik'),
                    ),
                  ],
                ),
                if (snapshot != null) ...[
                  const SizedBox(height: SirkuitSpacing.s16),
                  Container(
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: Border.all(color: tokens.borderDefault),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        LinearProgressIndicator(
                          value: snapshot.percent / 100,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.rFull,
                          ),
                          backgroundColor: tokens.progressTrack,
                          color: snapshot.completed
                              ? tokens.progressDone
                              : tokens.progressFill,
                          semanticsLabel: 'Cakupan tontonan tersimpan',
                          semanticsValue:
                              '${snapshot.percent.toStringAsFixed(1)} persen',
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        Text(
                          snapshot.completed
                              ? 'Video selesai · dikonfirmasi server'
                              : 'Tersimpan: ${snapshot.percent.toStringAsFixed(1)}% · selesai pada cakupan 95%',
                          style: SirkuitTypography.bodyMd(
                            snapshot.completed
                                ? tokens.textSuccess
                                : tokens.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (snapshot?.completed == true) ...[
                  const SizedBox(height: SirkuitSpacing.s12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.textBrand,
                        side: BorderSide(color: tokens.actionPrimary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r12,
                          ),
                        ),
                      ),
                      child: const Text('Kembali ke silabus'),
                    ),
                  ),
                ],
                if (failure != null) ...[
                  const SizedBox(height: SirkuitSpacing.s12),
                  Container(
                    padding: const EdgeInsets.all(SirkuitSpacing.s12),
                    decoration: BoxDecoration(
                      color: tokens.statusDanger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          failure.message,
                          style: SirkuitTypography.bodyMd(tokens.textDanger),
                        ),
                        const SizedBox(height: SirkuitSpacing.s8),
                        FilledButton.icon(
                          onPressed: _tracker?.busy == true ? null : _retry,
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.actionPrimary,
                            foregroundColor: tokens.actionOnPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                SirkuitSpacing.r12,
                              ),
                            ),
                          ),
                          icon: const Icon(Icons.sync),
                          label: const Text('Sinkronkan kembali'),
                        ),
                      ],
                    ),
                  ),
                ],
                if (snapshot?.needsResync == true && failure == null)
                  Padding(
                    padding: const EdgeInsets.only(top: SirkuitSpacing.s12),
                    child: Text(
                      'Posisi dikembalikan ke progres tersimpan. Tekan Putar untuk melanjutkan.',
                      style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    ),
                  ),
              ],
              const SizedBox(height: SirkuitSpacing.s16),
              Container(
                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  border: Border.all(color: tokens.borderDefault),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title ?? 'Materi video',
                      style: SirkuitTypography.titleMd(tokens.textPrimary),
                    ),
                    const SizedBox(height: SirkuitSpacing.s8),
                    Text(
                      'Video memerlukan internet. Progres disimpan setiap 5 detik; bagian terakhir yang belum tersimpan mungkin perlu diulang.',
                      style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
