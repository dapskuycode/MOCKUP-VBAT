import 'dart:async';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/utils/session_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../../../core/widgets/sirkuit_state_view.dart';
import '../../data/repositories/payment_repository.dart';
import '../../data/repositories/playback_repository.dart';
import '../bloc/playback_tracker.dart';
import '../widgets/video_settings_sheet.dart';

class VideoPlayerPage extends StatefulWidget {
  final String? title;
  final List<Map<String, dynamic>> playlist;
  final int currentIndex;
  final bool isPreview;
  final bool isFreeClass;
  final int? materialId;
  final String? videoUrl;
  final String? courseName;
  final bool initialPreviewEnded;
  final PlaybackRepository? repository;

  /// Class of the preview; its type decides the price on the buy button.
  final int? courseId;
  final PaymentRepository? payments;

  const VideoPlayerPage({
    super.key,
    this.title,
    this.playlist = const [],
    this.currentIndex = 0,
    this.isPreview = false,
    this.isFreeClass = false,
    this.materialId,
    this.videoUrl,
    this.courseName,
    this.initialPreviewEnded = false,
    this.repository,
    this.courseId,
    this.payments,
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
  Timer? _previewTimer;
  int _generation = 0;
  int _previewRemainingSeconds = 10;
  bool _previewEnded = false;
  bool _playing = false;
  bool _hasStarted = false;
  bool _loading = true;
  String? _error;
  double _playbackRate = 1.0;
  String _qualityLabel = 'Otomatis (720p) · hemat data';
  String _subtitleLabel = 'Bahasa Indonesia';
  String _buyLabel = 'Lihat paket';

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
    _previewEnded = widget.initialPreviewEnded;
    if (_previewEnded) {
      _previewRemainingSeconds = 0;
      _loading = false;
    }
    WidgetsBinding.instance.addObserver(this);
    SessionManager.isLoggedIn.addListener(_onSessionChanged);
    if (!widget.isFreeClass) NativeSecurityService.enableSecureMode();
    if (widget.isPreview) _loadPrice();
    if (!_previewEnded) {
      _load();
    }
  }

  void _onSessionChanged() {
    if (!SessionManager.isLoggedIn.value) {
      _block('Silakan masuk kembali untuk mengakses video.');
    }
  }

  void _block(String message) {
    _generation++;
    _timer?.cancel();
    _previewTimer?.cancel();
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

  void _startPreviewCountdown() {
    if (!widget.isPreview || _previewEnded) return;
    _previewTimer?.cancel();
    _previewTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (!_playing) return;
      if (_previewRemainingSeconds <= 1) {
        timer.cancel();
        _finishPreview();
        return;
      }
      setState(() => _previewRemainingSeconds -= 1);
    });
  }

  Future<void> _finishPreview() async {
    _previewTimer?.cancel();
    _playing = false;
    await _controller?.pauseVideo();
    if (mounted) {
      setState(() {
        _previewRemainingSeconds = 0;
        _previewEnded = true;
      });
    }
  }

  Future<void> _loadPrice() async {
    if (widget.courseId == null) return;
    final payments = widget.payments ?? PaymentRepository();
    try {
      final course = await payments.api.get('/courses/${widget.courseId}');
      final type = course.data['data']['type'];
      final prices = [
        for (final package in await payments.fetchPackages())
          if (!package.renewalOnly && package.courseTypes.contains(type))
            package.payablePrice,
      ];
      if (!mounted || prices.isEmpty) return;
      final price = PaymentRepository.formatRupiah(prices.reduce(math.min));
      setState(() => _buyLabel = 'Beli kelas · mulai $price');
    } catch (_) {
      // The button keeps its label without a price.
    }
  }

  void _openPricelist() {
    GoRouter.maybeOf(context)?.push('/pricelist');
  }

