import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../../../core/network/api_client.dart';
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
    final quiz = _quiz;
    if (quiz == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Kuis')),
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
            appBar: AppBar(title: const Text('Kuis')),
            body: SafeArea(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(title, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: 12),
                  if (quiz.busy)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Menyinkronkan kuis',
                    ),
                  if (failure != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      failure.message,
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                        onPressed: quiz.busy
                            ? null
                            : !quiz.current
                            ? () => Navigator.of(context).maybePop()
                            : failure.retryable
                            ? quiz.retry
                            : quiz.load,
                        icon: const Icon(Icons.refresh),
                        label: Text(
                          !quiz.current
                              ? 'Kembali'
                              : failure.retryable
                              ? 'Coba sinkronkan lagi'
                              : 'Muat ulang kuis',
                        ),
                      ),
                    ),
                  ],
                  if (attempt == null && overview != null) ...[
                    Text(
                      'Nilai lulus: ${overview.passingScore}/100 · nilai ${_policy(overview.gradingPolicy)}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      overview.timeLimitMinutes == null
                          ? 'Tanpa batas waktu'
                          : 'Waktu: ${overview.timeLimitMinutes} menit, dihitung server',
                    ),
                    Text(
                      overview.remaining == null
                          ? 'Percobaan tanpa batas'
                          : 'Sisa percobaan: ${overview.remaining}',
                    ),
                  ],
                  if (attempt?.active == true) ...[
                    const SizedBox(height: 16),
                    Text(
                      'Nilai lulus: ${attempt!.passingScore}/100 · nilai ${_policy(attempt.gradingPolicy)}',
                    ),
                    Text(
                      attempt.deadline == null
                          ? 'Tanpa batas waktu'
                          : 'Sisa waktu: ${_time(quiz.remainingSeconds!)}',
                    ),
                    const SizedBox(height: 8),
                    Text(
                      failure != null || quiz.dirty || quiz.hasPending
                          ? 'Ada jawaban belum tersimpan'
                          : 'Semua jawaban saat ini tersimpan di server',
                    ),
                    const SizedBox(height: 24),
                    ..._question(quiz),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        OutlinedButton.icon(
                          onPressed: quiz.busy || failure != null
                              ? null
                              : quiz.flush,
                          icon: const Icon(Icons.save_outlined),
                          label: const Text('Simpan sekarang'),
                        ),
                        FilledButton.icon(
                          onPressed: quiz.busy || !quiz.canAnswer
                              ? null
                              : _confirmSubmit,
                          icon: const Icon(Icons.check),
                          label: const Text('Kumpulkan jawaban'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Jawaban disimpan otomatis setelah jeda mengetuk. Tunggu konfirmasi tersimpan sebelum menutup aplikasi. Jika waktu habis, server menilai jawaban yang sudah tersimpan.',
                    ),
                  ] else if (attempt != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      attempt.status == 'invalidated'
                          ? 'Sumber materi berubah'
                          : attempt.gradeStatus == 'pending_review'
                          ? 'Menunggu penilaian'
                          : attempt.passed
                          ? 'Kuis lulus'
                          : 'Kuis belum lulus',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    if (attempt.score != null)
                      Text(
                        'Nilai: ${_score(attempt.score!)}/100 · minimum ${attempt.passingScore}',
                      ),
                    if (attempt.gradeStatus == 'pending_review')
                      const Text(
                        'Jawaban menunggu review. Nilai dan feedback hanya tampil setelah dipublikasikan.',
                      ),
                    for (final feedback in attempt.feedback)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          'Soal ${attempt.questions.indexWhere((q) => q.id == feedback['question_id']) + 1}: ${feedback['points']} poin. ${feedback['feedback']}',
                        ),
                      ),
                    if (attempt.status == 'expired')
                      const Text(
                        'Waktu habis. Hasil dihitung dari jawaban yang tersimpan sebelum deadline.',
                      ),
                    if (attempt.status == 'invalidated')
                      const Text(
                        'Attempt lama tidak dinilai. Buka ringkasan untuk memulai pada sumber terbaru.',
                      ),
                    const SizedBox(height: 12),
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
                      ),
                      Text(
                        overview.remaining == null
                            ? 'Percobaan tanpa batas'
                            : 'Sisa percobaan: ${overview.remaining}',
                      ),
                    ],
                    OutlinedButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text('Kembali ke silabus'),
                    ),
                  ],
                  if (overview != null &&
                      attempt?.active != true &&
                      overview.canStart &&
                      failure == null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FilledButton.icon(
                        onPressed: quiz.busy
                            ? null
                            : () {
                                _index = 0;
                                quiz.start();
                              },
                        icon: const Icon(Icons.play_arrow),
                        label: Text(
                          attempt == null ? 'Mulai kuis' : 'Coba lagi',
                        ),
                      ),
                    ),
                  if (overview != null && !overview.canStart && attempt == null)
                    const Text(
                      'Percobaan belum tersedia. Periksa batas percobaan dan hasil kuis.',
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _question(QuizController quiz) {
    final questions = quiz.attempt!.questions;
    final index = _index.clamp(0, questions.length - 1);
    final question = questions[index];
    return [
      Text(
        'Soal ${index + 1} dari ${questions.length}',
        style: Theme.of(context).textTheme.labelLarge,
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
      const SizedBox(height: 12),
      Text(question.text, style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      if (question.type == 'mcq')
        RadioGroup<String>(
          groupValue: quiz.selected[question.id],
          onChanged: (v) => quiz.choose(question.id, v),
          child: Column(
            children: [
              for (final option in question.options)
                RadioListTile<String>(
                  value: option.value,
                  title: Text(option.label),
                  enabled: quiz.canAnswer,
                  contentPadding: EdgeInsets.zero,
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
            border: const OutlineInputBorder(),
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
