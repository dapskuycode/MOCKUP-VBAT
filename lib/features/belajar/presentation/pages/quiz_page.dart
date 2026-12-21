import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../data/repositories/quiz_repository.dart';
import '../bloc/quiz_controller.dart';

class QuizPage extends StatefulWidget {
  final int? quizId;
  final QuizRepository? repository;
  const QuizPage({super.key, this.quizId, this.repository});
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage>
    with WidgetsBindingObserver, SecureScreenMixin {
  QuizController? _quiz;
  Timer? _timer;
  int _index = 0;
  int _accessTicks = 0;
  bool _allowLeave = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.quizId != null && widget.quizId! > 0) {
      _quiz = QuizController(
        widget.repository ?? QuizRepository(ApiClient(dio: Dio())),
        widget.quizId!,
      );
      _quiz!.load();
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _quiz?.checkDeadline();
        if (++_accessTicks % 30 == 0) _quiz?.refreshAccess();
        if (mounted && _quiz?.attempt?.active == true) setState(() {});
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.resumed) {
      _quiz?.flush();
      _quiz?.checkDeadline();
      if (state == AppLifecycleState.resumed) _quiz?.refreshAccess();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _quiz?.dispose();
    super.dispose();
  }

  Future<void> _confirmSubmit() async {
    final quiz = _quiz!;
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final count = quiz.selected.values.where((v) => v != null).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          side: isDark
              ? BorderSide(color: tokens.borderDefault)
              : BorderSide.none,
        ),
        title: Text(
          'Kumpulkan jawaban?',
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
        content: Text(
          '$count dari ${quiz.attempt!.questions.length} soal dijawab. Jawaban akan disimpan sebelum dikumpulkan. Soal kosong bernilai nol; hasil final tidak dapat diedit.',
          style: SirkuitTypography.bodyMd(tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Periksa lagi'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tokens.actionPrimary,
              foregroundColor: tokens.actionOnPrimary,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kumpulkan'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await quiz.submit();
  }

  Future<void> _confirmLeave() async {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          side: isDark
              ? BorderSide(color: tokens.borderDefault)
              : BorderSide.none,
        ),
        title: Text(
          'Jawaban belum tersimpan',
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
        content: Text(
          'Keluar sekarang dapat menghilangkan perubahan terakhir. Attempt dan batas waktu server tetap berjalan.',
          style: SirkuitTypography.bodyMd(tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Tetap di kuis'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) {
      setState(() {
        _allowLeave = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.of(context).maybePop();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final quiz = _quiz;
    if (quiz == null) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: tokens.bgCanvas,
          appBar: AppBar(
            backgroundColor: tokens.bgSurface,
            foregroundColor: tokens.textPrimary,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 56,
            titleSpacing: 4,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
              tooltip: 'Kembali',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: Text(
              'Kuis',
              style: SirkuitTypography.titleSm(tokens.textPrimary),
            ),
          ),
          body: SafeArea(
            child: const SirkuitStateView(
              icon: SirkuitIconName.info,
              title: 'Kuis tidak ditemukan',
              description:
                  'Tautan kuis belum memiliki ID yang valid. Buka kuis dari silabus kelas.',
            ),
          ),
        ),
      );
    }
    return AnimatedBuilder(
      animation: quiz,
      builder: (context, _) {
        final attempt = quiz.attempt;
        final overview = quiz.overview;
        final failure = quiz.failure;
        final hasUnsaved = quiz.dirty || quiz.hasPending;
        final title = attempt?.title ?? overview?.title ?? 'Kuis';
        return PopScope(
          canPop: _allowLeave || !hasUnsaved,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop) _confirmLeave();
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: isDark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark,
            child: Scaffold(
              backgroundColor: tokens.bgCanvas,
              appBar: AppBar(
                backgroundColor: tokens.bgSurface,
                foregroundColor: tokens.textPrimary,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                scrolledUnderElevation: 0,
                toolbarHeight: 56,
                titleSpacing: 4,
                leading: IconButton(
                  icon: Icon(
                    Icons.arrow_back_rounded,
                    color: tokens.textPrimary,
                  ),
                  tooltip: 'Kembali',
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                title: Text(
                  attempt != null && !attempt.active ? 'Hasil kuis' : title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                actions: [
                  if (attempt?.active == true)
                    IconButton(
                      icon: Icon(
                        Icons.close_rounded,
                        color: tokens.textPrimary,
                      ),
                      tooltip: 'Tutup kuis',
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                ],
              ),
              body: SafeArea(
                child: SirkuitAdaptiveBody(
                  maxWidth: 720,
                  padding: EdgeInsets.zero,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(
                      SirkuitSpacing.s16,
                      SirkuitSpacing.s16,
                      SirkuitSpacing.s16,
                      SirkuitSpacing.s32,
                    ),
                    children: [
                      if (quiz.busy) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.rFull,
                          ),
                          child: LinearProgressIndicator(
                            minHeight: 4,
                            color: tokens.actionPrimary,
                            backgroundColor: tokens.progressTrack,
                            semanticsLabel: 'Menyinkronkan kuis',
                          ),
                        ),
                        const SizedBox(height: SirkuitSpacing.s12),
                      ],
                      if (failure != null) ...[
                        _buildFailureCard(quiz, failure, tokens),
                        const SizedBox(height: SirkuitSpacing.s16),
                      ],
                      if (attempt == null && overview != null)
                        ..._buildOverviewSection(overview, tokens),
                      if (attempt?.active == true)
                        ..._question(quiz, tokens, isDark),
                      if (attempt != null && !attempt.active)
                        ..._buildResultSection(
                          quiz,
                          attempt,
                          overview,
                          tokens,
                          isDark,
                        ),
                      if (overview != null &&
                          !overview.canStart &&
                          attempt == null)
                        Container(
                          padding: const EdgeInsets.all(SirkuitSpacing.s16),
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                            border: isDark
                                ? Border.all(color: tokens.borderDefault)
                                : null,
                          ),
                          child: Text(
                            'Percobaan belum tersedia. Periksa batas percobaan dan hasil kuis.',
                            style: SirkuitTypography.bodyMd(tokens.textSecondary),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              bottomNavigationBar: _buildStickyBottomBar(
                quiz,
                attempt,
                overview,
                failure,
                tokens,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFailureCard(
    QuizController quiz,
    QuizFailure failure,
    SirkuitColors tokens,
  ) {
    return Container(
      padding: const EdgeInsets.all(SirkuitSpacing.s12),
      decoration: BoxDecoration(
        color: tokens.statusDanger.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: tokens.statusDanger.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            failure.message,
            style: SirkuitTypography.bodyMd(tokens.textDanger),
          ),
          const SizedBox(height: SirkuitSpacing.s12),
          SirkuitButton(
            label: !quiz.current
                ? 'Kembali'
                : failure.retryable
                ? 'Coba sinkronkan lagi'
                : 'Muat ulang kuis',
            expand: false,
            leading: const Icon(Icons.refresh_rounded, size: 18),
            onPressed: quiz.busy
                ? null
                : !quiz.current
                ? () => Navigator.of(context).maybePop()
                : failure.retryable
                ? quiz.retry
                : quiz.load,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildOverviewSection(
    QuizOverview overview,
    SirkuitColors tokens,
  ) {
    return [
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
              overview.title,
              style: SirkuitTypography.titleMd(tokens.textPrimary),
            ),
            const SizedBox(height: SirkuitSpacing.s12),
            Text(
              'Nilai lulus: ${overview.passingScore}/100 · nilai ${_policy(overview.gradingPolicy)}',
              style: SirkuitTypography.labelLg(tokens.textPrimary),
            ),
            const SizedBox(height: SirkuitSpacing.s8),
            Text(
              overview.timeLimitMinutes == null
                  ? 'Tanpa batas waktu'
                  : 'Waktu: ${overview.timeLimitMinutes} menit, dihitung server',
              style: SirkuitTypography.bodyMd(tokens.textSecondary),
            ),
            const SizedBox(height: SirkuitSpacing.s4),
            Text(
              overview.remaining == null
                  ? 'Percobaan tanpa batas'
                  : 'Sisa percobaan: ${overview.remaining}',
              style: SirkuitTypography.bodyMd(tokens.textSecondary),
            ),
          ],
        ),
      ),
    ];
  }

  List<Widget> _buildResultSection(
    QuizController quiz,
    QuizAttemptData attempt,
    QuizOverview? overview,
    SirkuitColors tokens,
    bool isDark,
  ) {
    final bool isPending = attempt.gradeStatus == 'pending_review';
    final bool isInvalid = attempt.status == 'invalidated';
    final Color statusBorder = isInvalid
        ? tokens.statusWarning
        : isPending
        ? tokens.actionPrimary
        : attempt.passed
        ? tokens.statusSuccess
        : tokens.statusDanger;
    final Color statusText = isInvalid
        ? tokens.textWarning
        : isPending
        ? tokens.textBrand
        : attempt.passed
        ? tokens.textSuccess
        : tokens.textDanger;
    final IconData statusIcon = isInvalid
        ? Icons.warning_amber_rounded
        : isPending
        ? Icons.hourglass_top_rounded
        : attempt.passed
        ? Icons.check_circle_rounded
        : Icons.cancel_rounded;
    final String statusLabel = isInvalid
        ? 'Sumber materi berubah'
        : isPending
        ? 'Menunggu penilaian'
        : attempt.passed
        ? 'Kuis lulus'
        : 'Kuis belum lulus';

    return [
      Container(
        padding: const EdgeInsets.all(SirkuitSpacing.s20),
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          border: isDark ? Border.all(color: tokens.borderDefault) : null,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                border: Border.all(color: statusBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(statusIcon, size: 16, color: statusText),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      statusLabel,
                      style: SirkuitTypography.labelMd(statusText),
                    ),
                  ),
                ],
              ),
            ),
            if (attempt.score != null) ...[
              const SizedBox(height: SirkuitSpacing.s4),
              Text(
                _score(attempt.score!),
                style: SirkuitTypography.display(statusText),
              ),
              const SizedBox(height: SirkuitSpacing.s4),
              Text(
                'Nilai: ${_score(attempt.score!)}/100 · minimum ${attempt.passingScore}',
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
            ],
            if (isPending) ...[
              const SizedBox(height: SirkuitSpacing.s8),
              Text(
                'Jawaban menunggu review. Nilai dan feedback hanya tampil setelah dipublikasikan.',
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
            ],
          ],
        ),
      ),
      if (attempt.status == 'expired' ||
          attempt.status == 'invalidated' ||
          overview != null) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(SirkuitSpacing.s12),
          decoration: BoxDecoration(
            color: tokens.bgMuted,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: isDark ? Border.all(color: tokens.borderDefault) : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.replay_rounded, size: 20, color: tokens.textWarning),
              const SizedBox(width: SirkuitSpacing.s8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (attempt.status == 'expired')
                      Text(
                        'Waktu habis. Hasil dihitung dari jawaban yang tersimpan sebelum deadline.',
                        style: SirkuitTypography.bodySm(tokens.textPrimary),
                      ),
                    if (attempt.status == 'invalidated')
                      Text(
                        'Attempt lama tidak dinilai. Buka ringkasan untuk memulai pada sumber terbaru.',
                        style: SirkuitTypography.bodySm(tokens.textPrimary),
                      ),
                    if (overview != null) ...[
                      Text(
                        'Nilai ${_policy(overview.gradingPolicy)}: ${overview.bestScore == null ? 'Belum ada' : _score(overview.bestScore!)}/100',
                        style: SirkuitTypography.labelMd(tokens.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        overview.remaining == null
                            ? 'Percobaan tanpa batas'
                            : 'Sisa percobaan: ${overview.remaining}',
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      if (attempt.feedback.isNotEmpty) ...[
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(SirkuitSpacing.s16),
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
            border: isDark ? Border.all(color: tokens.borderDefault) : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Ringkasan jawaban',
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              const SizedBox(height: 10),
              for (var i = 0; i < attempt.feedback.length; i++) ...[
                Builder(
                  builder: (context) {
                    final feedback = attempt.feedback[i];
                    final qNum =
                        attempt.questions.indexWhere(
                          (q) => q.id == feedback['question_id'],
                        ) +
                        1;
                    final note = (feedback['feedback'] ?? '')
                        .toString()
                        .trim();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                qNum > 0 ? 'Soal $qNum' : 'Soal ${i + 1}',
                                style: SirkuitTypography.bodyMd(
                                  tokens.textSecondary,
                                ),
                              ),
                            ),
                            Text(
                              '${feedback['points']} poin',
                              style: SirkuitTypography.labelMd(
                                tokens.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        if (note.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            note,
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                if (i < attempt.feedback.length - 1)
                  const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ],
      if (overview == null) ...[
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerLeft,
          child: SirkuitButton(
            label: 'Lihat ringkasan dan percobaan tersisa',
            variant: SirkuitButtonVariant.secondary,
            expand: false,
            onPressed: quiz.busy ? null : quiz.load,
          ),
        ),
      ],
    ];
  }

  Widget? _buildStickyBottomBar(
    QuizController quiz,
    QuizAttemptData? attempt,
    QuizOverview? overview,
    QuizFailure? failure,
    SirkuitColors tokens,
  ) {
    Widget? inner;
    if (attempt?.active == true) {
      final questions = attempt!.questions;
      final index = _index.clamp(0, questions.length - 1);
      final currentQuestion = questions[index];
      final bool isLast = index + 1 >= questions.length;
      final String submitLabel = currentQuestion.type == 'case_study'
          ? 'Kirim jawaban'
          : 'Kumpulkan jawaban';
      final Widget primaryBtn = isLast
          ? SirkuitButton(
              label: submitLabel,
              onPressed: quiz.busy || !quiz.canAnswer ? null : _confirmSubmit,
            )
          : SirkuitButton(
              label: 'Soal berikutnya',
              onPressed: () => setState(() {
                _index = index + 1;
              }),
            );
      inner = index > 0
          ? Row(
              children: [
                Expanded(
                  child: SirkuitButton(
                    label: 'Sebelumnya',
                    variant: SirkuitButtonVariant.secondary,
                    onPressed: () => setState(() {
                      _index = index - 1;
                    }),
                  ),
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(flex: 2, child: primaryBtn),
              ],
            )
          : primaryBtn;
    } else if (attempt != null && !attempt.active) {
      final bool canRetry =
          overview != null && overview.canStart && failure == null;
      final Widget backBtn = SirkuitButton(
        label: 'Ke silabus',
        variant: canRetry
            ? SirkuitButtonVariant.secondary
            : SirkuitButtonVariant.primary,
        onPressed: () => Navigator.of(context).maybePop(),
      );
      inner = canRetry
          ? Row(
              children: [
                Expanded(child: backBtn),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: SirkuitButton(
                    label: 'Coba lagi',
                    onPressed: quiz.busy
                        ? null
                        : () {
                            _index = 0;
                            quiz.start();
                          },
                  ),
                ),
              ],
            )
          : backBtn;
    } else if (overview != null && overview.canStart && failure == null) {
      inner = SirkuitButton(
        label: 'Mulai kuis',
        leading: const Icon(Icons.play_arrow_rounded, size: 20),
        onPressed: quiz.busy
            ? null
            : () {
                _index = 0;
                quiz.start();
              },
      );
    }

    if (inner == null) return null;
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(top: BorderSide(color: tokens.borderDefault)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
              ),
              child: inner,
            ),
          ),
        ),
      ),
    );
  }

  int _countWords(String? text) {
    final trimmed = text?.trim() ?? '';
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  Widget _buildQuestionTypeChips(
    String activeType,
    SirkuitColors tokens,
    bool isDark,
  ) {
    const types = [
      ('mcq', 'Pilihan ganda'),
      ('short_answer', 'Jawaban singkat'),
      ('case_study', 'Studi kasus'),
    ];
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final entry in types)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: activeType == entry.$1
                  ? tokens.bgBrandSubtle
                  : tokens.bgMuted,
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              border: isDark
                  ? Border.all(
                      color: activeType == entry.$1
                          ? tokens.textBrand.withValues(alpha: 0.35)
                          : tokens.borderDefault,
                    )
                  : null,
            ),
            child: Text(
              entry.$2,
              style: SirkuitTypography.labelMd(
                activeType == entry.$1 ? tokens.textBrand : tokens.textSecondary,
              ).copyWith(
                fontWeight: activeType == entry.$1
                    ? FontWeight.w700
                    : FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  List<Widget> _question(QuizController quiz, SirkuitColors tokens, bool isDark) {
    final attempt = quiz.attempt!;
    final overview = quiz.overview;
    final questions = attempt.questions;
    final index = _index.clamp(0, questions.length - 1);
    final question = questions[index];
    final bool hasUnsaved =
        quiz.failure != null || quiz.dirty || quiz.hasPending;
    final bool hasMultiple = questions.length > 1;
    final bool isLast = index + 1 >= questions.length;
    final String pillText =
        attempt.maxAttempts > 0 && overview?.remaining != null
        ? 'Percobaan ${(attempt.maxAttempts - overview!.remaining!).clamp(1, attempt.maxAttempts)} dari ${attempt.maxAttempts}'
        : attempt.deadline != null && quiz.remainingSeconds != null
        ? 'Sisa ${_time(quiz.remainingSeconds!)}'
        : attempt.maxAttempts > 0
        ? 'Maks. ${attempt.maxAttempts} percobaan'
        : 'Lulus ${attempt.passingScore}/100';

    return [
      SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: SirkuitSpacing.s8,
          runSpacing: SirkuitSpacing.s8,
          children: [
            Text(
              'Soal ${index + 1} dari ${questions.length}',
              style: SirkuitTypography.labelLg(tokens.textPrimary),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: tokens.bgMuted,
                borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                border: isDark
                    ? Border.all(color: tokens.borderDefault)
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    attempt.deadline != null &&
                            !(attempt.maxAttempts > 0 &&
                                overview?.remaining != null)
                        ? Icons.schedule_rounded
                        : Icons.replay_rounded,
                    size: 16,
                    color: tokens.textWarning,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      pillText,
                      style: SirkuitTypography.labelMd(tokens.textWarning),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: SirkuitSpacing.s16),
      Row(
        children: [
          for (var i = 0; i < questions.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() {
                  _index = i;
                }),
                child: Container(
                  height: 6,
                  margin: EdgeInsets.only(
                    right: i < questions.length - 1 ? 4 : 0,
                  ),
                  decoration: BoxDecoration(
                    color: i < index
                        ? tokens.progressDone
                        : i == index
                        ? tokens.actionPrimary
                        : tokens.progressTrack,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: SirkuitSpacing.s16),
      _buildQuestionTypeChips(question.type, tokens, isDark),
      const SizedBox(height: SirkuitSpacing.s16),
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          border: isDark ? Border.all(color: tokens.borderDefault) : null,
          boxShadow: SirkuitShadows.card(isDark),
        ),
        child: Text(
          question.text,
          style: SirkuitTypography.bodyLg(tokens.textPrimary),
        ),
      ),
      const SizedBox(height: SirkuitSpacing.s16),
      if (question.type == 'mcq')
        for (var i = 0; i < question.options.length; i++) ...[
          Semantics(
            inMutuallyExclusiveGroup: true,
            checked: quiz.selected[question.id] == question.options[i].value,
            selected: quiz.selected[question.id] == question.options[i].value,
            button: true,
            child: SirkuitQuizOption(
              label: question.options[i].label,
              state: quiz.selected[question.id] == question.options[i].value
                  ? SirkuitQuizOptionState.selected
                  : SirkuitQuizOptionState.normal,
              onTap: quiz.canAnswer
                  ? () => quiz.choose(question.id, question.options[i].value)
                  : null,
            ),
          ),
          if (i < question.options.length - 1)
            const SizedBox(height: SirkuitSpacing.s12),
        ]
      else ...[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: Border.all(color: tokens.borderInput),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Jawabanmu',
                style: SirkuitTypography.labelMd(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              TextFormField(
                key: ValueKey(
                  '${attempt.id}:${question.id}:${quiz.answerEpoch}',
                ),
                initialValue: quiz.selected[question.id] ?? '',
                enabled: quiz.canAnswer,
                maxLength: 5000,
                buildCounter: (
                  _, {
                  required currentLength,
                  required isFocused,
                  maxLength,
                }) => null,
                minLines: question.type == 'case_study' ? 4 : 2,
                maxLines: 8,
                style: SirkuitTypography.bodyMd(
                  tokens.textPrimary,
                ).copyWith(height: 20 / 14),
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  disabledBorder: InputBorder.none,
                  hintText: question.type == 'case_study'
                      ? 'Tuliskan urutan diagnosa dan perbaikan...'
                      : 'Tuliskan jawaban singkat...',
                  hintStyle: SirkuitTypography.bodyMd(tokens.textDisabled),
                ),
                onChanged: (value) => quiz.choose(question.id, value),
              ),
            ],
          ),
        ),
        const SizedBox(height: SirkuitSpacing.s16),
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: SirkuitSpacing.s8,
            runSpacing: SirkuitSpacing.s4,
            children: [
              Text(
                question.type == 'case_study'
                    ? 'Dinilai otomatis dengan kata kunci'
                    : 'Jawaban singkat dinilai sesuai kunci',
                style: SirkuitTypography.bodySm(tokens.textTertiary),
              ),
              Text(
                question.type == 'case_study'
                    ? '${_countWords(quiz.selected[question.id])} / min. 30 kata'
                    : '${_countWords(quiz.selected[question.id])} kata',
                style: SirkuitTypography.labelMd(tokens.textSecondary),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: SirkuitSpacing.s16),
      Wrap(
        spacing: SirkuitSpacing.s8,
        runSpacing: SirkuitSpacing.s8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilterChip(
            selected: quiz.flagged.contains(question.id),
            onSelected: quiz.canAnswer
                ? (_) => quiz.toggleFlag(question.id)
                : null,
            avatar: Icon(
              quiz.flagged.contains(question.id)
                  ? Icons.flag_rounded
                  : Icons.flag_outlined,
              size: 16,
              color: quiz.flagged.contains(question.id)
                  ? tokens.textWarning
                  : tokens.textSecondary,
            ),
            label: Text(
              'Tandai ragu-ragu',
              style: SirkuitTypography.labelMd(
                quiz.flagged.contains(question.id)
                    ? tokens.textWarning
                    : tokens.textSecondary,
              ),
            ),
            backgroundColor: tokens.bgSurface,
            selectedColor: tokens.bgMuted,
            side: BorderSide(
              color: quiz.flagged.contains(question.id)
                  ? tokens.statusWarning
                  : tokens.borderDefault,
            ),
            showCheckmark: false,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
            ),
          ),
          TextButton(
            onPressed: quiz.canAnswer
                ? () => quiz.choose(question.id, null)
                : null,
            style: TextButton.styleFrom(foregroundColor: tokens.textSecondary),
            child: const Text('Kosongkan jawaban'),
          ),
          OutlinedButton.icon(
            onPressed: quiz.busy || quiz.failure != null ? null : quiz.flush,
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.textBrand,
              side: BorderSide(color: tokens.borderStrong),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              ),
            ),
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('Simpan sekarang'),
          ),
        ],
      ),
      if (hasMultiple && !isLast) ...[
        const SizedBox(height: SirkuitSpacing.s12),
        SirkuitButton(
          label: 'Kumpulkan jawaban',
          variant: SirkuitButtonVariant.secondary,
          onPressed: quiz.busy || !quiz.canAnswer ? null : _confirmSubmit,
        ),
      ],
      if (hasMultiple) ...[
        const SizedBox(height: SirkuitSpacing.s12),
        Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: Border.all(color: tokens.borderDefault),
          ),
          child: ExpansionTile(
            tilePadding: const EdgeInsets.symmetric(
              horizontal: SirkuitSpacing.s16,
            ),
            childrenPadding: const EdgeInsets.fromLTRB(
              SirkuitSpacing.s16,
              0,
              SirkuitSpacing.s16,
              SirkuitSpacing.s16,
            ),
            title: Text(
              'Navigasi soal',
              style: SirkuitTypography.labelLg(tokens.textPrimary),
            ),
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (var i = 0; i < questions.length; i++)
                      ActionChip(
                        backgroundColor: i == index
                            ? tokens.bgBrandSubtle
                            : tokens.bgMuted,
                        side: BorderSide(
                          color: i == index
                              ? tokens.actionPrimary
                              : tokens.borderDefault,
                        ),
                        label: Text(
                          '${i + 1}${quiz.flagged.contains(questions[i].id) ? ' · ragu' : ''}',
                          style: SirkuitTypography.labelMd(
                            i == index ? tokens.textBrand : tokens.textPrimary,
                          ),
                        ),
                        onPressed: () => setState(() {
                          _index = i;
                        }),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
      const SizedBox(height: SirkuitSpacing.s12),
      Container(
        padding: const EdgeInsets.all(SirkuitSpacing.s12),
        decoration: BoxDecoration(
          color: tokens.bgMuted,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          border: isDark ? Border.all(color: tokens.borderDefault) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nilai lulus: ${attempt.passingScore}/100 · nilai ${_policy(attempt.gradingPolicy)}',
              style: SirkuitTypography.labelMd(tokens.textPrimary),
            ),
            if (attempt.deadline != null) ...[
              const SizedBox(height: 2),
              Text(
                'Sisa waktu: ${_time(quiz.remainingSeconds!)}',
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
            ],
            const SizedBox(height: SirkuitSpacing.s4),
            Text(
              hasUnsaved
                  ? 'Ada jawaban belum tersimpan'
                  : 'Semua jawaban saat ini tersimpan di server',
              style: SirkuitTypography.labelSm(
                hasUnsaved ? tokens.textWarning : tokens.textSuccess,
              ),
            ),
            const SizedBox(height: SirkuitSpacing.s4),
            Text(
              'Jawaban disimpan otomatis setelah jeda mengetuk. Tunggu konfirmasi tersimpan sebelum menutup aplikasi. Jika waktu habis, server menilai jawaban yang sudah tersimpan.',
              style: SirkuitTypography.bodySm(tokens.textTertiary),
            ),
          ],
        ),
      ),
    ];
  }

  String _score(double value) => value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
  String _policy(String value) => switch (value) {
    'latest' => 'terakhir',
    'average' => 'rata-rata',
    _ => 'tertinggi',
  };

  String _time(int seconds) {
    final safe = seconds < 0 ? 0 : seconds;
    return '${safe ~/ 60}:${(safe % 60).toString().padLeft(2, '0')}';
  }
}