  Future<void> _load() async {
    final generation = ++_generation;
    _timer?.cancel();
    _previewTimer?.cancel();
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
    if ((id == null || id < 1) && widget.isPreview) {
      final previewVideoId =
          YoutubePlayerController.convertUrlToId(widget.videoUrl ?? '') ?? '';
      if (previewVideoId.isNotEmpty) {
        final controller = YoutubePlayerController.fromVideoId(
          videoId: previewVideoId,
          autoPlay: false,
          params: const YoutubePlayerParams(
            showControls: false,
            enableKeyboard: false,
            showFullscreenButton: false,
            pointerEvents: PointerEvents.none,
          ),
        );
        _controller = controller;
      }
      setState(() {
        _loading = false;
      });
      return;
    }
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
    if (widget.isPreview && _previewEnded) return;
    final controller = _controller;
    final tracker = _tracker;
    if (widget.isPreview && tracker == null) {
      if (_playing) {
        _previewTimer?.cancel();
        _playing = false;
        await controller?.pauseVideo();
      } else {
        await controller?.setPlaybackRate(1);
        await controller?.playVideo();
        _hasStarted = true;
        _playing = true;
        _startPreviewCountdown();
      }
      if (mounted) setState(() {});
      return;
    }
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
      if (widget.isPreview) _startPreviewCountdown();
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
    _previewTimer?.cancel();
    _playerEvents?.cancel();
    _controller?.close();
    _tracker?.dispose();
    NativeSecurityService.disableSecureMode();
    super.dispose();
  }

  void _showSettingsNotice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _openVideoSettings() async {
    final speedLabel = widget.isFreeClass
        ? '${_playbackRate == 1.0 ? '1' : _playbackRate}×'
        : '1× (terkunci di mode wajib tonton)';
    final selected = await VideoSettingsSheet.show(
      context,
      speedLabel: speedLabel,
      qualityLabel: _qualityLabel,
      subtitleLabel: _subtitleLabel,
    );
    if (!mounted || selected == null) return;

    switch (selected) {
      case VideoSettingOption.playbackSpeed:
        if (!widget.isFreeClass) {
          _showSettingsNotice(
            'Kecepatan putar dikunci 1× pada mode wajib tonton.',
          );
          return;
        }
        final nextRate = switch (_playbackRate) {
          1.0 => 1.25,
          1.25 => 1.5,
          _ => 1.0,
        };
        setState(() => _playbackRate = nextRate);
        unawaited(_controller?.setPlaybackRate(nextRate));
        _showSettingsNotice(
          'Kecepatan putar diubah ke ${nextRate == 1.0 ? '1' : nextRate}×.',
        );
      case VideoSettingOption.videoQuality:
        final nextQuality = switch (_qualityLabel) {
          'Otomatis (720p) · hemat data' => '720p (HD)',
          '720p (HD)' => '360p (Hemat kuota)',
          _ => 'Otomatis (720p) · hemat data',
        };
        setState(() => _qualityLabel = nextQuality);
        _showSettingsNotice('Kualitas video: $nextQuality.');
      case VideoSettingOption.subtitle:
        final nextSub = _subtitleLabel == 'Bahasa Indonesia'
            ? 'Nonaktif'
            : 'Bahasa Indonesia';
        setState(() => _subtitleLabel = nextSub);
        _showSettingsNotice('Subtitle: $nextSub.');
      case VideoSettingOption.offlineDownload:
        _showSettingsNotice(
          'Unduhan video offline memerlukan paket lisensi aktif.',
        );
    }
  }

