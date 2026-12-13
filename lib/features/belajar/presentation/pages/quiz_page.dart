import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../data/repositories/quiz_repository.dart';
import '../bloc/quiz_controller.dart';

class QuizPage extends StatefulWidget {
  final int? quizId;
  final QuizRepository? repository;
  const QuizPage({super.key, this.quizId, this.repository});
  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> with WidgetsBindingObserver {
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
    final count = quiz.selected.values.where((v) => v != null).length;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kumpulkan jawaban?'),
        content: Text(
          '$count dari ${quiz.attempt!.questions.length} soal dijawab. Jawaban akan disimpan sebelum dikumpulkan. Soal kosong bernilai nol; hasil final tidak dapat diedit.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Periksa lagi'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Kumpulkan'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) await quiz.submit();
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Jawaban belum tersimpan'),
        content: const Text(
          'Keluar sekarang dapat menghilangkan perubahan terakhir. Attempt dan batas waktu server tetap berjalan.',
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
    final quiz = _quiz;
    if (quiz == null) {
      return Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          elevation: 0,
          title: Text('Kuis', style: SirkuitTypography.titleMd(tokens.textPrimary)),
        ),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Tautan kuis belum memiliki ID yang valid. Buka kuis dari silabus kelas.',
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
          child: Scaffold(
            backgroundColor: tokens.bgCanvas,
            appBar: AppBar(
              backgroundColor: tokens.bgSurface,
              elevation: 0,
              title: Text(
                'Kuis',
                style: SirkuitTypography.titleMd(tokens.textPrimary),
              ),
            ),
            body: SafeArea(
              child: SirkuitAdaptiveBody(
                maxWidth: 720,
                padding: EdgeInsets.zero,
                child: ListView(
                  padding: const EdgeInsets.all(SirkuitSpacing.s16),
                  children: [
                    Text(title, style: SirkuitTypography.titleLg(tokens.textPrimary)),
                    const SizedBox(height: SirkuitSpacing.s12),
                    if (quiz.busy)
                      const LinearProgressIndicator(
                        semanticsLabel: 'Menyinkronkan kuis',
                      ),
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
                              onPressed: quiz.busy
                                  ? null
                                  : !quiz.current
                                  ? () => Navigator.of(context).maybePop()
                                  : failure.retryable
                                  ? quiz.retry
                                  : quiz.load,
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.actionPrimary,
                                foregroundColor: tokens.actionOnPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                                ),
                              ),
                              icon: const Icon(Icons.refresh),
                              label: Text(
                                !quiz.current
                                    ? 'Kembali'
                                    : failure.retryable
                                    ? 'Coba sinkronkan lagi'
                                    : 'Muat ulang kuis',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (attempt == null && overview != null) ...[
                      const SizedBox(height: SirkuitSpacing.s12),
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
                              'Nilai lulus: ${overview.passingScore}/100 · nilai ${_policy(overview.gradingPolicy)}',
                              style: SirkuitTypography.titleSm(tokens.textPrimary),
                            ),
                            const SizedBox(height: SirkuitSpacing.s8),
                            Text(
                              overview.timeLimitMinutes == null
                                  ? 'Tanpa batas waktu'
                                  : 'Waktu: ${overview.timeLimitMinutes} menit, dihitung server',
                              style: SirkuitTypography.bodyMd(tokens.textSecondary),
                            ),
                            Text(
                              overview.remaining == null
                                  ? 'Percobaan tanpa batas'
                                  : 'Sisa percobaan: ${overview.remaining}',
                              style: SirkuitTypography.bodyMd(tokens.textSecondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (attempt?.active == true) ...[
                      const SizedBox(height: SirkuitSpacing.s12),
                      Container(
                        padding: const EdgeInsets.all(SirkuitSpacing.s12),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                          border: Border.all(color: tokens.borderDefault),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Nilai lulus: ${attempt!.passingScore}/100 · nilai ${_policy(attempt.gradingPolicy)}',
                              style: SirkuitTypography.labelMd(tokens.textPrimary),
                            ),
                            Text(
                              attempt.deadline == null
                                  ? 'Tanpa batas waktu'
                                  : 'Sisa waktu: ${_time(quiz.remainingSeconds!)}',
                              style: SirkuitTypography.bodySm(tokens.textSecondary),
                            ),
                            const SizedBox(height: SirkuitSpacing.s4),
                            Text(
                              failure != null || quiz.dirty || quiz.hasPending
                                  ? 'Ada jawaban belum tersimpan'
                                  : 'Semua jawaban saat ini tersimpan di server',
                              style: SirkuitTypography.labelSm(
                                failure != null || quiz.dirty || quiz.hasPending
                                    ? tokens.statusWarning
                                    : tokens.textSuccess,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      ..._question(quiz, tokens),
                      const SizedBox(height: SirkuitSpacing.s20),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          OutlinedButton.icon(
                            onPressed: quiz.busy || failure != null ? null : quiz.flush,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: tokens.textBrand,
                              side: BorderSide(color: tokens.borderStrong),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                              ),
                            ),
                            icon: const Icon(Icons.save_outlined),
                            label: const Text('Simpan sekarang'),
                          ),
                          FilledButton.icon(
                            onPressed: quiz.busy || !quiz.canAnswer ? null : _confirmSubmit,
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.actionPrimary,
                              foregroundColor: tokens.actionOnPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                              ),
                            ),
                            icon: const Icon(Icons.check),
                            label: const Text('Kumpulkan jawaban'),
                          ),
                        ],
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      Text(
                        'Jawaban disimpan otomatis setelah jeda mengetuk. Tunggu konfirmasi tersimpan sebelum menutup aplikasi. Jika waktu habis, server menilai jawaban yang sudah tersimpan.',
                        style: SirkuitTypography.bodySm(tokens.textTertiary),
                      ),
                    ] else if (attempt != null) ...[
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
                              attempt.status == 'invalidated'
                                  ? 'Sumber materi berubah'
                                  : attempt.gradeStatus == 'pending_review'
                                  ? 'Menunggu penilaian'
                                  : attempt.passed
                                  ? 'Kuis lulus'
                                  : 'Kuis belum lulus',
                              style: SirkuitTypography.titleLg(tokens.textPrimary),
                            ),
                            if (attempt.score != null)
                              Text(
                                'Nilai: ${_score(attempt.score!)}/100 · minimum ${attempt.passingScore}',
                                style: SirkuitTypography.bodyMd(tokens.textSecondary),
                              ),
                            if (attempt.gradeStatus == 'pending_review')
                              Text(
                                'Jawaban menunggu review. Nilai dan feedback hanya tampil setelah dipublikasikan.',
                                style: SirkuitTypography.bodyMd(tokens.textSecondary),
                              ),
                            for (final feedback in attempt.feedback)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Text(
                                  'Soal ${attempt.questions.indexWhere((q) => q.id == feedback['question_id']) + 1}: ${feedback['points']} poin. ${feedback['feedback']}',
                                  style: SirkuitTypography.bodyMd(tokens.textPrimary),
                                ),
                              ),
                            if (attempt.status == 'expired')
                              Text(
                                'Waktu habis. Hasil dihitung dari jawaban yang tersimpan sebelum deadline.',
                                style: SirkuitTypography.bodyMd(tokens.textSecondary),
                              ),
                            if (attempt.status == 'invalidated')
                              Text(
                                'Attempt lama tidak dinilai. Buka ringkasan untuk memulai pada sumber terbaru.',
                                style: SirkuitTypography.bodyMd(tokens.textSecondary),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      if (overview == null)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton(
                            onPressed: quiz.busy ? null : quiz.load,
                            child: const Text(
                              'Lihat ringkasan dan percobaan tersisa',
                            ),
                          ),
                        ),
                      if (overview != null) ...[
                        Text(
                          'Nilai ${_policy(overview.gradingPolicy)}: ${overview.bestScore == null ? 'Belum ada' : _score(overview.bestScore!)}/100',
                          style: SirkuitTypography.bodyMd(tokens.textPrimary),
                        ),
                        Text(
                          overview.remaining == null
                              ? 'Percobaan tanpa batas'
                              : 'Sisa percobaan: ${overview.remaining}',
                          style: SirkuitTypography.bodySm(tokens.textSecondary),
                        ),
                      ],
                      const SizedBox(height: SirkuitSpacing.s8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          child: const Text('Kembali ke silabus'),
                        ),
                      ),
                    ],
                    if (overview != null &&
                        attempt?.active != true &&
                        overview.canStart &&
                        failure == null) ...[
                      const SizedBox(height: SirkuitSpacing.s12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: FilledButton.icon(
                          onPressed: quiz.busy
                              ? null
                              : () {
                                  _index = 0;
                                  quiz.start();
                                },
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.actionPrimary,
                            foregroundColor: tokens.actionOnPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                            ),
                          ),
                          icon: const Icon(Icons.play_arrow),
                          label: Text(
                            attempt == null ? 'Mulai kuis' : 'Coba lagi',
                          ),
                        ),
                      ),
                    ],
                    if (overview != null && !overview.canStart && attempt == null)
                      const Text(
                        'Percobaan belum tersedia. Periksa batas percobaan dan hasil kuis.',
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _question(QuizController quiz, SirkuitColors tokens) {
    final questions = quiz.attempt!.questions;
    final index = _index.clamp(0, questions.length - 1);
    final question = questions[index];
    return [
      Text(
        'Soal ${index + 1} dari ${questions.length}',
        style: SirkuitTypography.labelLg(tokens.textPrimary),
      ),
      const SizedBox(height: SirkuitSpacing.s8),
      Row(
        children: [
          for (var i = 0; i < questions.length; i++)
            Expanded(
              child: Container(
                height: 4,
                margin: EdgeInsets.only(right: i < questions.length - 1 ? 4 : 0),
                decoration: BoxDecoration(
                  color: i < index
                      ? tokens.progressDone
                      : i == index
                      ? tokens.actionPrimary
                      : tokens.progressTrack,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                ),
              ),
            ),
        ],
      ),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('Navigasi soal'),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < questions.length; i++)
                ActionChip(
                  label: Text(
                    '${i + 1}${quiz.flagged.contains(questions[i].id) ? ' · ragu' : ''}',
                  ),
                  onPressed: () => setState(() {
                    _index = i;
                  }),
                ),
            ],
          ),
        ],
      ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        controlAffinity: ListTileControlAffinity.leading,
        title: const Text('Tandai ragu-ragu'),
        value: quiz.flagged.contains(question.id),
        onChanged: quiz.canAnswer ? (_) => quiz.toggleFlag(question.id) : null,
      ),
      const SizedBox(height: SirkuitSpacing.s8),
      Container(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          border: Border.all(color: tokens.borderDefault),
        ),
        child: Text(
          question.text,
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
      ),
      const SizedBox(height: SirkuitSpacing.s12),
      if (question.type == 'mcq')
        RadioGroup<String>(
          groupValue: quiz.selected[question.id],
          onChanged: (v) => quiz.choose(question.id, v),
          child: Column(
            children: [
              for (final option in question.options)
                Padding(
                  padding: const EdgeInsets.only(bottom: SirkuitSpacing.s8),
                  child: Material(
                    color: quiz.selected[question.id] == option.value
                        ? tokens.bgBrandSubtle
                        : tokens.bgSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                      side: BorderSide(
                        color: quiz.selected[question.id] == option.value
                            ? tokens.actionPrimary
                            : tokens.borderDefault,
                        width:
                            quiz.selected[question.id] == option.value ? 1.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: RadioListTile<String>(
                      value: option.value,
                      title: Text(option.label),
                      enabled: quiz.canAnswer,
                      activeColor: tokens.actionPrimary,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: SirkuitSpacing.s12,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        )
      else
        TextFormField(
          key: ValueKey(
            '${quiz.attempt!.id}:${question.id}:${quiz.answerEpoch}',
          ),
          initialValue: quiz.selected[question.id] ?? '',
          enabled: quiz.canAnswer,
          maxLength: 5000,
          minLines: 3,
          maxLines: 8,
          decoration: InputDecoration(
            labelText: question.type == 'case_study'
                ? 'Analisis dan bukti Anda'
                : 'Jawaban Anda',
            filled: true,
            fillColor: tokens.bgSurface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            ),
          ),
          onChanged: (value) => quiz.choose(question.id, value),
        ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: quiz.canAnswer
              ? () => quiz.choose(question.id, null)
              : null,
          child: const Text('Kosongkan jawaban'),
        ),
      ),
      Wrap(
        spacing: 12,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: index > 0
                ? () => setState(() {
                    _index = index - 1;
                  })
                : null,
            child: const Text('Sebelumnya'),
          ),
          OutlinedButton(
            onPressed: index + 1 < questions.length
                ? () => setState(() {
                    _index = index + 1;
                  })
                : null,
            child: const Text('Berikutnya'),
          ),
        ],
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
