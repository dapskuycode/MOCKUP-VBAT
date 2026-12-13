import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../data/repositories/assignment_repository.dart';
import '../bloc/assignment_controller.dart';

typedef AttachmentPickerCallback = Future<
  ({String fileName, Uint8List bytes, String? mimeType})?
> Function();

class AssignmentPage extends StatefulWidget {
  final int? assignmentId;
  final int? courseId;
  final AssignmentRepository? repository;
  final AttachmentPickerCallback? pickAttachment;

  const AssignmentPage({
    super.key,
    this.assignmentId,
    this.courseId,
    this.repository,
    this.pickAttachment,
  });

  @override
  State<AssignmentPage> createState() => _AssignmentPageState();
}

class _AssignmentPageState extends State<AssignmentPage> {
  AssignmentController? _controller;
  late final TextEditingController _textController;
  bool _syncingText = false;

  @override
  void initState() {
    super.initState();
    _textController = TextEditingController();
    _textController.addListener(_onTextChanged);
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    if (widget.assignmentId != null && widget.assignmentId! > 0) {
      _controller = AssignmentController(
        widget.repository ?? AssignmentRepository(),
        widget.assignmentId!,
      )..addListener(_onControllerChanged);
      _controller!.load();
    }
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  void _onTextChanged() {
    if (_syncingText || _controller == null) return;
    if (_textController.text != _controller!.draftText) {
      _controller!.updateText(_textController.text);
    }
  }

  void _onControllerChanged() {
    if (!mounted || _controller == null) return;
    if (_textController.text != _controller!.draftText) {
      _syncingText = true;
      _textController.value = TextEditingValue(
        text: _controller!.draftText,
        selection: TextSelection.collapsed(
          offset: _controller!.draftText.length,
        ),
      );
      _syncingText = false;
    }
    setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _controller?.removeListener(_onControllerChanged);
    _controller?.dispose();
    _textController.dispose();
    super.dispose();
  }

  Future<void> _handleAddAttachment() async {
    final ctrl = _controller;
    if (ctrl == null || !ctrl.canEdit) return;
    if (widget.pickAttachment != null) {
      final picked = await widget.pickAttachment!();
      if (picked != null && mounted) {
        await ctrl.addAttachment(
          fileName: picked.fileName,
          bytes: picked.bytes,
          mimeType: picked.mimeType,
        );
      }
      return;
    }

    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
      );
      if (files.isEmpty || !mounted) return;
      final pickedFile = files.first;
      final bytes = await pickedFile.readAsBytes();
      if (!mounted) return;

      final ext = (pickedFile.extension ?? '').toLowerCase();
      final mimeType = switch (ext) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        _ => null,
      };