  void _pauseForRecording() {
    if (!_playing) return;
    _playing = false;
    unawaited(_controller?.pauseVideo());
    unawaited(_report('paused'));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final snapshot = _tracker?.snapshot;
    final failure = _tracker?.failure;

    return ScreenRecordingGuard(
      enabled: !widget.isFreeClass && !widget.isPreview,
      onRecordingDetected: _pauseForRecording,
      onBack: () => Navigator.of(context).maybePop(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark,
        child: Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        foregroundColor: tokens.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: Text(
          widget.title ?? 'Video pembelajaran',
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Pengaturan video',
            onPressed: _openVideoSettings,
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isSplit =
                constraints.maxWidth >= SirkuitBreakpoints.mediumMax &&
                widget.playlist.isNotEmpty;
            final Widget playerAndInfo = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
              if (_loading)
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF0F141C),
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: isDark
                          ? Border.all(color: tokens.borderDefault)
                          : null,
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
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
              ] else if (_controller != null || widget.isPreview) ...[
                // PlayerArea (Figma 153:15551 / 5:241: video 16:9 + bar kontrol gelap #0F141C)
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F141C),
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                    border: isDark
                        ? Border.all(color: tokens.borderDefault)
                        : null,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Column(
                        children: [
                          if (_controller != null)
                            YoutubePlayer(
                              controller: _controller!,
                              builder: (context, player, controller) => player,
                            )
                          else
                            const AspectRatio(
                              aspectRatio: 16 / 9,
                              child: ColoredBox(color: Color(0xFF0F141C)),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    InkWell(
                                      onTap: (_tracker?.canPlay == true ||
                                              (widget.isPreview && !_previewEnded))
                                          ? _toggle
                                          : null,
                                      borderRadius: BorderRadius.circular(20),
                                      child: Padding(
                                        padding: const EdgeInsets.all(4),
                                        child: Icon(
                                          _playing
                                              ? Icons.pause_rounded
                                              : Icons.play_arrow_rounded,
                                          color: Colors.white,
                                          size: 28,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(2),
                                        child: LinearProgressIndicator(
                                          value: widget.isPreview
                                              ? ((10 - _previewRemainingSeconds) /
                                                      10)
                                                  .clamp(0.0, 1.0)
                                              : (snapshot != null
                                                  ? (snapshot.percent / 100)
                                                      .clamp(0.0, 1.0)
                                                  : 0.0),
                                          minHeight: 4,
                                          backgroundColor:
                                              const Color(0x4DFFFFFF),
                                          valueColor:
                                              const AlwaysStoppedAnimation<Color>(
                                            Color(0xFF7AA6E3),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      widget.isPreview
                                          ? '00:${(10 - _previewRemainingSeconds).clamp(0, 10).toString().padLeft(2, '0')} / 00:10'
                                          : (snapshot != null
                                              ? '${snapshot.percent.toStringAsFixed(0)}%'
                                              : '0%'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    InkWell(
                                      onTap: _tracker?.canPlay == true
                                          ? _rewind
                                          : null,
                                      borderRadius: BorderRadius.circular(16),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.replay_10_rounded,
                                          color: Colors.white,
                                          size: 22,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    InkWell(
                                      onTap: _openVideoSettings,
                                      borderRadius: BorderRadius.circular(16),
                                      child: const Padding(
                                        padding: EdgeInsets.all(4),
                                        child: Icon(
                                          Icons.settings_outlined,
                                          color: Colors.white,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Wrap(
                                  spacing: SirkuitSpacing.s8,
                                  runSpacing: SirkuitSpacing.s8,
                                  children: [
                                    FilledButton.icon(
                                      onPressed: (_tracker?.canPlay == true ||
                                              (widget.isPreview && !_previewEnded))
                                          ? _toggle
                                          : null,
                                      style: FilledButton.styleFrom(
                                        backgroundColor: tokens.actionPrimary,
                                        foregroundColor: tokens.actionOnPrimary,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            SirkuitSpacing.r12,
                                          ),
                                        ),
                                      ),
                                      icon: Icon(
                                        _playing ? Icons.pause : Icons.play_arrow,
                                      ),
                                      label: Text(_playing ? 'Jeda' : 'Putar'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: _tracker?.canPlay == true
                                          ? _rewind
                                          : null,
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                          color: Color(0x4DFFFFFF),
                                        ),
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
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (widget.isPreview && _previewEnded)
                        Positioned.fill(
                          child: Container(
                            color: const Color(0xDB050A14),
                            padding: const EdgeInsets.symmetric(
                              horizontal: SirkuitSpacing.s24,
                              vertical: SirkuitSpacing.s16,
                            ),
                            child: Center(
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 320),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.lock_rounded,
                                        size: 28,
                                        color: Colors.white,
                                      ),
                                      const SizedBox(height: SirkuitSpacing.s8),
                                      const Text(
                                        'Preview 10 detik selesai',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontFamily: SirkuitTypography.fontFamily,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(height: SirkuitSpacing.s8),
                                      Text(
                                        'Beli ${widget.courseName ?? 'kelas ini'} untuk menonton semua materi, kuis, dan e-sertifikat.',
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          fontFamily: SirkuitTypography.fontFamily,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w400,
                                          height: 18 / 13,
                                          color: Color(0xCCFFFFFF),
                                        ),
                                      ),
                                      const SizedBox(height: SirkuitSpacing.s8),
                                      SirkuitButton(
                                        label: 'Lihat paket kelas',
                                        onPressed: _openPricelist,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s16),

                // Banner Mode wajib tonton (Figma 153:15566 / 5:255)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgBrandSubtle,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    border: isDark
                        ? Border.all(
                            color: tokens.textBrand.withValues(alpha: 0.25),
                          )
                        : null,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.lock_clock_outlined,
                        size: 20,
                        color: tokens.textBrand,
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      Expanded(
                        child: Text(
                          'Mode wajib tonton: video tidak bisa dipercepat atau dilewati.',
                          style: SirkuitTypography.bodySm(tokens.textBrand),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s16),

                // Judul materi (Figma 5:258)
                Text(
                  widget.title ?? 'Materi video',
                  style: SirkuitTypography.titleLg(tokens.textPrimary).copyWith(
                    fontSize: 22,
                    height: 28 / 22,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Video pembelajaran · wajib ditonton berurutan',
                  style: SirkuitTypography.bodyMd(tokens.textSecondary),
                ),

                // WatchTrack dengan marker 95% (Figma 5:260)
                if (snapshot != null) ...[
                  const SizedBox(height: SirkuitSpacing.s16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        snapshot.completed
                            ? 'Video selesai · dikonfirmasi server'
                            : 'Ditonton ${snapshot.percent.toStringAsFixed(0)}%',
                        style: SirkuitTypography.labelMd(
                          snapshot.completed
                              ? tokens.textSuccess
                              : tokens.textSecondary,
                        ),
                      ),
                      Text(
                        'Target 95%',
                        style: SirkuitTypography.labelMd(tokens.textBrand),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final double w = constraints.maxWidth;
                      final double frac = (snapshot.percent / 100).clamp(
                        0.0,
                        1.0,
                      );
                      return SizedBox(
                        height: 14,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.centerLeft,
                          children: [
                            Container(
                              height: 8,
                              width: w,
                              decoration: BoxDecoration(
                                color: tokens.progressTrack,
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.rFull,
                                ),
                              ),
                            ),
                            Container(
                              height: 8,
                              width: w * frac,
                              decoration: BoxDecoration(
                                color: snapshot.completed
                                    ? tokens.progressDone
                                    : tokens.progressFill,
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.rFull,
                                ),
                              ),
                            ),
                            Positioned(
                              left: (w * 0.95).clamp(0.0, math.max(0.0, w - 2)),
                              top: 0,
                              child: Container(
                                width: 2,
                                height: 14,
                                color: tokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 6),
                  Text(
                    snapshot.completed
                        ? 'Cakupan tontonan telah memenuhi syarat.'
                        : 'Tersimpan: ${snapshot.percent.toStringAsFixed(1)}% · selesai pada cakupan 95%',
                    style: SirkuitTypography.bodySm(tokens.textSecondary),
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgMuted,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    border: isDark
                        ? Border.all(color: tokens.borderDefault)
                        : null,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SirkuitIcon(SirkuitIconName.info, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Video memerlukan internet. Progres disimpan setiap 5 detik; bagian terakhir yang belum tersimpan mungkin perlu diulang.',
                          style: SirkuitTypography.bodySm(tokens.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );

            final Widget playlistColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (widget.playlist.isNotEmpty) ...[
                  if (!isSplit) const SizedBox(height: SirkuitSpacing.s20),
                  Text(
                    'Berikutnya di modul ini',
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  for (int i = 0; i < widget.playlist.length; i++) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: i == widget.currentIndex
                            ? tokens.bgBrandSubtle
                            : tokens.bgSurface,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                        border: isDark
                            ? Border.all(
                                color: i == widget.currentIndex
                                    ? tokens.textBrand.withValues(alpha: 0.35)
                                    : tokens.borderDefault,
                              )
                            : null,
                        boxShadow: i == widget.currentIndex
                            ? null
                            : SirkuitShadows.card(isDark),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            i < widget.currentIndex
                                ? Icons.check_circle_rounded
                                : i == widget.currentIndex
                                ? Icons.play_circle_filled_rounded
                                : Icons.lock_rounded,
                            size: 24,
                            color: i < widget.currentIndex
                                ? tokens.textSuccess
                                : i == widget.currentIndex
                                ? tokens.textBrand
                                : tokens.textDisabled,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  (widget.playlist[i]['title'] ?? 'Materi')
                                      .toString(),
                                  style: SirkuitTypography.titleSm(
                                    i <= widget.currentIndex
                                        ? tokens.textPrimary
                                        : tokens.textDisabled,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  i == widget.currentIndex
                                      ? 'Sedang ditonton'
                                      : i < widget.currentIndex
                                      ? 'Selesai'
                                      : 'Terbuka setelah materi sebelumnya',
                                  style: SirkuitTypography.bodySm(
                                    tokens.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            );

            return SirkuitAdaptiveBody(
              maxWidth: isSplit ? 1160 : 840,
              padding: EdgeInsets.zero,
              child: ListView(
                padding: EdgeInsets.all(
                  isSplit ? SirkuitSpacing.s24 : SirkuitSpacing.s16,
                ),
                children: [
                  if (isSplit)
                    SirkuitSplitLayout(
                      primaryFlex: 6,
                      secondaryFlex: 4,
                      spacing: SirkuitSpacing.s24,
                      primary: playerAndInfo,
                      secondary: playlistColumn,
                    )
                  else ...[
                    playerAndInfo,
                    playlistColumn,
                  ],
                ],
              ),
            );
          },
        ),
      ),
      bottomNavigationBar: widget.isPreview
          ? SafeArea(
              top: false,
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  border: Border(top: BorderSide(color: tokens.borderDefault)),
                ),
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: SirkuitAdaptiveBody(
                  maxWidth: 840,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Kamu sedang melihat preview gratis.',
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      SirkuitButton(
                        label: _buyLabel,
                        onPressed: _openPricelist,
                      ),
                    ],
                  ),
                ),
              ),
            )
          : (_controller != null && snapshot != null
                ? SafeArea(
                    top: false,
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        border: Border(
                          top: BorderSide(color: tokens.borderDefault),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                      child: SirkuitAdaptiveBody(
                        maxWidth: 840,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              snapshot.completed
                                  ? 'Video selesai · kamu bisa melanjutkan ke materi berikutnya'
                                  : 'Tombol aktif setelah kamu menonton 95%',
                              style: SirkuitTypography.bodySm(
                                tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            SirkuitButton(
                              label: 'Kembali ke silabus',
                              onPressed: snapshot.completed
                                  ? () => Navigator.of(context).maybePop()
                                  : null,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : null),
      ),
      ),
    );
  }
}