      await ctrl.addAttachment(
        fileName: pickedFile.name,
        bytes: bytes,
        mimeType: mimeType,
      );
    } catch (e) {
      debugPrint('[AssignmentPage] Gagal memilih/membaca berkas: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Berkas tidak dapat dipilih atau dibaca: $e')),
      );
    }
  }

  Future<void> _confirmAndSubmit() async {
    final ctrl = _controller;
    final detail = ctrl?.detail;
    if (ctrl == null || detail == null || !ctrl.canEdit) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Kirim tugas sekarang?'),
        content: const Text(
          'Tugas yang sudah dikirim bersifat tetap (immutable) dan akan dikunci untuk dinilai instruktur. Anda hanya dapat mengirim ulang jika instruktur mengembalikan tugas untuk revisi.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Periksa lagi'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ya, kirim tugas'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ctrl.submit();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bgColor = tokens.bgCanvas;

    if (widget.assignmentId == null || widget.assignmentId! < 1) {
      return Scaffold(
        backgroundColor: bgColor,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          elevation: 0,
          title: Text(
            'Tugas Praktik',
            style: SirkuitTypography.titleMd(tokens.textPrimary),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(SirkuitSpacing.s24),
            child: Text(
              'ID tugas tidak valid. Buka tugas dari Silabus Kelas.',
              style: SirkuitTypography.bodyMd(tokens.textSecondary),
            ),
          ),
        ),
      );
    }

    final ctrl = _controller!;
    final detail = ctrl.detail;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        title: Text(
          detail?.title ?? 'Tugas Praktik',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
        actions: [
          IconButton(
            tooltip: 'Muat ulang tugas',
            onPressed: ctrl.busy ? null : ctrl.load,
            icon: Icon(Icons.refresh, color: tokens.textPrimary),
          ),
        ],
      ),
      body: SafeArea(
        child: detail == null
            ? _buildInitialState(ctrl)
            : SirkuitAdaptiveBody(
                maxWidth: 740,
                padding: EdgeInsets.zero,
                child: RefreshIndicator(
                  onRefresh: ctrl.load,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    children: [
                      if (ctrl.failure != null)
                        _BannerBox(
                          message: ctrl.failure!.message,
                          isError: true,
                          onRetry: ctrl.failure!.retryable ? ctrl.load : null,
                        ),
                      if (ctrl.statusMessage != null)
                        _BannerBox(
                          message: ctrl.statusMessage!,
                          isError: false,
                        ),
                      _HeaderCard(detail: detail),
                      const SizedBox(height: SirkuitSpacing.s12),
                      _InstructionsCard(detail: detail),
                      if (detail.latestSubmission != null) ...[
                        const SizedBox(height: SirkuitSpacing.s12),
                        _SubmissionReceiptCard(
                          detail: detail,
                          submission: detail.latestSubmission!,
                        ),
                      ],
                      if (detail.canSubmit) ...[
                        const SizedBox(height: SirkuitSpacing.s12),
                        _ComposerCard(
                          controller: ctrl,
                          detail: detail,
                          textController: _textController,
                          onAddAttachment: _handleAddAttachment,
                          onSubmit: _confirmAndSubmit,
                        ),
                      ],
                      if (detail.submissionHistory.length > 1) ...[
                        const SizedBox(height: SirkuitSpacing.s12),
                        _HistoryCard(history: detail.submissionHistory),
                      ],
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildInitialState(AssignmentController ctrl) {
    if (ctrl.busy) {
      return const Center(child: CircularProgressIndicator());
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              ctrl.failure?.message ?? 'Tugas belum dapat dimuat.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: ctrl.load,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba lagi'),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerBox extends StatelessWidget {
  final String message;
  final bool isError;
  final VoidCallback? onRetry;

  const _BannerBox({
    required this.message,
    required this.isError,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isError ? const Color(0xFFFEE2E2) : const Color(0xFFDCFCE7);
    final fg = isError ? const Color(0xFF991B1B) : const Color(0xFF166534);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: fg,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: fg, fontWeight: FontWeight.w500),
            ),
          ),
          if (onRetry != null)
            TextButton(
              onPressed: onRetry,
              child: const Text('Coba lagi'),
            ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final AssignmentDetailData detail;
  const _HeaderCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    final stateLabel = switch (detail.studentState) {
      'graded' => 'Sudah dinilai',
      'returned' => 'Dikembalikan untuk revisi',
      'submitted' => 'Terkirim · Menunggu review',
      'draft' => 'Draft tersimpan',
      _ => 'Belum dikerjakan',
    };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(label: Text(stateLabel)),
                Chip(
                  label: Text(
                    detail.isRequired ? 'Tugas Wajib' : 'Tugas Opsional',
                  ),
                ),
                Chip(
                  label: Text(
                    'Maks. ${detail.maxScore.toStringAsFixed(0)} poin (Lulus ${detail.passingScore.toStringAsFixed(0)}%)',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              detail.title,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text('Kode: ${detail.code} · Bobot: ${detail.weight}'),
            if (detail.dueAtWib != null) ...[
              const SizedBox(height: 6),
              Text(
                'Tenggat: ${detail.dueAtWib!}${detail.lateSubmissionAllowed ? ' (Toleransi terlambat aktif)' : ' (Tenggat ketat)'}',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InstructionsCard extends StatelessWidget {
  final AssignmentDetailData detail;
  const _InstructionsCard({required this.detail});

  @override
  Widget build(BuildContext context) {
    final maxMb = (detail.maxFileBytes / (1024 * 1024)).toStringAsFixed(0);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Instruksi Pengerjaan',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text(detail.instructions),
            const Divider(height: 24),
            Text(
              'Ketentuan Pengumpulan: '
              '${detail.requiresText ? 'Wajib teks · ' : ''}'
              '${detail.requiresAttachment ? 'Wajib lampiran · ' : ''}'
              'Maks. ${detail.maxFiles} berkas (PDF/JPG/PNG, maks. $maxMb MB/berkas).',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmissionReceiptCard extends StatelessWidget {
  final AssignmentDetailData detail;
  final AssignmentSubmissionData submission;

  const _SubmissionReceiptCard({
    required this.detail,
    required this.submission,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bukti Pengiriman (Versi ${submission.version})',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Text('Kode Bukti: ${submission.receiptCode}'),
            if (submission.submittedAtWib != null)
              Text('Waktu Kirim: ${submission.submittedAtWib!}'),
            if (submission.isLate)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Status Waktu: Dikumpulkan terlambat',
                  style: TextStyle(
                    color: Color(0xFFB45309),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const Divider(height: 24),
            if (submission.gradeStatus == 'published' &&
                submission.score != null) ...[
              Text(
                'Nilai Terpublikasi: ${submission.score!.toStringAsFixed(1)} / ${detail.maxScore.toStringAsFixed(0)} (${submission.scorePercent?.toStringAsFixed(1) ?? '-'}%)',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                submission.isPassed
                    ? 'Status Kelulusan: LULUS'
                    : 'Status Kelulusan: BELUM LULUS',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: submission.isPassed
                      ? const Color(0xFF166534)
                      : const Color(0xFF991B1B),
                ),
              ),
              if (submission.feedback != null &&
                  submission.feedback!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Catatan Instruktur:\n${submission.feedback!}'),
              ],
            ] else if (submission.status == 'returned') ...[
              const Text(
                'Tugas dikembalikan oleh instruktur untuk diperbaiki dan dikirim ulang.',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFFB45309),
                ),
              ),
              if (submission.feedback != null &&
                  submission.feedback!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Catatan Revisi Instruktur:\n${submission.feedback!}'),
              ],
            ] else ...[
              const Text(
                'Menunggu penilaian instruktur. Nilai baru akan ditampilkan setelah instruktur mempublikasikan hasil review.',
              ),
            ],
            if (submission.textBody != null &&
                submission.textBody!.isNotEmpty) ...[
              const Divider(height: 24),
              const Text(
                'Jawaban Teks Terkirim:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(submission.textBody!),
            ],
            if (submission.files.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Lampiran Terkirim (${submission.files.length}):',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              for (final file in submission.files)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Text(
                    '• ${file.originalName} (${(file.sizeBytes / 1024).toStringAsFixed(1)} KB)',
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ComposerCard extends StatelessWidget {
  final AssignmentController controller;
  final AssignmentDetailData detail;
  final TextEditingController textController;
  final VoidCallback onAddAttachment;
  final VoidCallback onSubmit;

  const _ComposerCard({
    required this.controller,
    required this.detail,
    required this.textController,
    required this.onAddAttachment,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final isResubmit = detail.studentState == 'returned';
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isResubmit
                  ? 'Kirim Ulang Revisi Tugas (Versi ${(detail.latestSubmission?.version ?? 1) + 1})'
                  : 'Lembar Kerja Tugas',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('assignment-text-input'),
              controller: textController,
              enabled: controller.canEdit,
              maxLines: 6,
              decoration: const InputDecoration(
                labelText: 'Jawaban Teks',
                hintText: 'Tuliskan analisis, langkah pengukuran, atau kesimpulan Anda...',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Lampiran Berkas (${controller.attachments.length}/${detail.maxFiles})',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                OutlinedButton.icon(
                  key: const Key('assignment-add-attachment'),
                  onPressed: controller.canEdit &&
                          controller.attachments.length < detail.maxFiles
                      ? onAddAttachment
                      : null,
                  icon: const Icon(Icons.attach_file),
                  label: const Text('Tambah lampiran'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (controller.attachments.isEmpty)
              const Text('Belum ada berkas lampiran pada draft ini.')
            else
              for (final item in controller.attachments)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    item.isReady
                        ? Icons.check_circle_outline
                        : item.isRejected
                        ? Icons.error_outline
                        : Icons.hourglass_top,
                  ),
                  title: Text(item.originalName),
                  subtitle: Text(
                    '${item.mimeType} · ${(item.sizeBytes / 1024).toStringAsFixed(1)} KB · Status: ${item.status}${item.reason != null ? ' (${item.reason})' : ''}',
                  ),
                  trailing: Wrap(
                    spacing: 4,
                    children: [
                      if (item.isPendingScan)
                        IconButton(
                          tooltip: 'Periksa status pindai',
                          onPressed: controller.busy || controller.uploading
                              ? null
                              : () => controller.refreshAttachmentStatus(
                                    item.id,
                                  ),
                          icon: const Icon(Icons.sync),
                        ),
                      IconButton(
                        tooltip: 'Hapus lampiran',
                        onPressed: controller.canEdit
                            ? () => controller.removeAttachment(item.id)
                            : null,
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  key: const Key('assignment-save-draft'),
                  onPressed: controller.canEdit ? controller.saveDraft : null,
                  icon: const Icon(Icons.save_outlined),
                  label: Text('Simpan draft (v${detail.draft.version})'),
                ),
                FilledButton.icon(
                  key: const Key('assignment-submit-button'),
                  onPressed: controller.canEdit &&
                          !controller.hasUnreadyAttachments
                      ? onSubmit
                      : null,
                  icon: const Icon(Icons.send_outlined),
                  label: Text(
                    isResubmit ? 'Kirim revisi tugas' : 'Kirim tugas',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final List<AssignmentSubmissionData> history;
  const _HistoryCard({required this.history});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat Pengiriman (${history.length} versi)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            for (final item in history)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'Versi ${item.version} · ${item.receiptCode} · ${item.status} (${item.gradeStatus})',
                ),
              ),
          ],
        ),
      ),
    );
  }
}

