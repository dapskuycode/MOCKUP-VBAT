import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../data/repositories/assignment_repository.dart';
import '../bloc/assignment_controller.dart';

typedef AttachmentPickerCallback =
    Future<({String fileName, Uint8List bytes, String? mimeType})?> Function();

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

class _AssignmentPageState extends State<AssignmentPage>
    with SecureScreenMixin {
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
        const SnackBar(
          content: Text(
            'Berkas tidak dapat dipilih atau dibaca. Coba pilih berkas lain.',
          ),
        ),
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
    final isDark = ThemeManager.isDark(context);

    if (widget.assignmentId == null || widget.assignmentId! < 1) {
      return AnnotatedRegion<SystemUiOverlayStyle>(
        value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: tokens.bgCanvas,
          appBar: AppBar(
            backgroundColor: tokens.bgSurface,
            foregroundColor: tokens.textPrimary,
            surfaceTintColor: Colors.transparent,
            systemOverlayStyle:
                isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 56,
            shape: isDark
                ? Border(bottom: BorderSide(color: tokens.borderDefault))
                : null,
            titleSpacing: 4,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: Text(
              'Tugas praktik',
              style: SirkuitTypography.titleSm(tokens.textPrimary),
            ),
          ),
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(SirkuitSpacing.s24),
                child: Text(
                  'ID tugas tidak valid. Buka tugas dari Silabus Kelas.',
                  textAlign: TextAlign.center,
                  style: SirkuitTypography.bodyMd(tokens.textSecondary),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final ctrl = _controller!;
    final detail = ctrl.detail;
    final bool isResubmit = detail?.studentState == 'returned';

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          foregroundColor: tokens.textPrimary,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle:
              isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
          elevation: 0,
          scrolledUnderElevation: 0,
          toolbarHeight: 56,
          shape: isDark
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
          titleSpacing: 4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            'Tugas praktik',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            IconButton(
              tooltip: 'Muat ulang tugas',
              onPressed: ctrl.busy ? null : ctrl.load,
              icon: Icon(Icons.refresh_rounded, color: tokens.textPrimary),
            ),
          ],
        ),
        body: detail == null
            ? SafeArea(child: _buildInitialState(ctrl, tokens))
            : Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: ctrl.load,
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(
                          SirkuitSpacing.s16,
                          SirkuitSpacing.s16,
                          SirkuitSpacing.s16,
                          SirkuitSpacing.s24,
                        ),
                        children: [
                          SirkuitAdaptiveBody(
                            maxWidth: 740,
                            padding: EdgeInsets.zero,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (ctrl.failure != null)
                                  _BannerBox(
                                    tokens: tokens,
                                    isDark: isDark,
                                    message: ctrl.failure!.message,
                                    isError: true,
                                    onRetry: ctrl.failure!.retryable
                                        ? ctrl.load
                                        : null,
                                  ),
                                if (ctrl.statusMessage != null)
                                  _BannerBox(
                                    tokens: tokens,
                                    isDark: isDark,
                                    message: ctrl.statusMessage!,
                                    isError: false,
                                  ),
                                _HeaderSection(detail: detail, tokens: tokens),
                                const SizedBox(height: 14),
                                _InstructionsCard(
                                  detail: detail,
                                  tokens: tokens,
                                  isDark: isDark,
                                ),
                                if (_instructorFeedback(detail) != null) ...[
                                  const SizedBox(height: 14),
                                  Container(
                                    padding: const EdgeInsets.all(
                                      SirkuitSpacing.s12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tokens.bgBrandSubtle,
                                      borderRadius: BorderRadius.circular(
                                        SirkuitSpacing.r12,
                                      ),
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const SirkuitIcon(
                                          SirkuitIconName.chat,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            'Instruktur: ${_instructorFeedback(detail)!}',
                                            style: SirkuitTypography.bodySm(
                                              tokens.textPrimary,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                                if (detail.latestSubmission != null) ...[
                                  const SizedBox(height: 14),
                                  _SubmissionReceiptCard(
                                    detail: detail,
                                    submission: detail.latestSubmission!,
                                    tokens: tokens,
                                    isDark: isDark,
                                  ),
                                ],
                                if (detail.canSubmit) ...[
                                  const SizedBox(height: 14),
                                  _ComposerSection(
                                    controller: ctrl,
                                    detail: detail,
                                    textController: _textController,
                                    onAddAttachment: _handleAddAttachment,
                                    tokens: tokens,
                                    isDark: isDark,
                                  ),
                                ],
                                if (detail.submissionHistory.length > 1) ...[
                                  const SizedBox(height: 14),
                                  _HistoryCard(
                                    history: detail.submissionHistory,
                                    tokens: tokens,
                                    isDark: isDark,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (detail.canSubmit)
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        border: Border(
                          top: BorderSide(color: tokens.borderDefault),
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        minimum: const EdgeInsets.all(SirkuitSpacing.s16),
                        child: SirkuitAdaptiveBody(
                          maxWidth: 740,
                          padding: EdgeInsets.zero,
                          child: SirkuitButton(
                            key: const Key('assignment-submit-button'),
                            label: isResubmit
                                ? 'Kirim revisi tugas'
                                : 'Kirim tugas',
                            onPressed:
                                ctrl.canEdit && !ctrl.hasUnreadyAttachments
                                ? _confirmAndSubmit
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  String? _instructorFeedback(AssignmentDetailData detail) {
    final draftFeedback = detail.draft.lastReturnFeedback?.trim();
    if (draftFeedback != null && draftFeedback.isNotEmpty) {
      return draftFeedback;
    }
    if (detail.studentState == 'returned') {
      final latestFeedback = detail.latestSubmission?.feedback?.trim();
      if (latestFeedback != null && latestFeedback.isNotEmpty) {
        return latestFeedback;
      }
    }
    return null;
  }

  Widget _buildInitialState(AssignmentController ctrl, SirkuitColors tokens) {
    if (ctrl.busy) {
      return Center(
        child: CircularProgressIndicator(color: tokens.actionPrimary),
      );
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(SirkuitSpacing.s24),
        child: SirkuitAdaptiveBody(
          maxWidth: 480,
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                ctrl.failure?.message ?? 'Tugas belum dapat dimuat.',
                textAlign: TextAlign.center,
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              SirkuitButton(
                label: 'Coba lagi',
                leading: const Icon(Icons.refresh_rounded, size: 18),
                expand: false,
                onPressed: ctrl.load,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BannerBox extends StatelessWidget {
  final SirkuitColors tokens;
  final bool isDark;
  final String message;
  final bool isError;
  final VoidCallback? onRetry;

  const _BannerBox({
    required this.tokens,
    required this.isDark,
    required this.message,
    required this.isError,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final Color bg = isError
        ? (isDark ? const Color(0x2EF87171) : const Color(0xFFFEE2E2))
        : (isDark ? const Color(0x2910B981) : const Color(0xFFDCFCE7));
    final Color fg = isError ? tokens.textDanger : tokens.textSuccess;

    return Container(
      margin: const EdgeInsets.only(bottom: SirkuitSpacing.s12),
      padding: const EdgeInsets.all(SirkuitSpacing.s12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.check_circle_outline,
            color: fg,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: SirkuitTypography.labelMd(fg))),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Coba lagi')),
        ],
      ),
    );
  }
}

class _HeaderSection extends StatelessWidget {
  final AssignmentDetailData detail;
  final SirkuitColors tokens;

  const _HeaderSection({required this.detail, required this.tokens});

  @override
  Widget build(BuildContext context) {
    final (SirkuitStatusKind kind, String stateLabel) =
        switch (detail.studentState) {
          'graded' => (SirkuitStatusKind.success, 'Sudah dinilai'),
          'returned' => (SirkuitStatusKind.review, 'Dikembalikan untuk revisi'),
          'submitted' => (
            SirkuitStatusKind.review,
            'Terkirim · Menunggu review',
          ),
          'draft' => (SirkuitStatusKind.pending, 'Draft tersimpan'),
          _ => (SirkuitStatusKind.pending, 'Belum dikerjakan'),
        };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: SirkuitSpacing.s8,
          runSpacing: SirkuitSpacing.s8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: tokens.bgBrand,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
              ),
              child: Text(
                detail.isRequired ? 'TUGAS WAJIB' : 'TUGAS OPSIONAL',
                style: SirkuitTypography.labelSm(tokens.textOnBrand),
              ),
            ),
            SirkuitStatusPill(status: kind, customLabel: stateLabel),
          ],
        ),
        const SizedBox(height: 14),
        Text(detail.title, style: SirkuitTypography.titleLg(tokens.textPrimary)),
        const SizedBox(height: 6),
        Text(
          'Kode: ${detail.code} · Bobot: ${detail.weight} · Maks. ${detail.maxScore.toStringAsFixed(0)} poin (Lulus ${detail.passingScore.toStringAsFixed(0)}%)',
          style: SirkuitTypography.bodySm(tokens.textSecondary),
        ),
        if (detail.dueAtWib != null) ...[
          const SizedBox(height: 4),
          Text(
            'Tenggat: ${detail.dueAtWib!}${detail.lateSubmissionAllowed ? ' (Toleransi terlambat aktif)' : ' (Tenggat ketat)'}',
            style: SirkuitTypography.labelMd(tokens.textSecondary),
          ),
        ],
      ],
    );
  }
}

class _InstructionsCard extends StatelessWidget {
  final AssignmentDetailData detail;
  final SirkuitColors tokens;
  final bool isDark;

  const _InstructionsCard({
    required this.detail,
    required this.tokens,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final maxMb = (detail.maxFileBytes / (1024 * 1024)).toStringAsFixed(0);
    return Container(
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
            'Instruksi pengerjaan',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          const SizedBox(height: 10),
          Text(
            detail.instructions,
            style: SirkuitTypography.bodyMd(tokens.textSecondary),
          ),
          const SizedBox(height: 10),
          Text(
            'Ketentuan Pengumpulan: '
            '${detail.requiresText ? 'Wajib teks · ' : ''}'
            '${detail.requiresAttachment ? 'Wajib lampiran · ' : ''}'
            'Maks. ${detail.maxFiles} berkas (PDF/JPG/PNG, maks. $maxMb MB/berkas).',
            style: SirkuitTypography.bodySm(tokens.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _SubmissionReceiptCard extends StatelessWidget {
  final AssignmentDetailData detail;
  final AssignmentSubmissionData submission;
  final SirkuitColors tokens;
  final bool isDark;

  const _SubmissionReceiptCard({
    required this.detail,
    required this.submission,
    required this.tokens,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            'Bukti Pengiriman (Versi ${submission.version})',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          Text(
            'Kode Bukti: ${submission.receiptCode}',
            style: SirkuitTypography.bodyMd(tokens.textPrimary),
          ),
          if (submission.submittedAtWib != null)
            Text(
              'Waktu Kirim: ${submission.submittedAtWib!}',
              style: SirkuitTypography.bodySm(tokens.textSecondary),
            ),
          if (submission.isLate)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Status Waktu: Dikumpulkan terlambat',
                style: SirkuitTypography.labelMd(tokens.textWarning),
              ),
            ),
          Divider(height: 24, color: tokens.borderDefault),
          if (submission.gradeStatus == 'published' &&
              submission.score != null) ...[
            Text(
              'Nilai Terpublikasi: ${submission.score!.toStringAsFixed(1)} / ${detail.maxScore.toStringAsFixed(0)} (${submission.scorePercent?.toStringAsFixed(1) ?? '-'}%)',
              style: SirkuitTypography.titleSm(tokens.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              submission.isPassed
                  ? 'Status Kelulusan: LULUS'
                  : 'Status Kelulusan: BELUM LULUS',
              style: SirkuitTypography.labelLg(
                submission.isPassed ? tokens.textSuccess : tokens.textDanger,
              ),
            ),
            if (submission.feedback != null &&
                submission.feedback!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Catatan Instruktur:\n${submission.feedback!}',
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
            ],
          ] else if (submission.status == 'returned') ...[
            Text(
              'Tugas dikembalikan oleh instruktur untuk diperbaiki dan dikirim ulang.',
              style: SirkuitTypography.labelLg(tokens.textWarning),
            ),
            if (submission.feedback != null &&
                submission.feedback!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                'Catatan Revisi Instruktur:\n${submission.feedback!}',
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
            ],
          ] else ...[
            Text(
              'Menunggu penilaian instruktur. Nilai baru akan ditampilkan setelah instruktur mempublikasikan hasil review.',
              style: SirkuitTypography.bodyMd(tokens.textSecondary),
            ),
          ],
          if (submission.textBody != null &&
              submission.textBody!.isNotEmpty) ...[
            Divider(height: 24, color: tokens.borderDefault),
            Text(
              'Jawaban Teks Terkirim:',
              style: SirkuitTypography.labelMd(tokens.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              submission.textBody!,
              style: SirkuitTypography.bodyMd(tokens.textSecondary),
            ),
          ],
          if (submission.files.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              'Lampiran Terkirim (${submission.files.length}):',
              style: SirkuitTypography.labelMd(tokens.textPrimary),
            ),
            const SizedBox(height: 4),
            for (final file in submission.files)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(
                  '• ${file.originalName} (${(file.sizeBytes / 1024).toStringAsFixed(1)} KB)',
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ComposerSection extends StatelessWidget {
  final AssignmentController controller;
  final AssignmentDetailData detail;
  final TextEditingController textController;
  final VoidCallback onAddAttachment;
  final SirkuitColors tokens;
  final bool isDark;

  const _ComposerSection({
    required this.controller,
    required this.detail,
    required this.textController,
    required this.onAddAttachment,
    required this.tokens,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final draftUpdated = detail.draft.updatedAt?.toLocal();
    final draftTimeLabel = draftUpdated != null
        ? 'Draft tersimpan ${draftUpdated.hour.toString().padLeft(2, '0')}:${draftUpdated.minute.toString().padLeft(2, '0')}'
        : 'Draft versi ${detail.draft.version}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                'Jawaban teks',
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              const SizedBox(height: 10),
              TextField(
                key: const Key('assignment-text-input'),
                controller: textController,
                enabled: controller.canEdit,
                minLines: 4,
                maxLines: 6,
                style: SirkuitTypography.bodyMd(tokens.textPrimary),
                decoration: InputDecoration(
                  hintText:
                      'Tuliskan analisis, langkah pengukuran, atau kesimpulan Anda...',
                  hintStyle: SirkuitTypography.bodyMd(tokens.textTertiary),
                  filled: true,
                  fillColor: tokens.bgSurface,
                  contentPadding: const EdgeInsets.all(SirkuitSpacing.s12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    borderSide: BorderSide(color: tokens.borderInput),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    borderSide: BorderSide(color: tokens.borderDefault),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    borderSide: BorderSide(
                      color: tokens.actionPrimary,
                      width: 2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Lampiran',
                      style: SirkuitTypography.titleSm(tokens.textPrimary),
                    ),
                  ),
                  Text(
                    '${controller.attachments.length}/${detail.maxFiles}',
                    style: SirkuitTypography.labelMd(tokens.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (controller.attachments.isEmpty)
                Text(
                  'Belum ada berkas lampiran pada draft ini.',
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                )
              else
                for (final item in controller.attachments) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Icon(
                        item.mimeType.startsWith('image/')
                            ? Icons.image_rounded
                            : Icons.picture_as_pdf_rounded,
                        size: 24,
                        color: tokens.textBrand,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.originalName,
                              style: SirkuitTypography.bodyMd(
                                tokens.textPrimary,
                              ),
                            ),
                            Text(
                              '${item.mimeType} · ${(item.sizeBytes / 1024).toStringAsFixed(1)} KB · Status: ${item.status}${item.reason != null ? ' (${item.reason})' : ''}',
                              style: SirkuitTypography.bodySm(
                                tokens.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      if (item.isReady)
                        const SirkuitStatusPill(
                          status: SirkuitStatusKind.success,
                          customLabel: 'Aman',
                        )
                      else if (item.isPendingScan) ...[
                        const SirkuitStatusPill(
                          status: SirkuitStatusKind.pending,
                          customLabel: 'Dipindai',
                        ),
                        IconButton(
                          tooltip: 'Periksa status pindai',
                          onPressed: controller.busy || controller.uploading
                              ? null
                              : () =>
                                    controller.refreshAttachmentStatus(item.id),
                          icon: Icon(
                            Icons.sync_rounded,
                            size: 20,
                            color: tokens.textBrand,
                          ),
                        ),
                      ] else
                        const SirkuitStatusPill(
                          status: SirkuitStatusKind.failed,
                          customLabel: 'Ditolak',
                        ),
                      IconButton(
                        tooltip: 'Hapus lampiran',
                        onPressed: controller.canEdit
                            ? () => controller.removeAttachment(item.id)
                            : null,
                        icon: Icon(
                          Icons.close_rounded,
                          size: 20,
                          color: tokens.textTertiary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s8),
                ],
              const SizedBox(height: 6),
              SirkuitButton(
                key: const Key('assignment-add-attachment'),
                label: 'Tambah lampiran',
                variant: SirkuitButtonVariant.secondary,
                onPressed:
                    controller.canEdit &&
                        controller.attachments.length < detail.maxFiles
                    ? onAddAttachment
                    : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: SirkuitSpacing.s8,
          runSpacing: SirkuitSpacing.s8,
          children: [
            Text(
              draftTimeLabel,
              style: SirkuitTypography.bodySm(tokens.textTertiary),
            ),
            OutlinedButton.icon(
              key: const Key('assignment-save-draft'),
              onPressed: controller.canEdit ? controller.saveDraft : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.textBrand,
                side: BorderSide(color: tokens.borderDefault),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                ),
              ),
              icon: const Icon(Icons.save_outlined, size: 18),
              label: Text('Simpan draft (v${detail.draft.version})'),
            ),
          ],
        ),
      ],
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final List<AssignmentSubmissionData> history;
  final SirkuitColors tokens;
  final bool isDark;

  const _HistoryCard({
    required this.history,
    required this.tokens,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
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
            'Riwayat Pengiriman (${history.length} versi)',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          const SizedBox(height: SirkuitSpacing.s8),
          for (final item in history)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(
                'Versi ${item.version} · ${item.receiptCode} · ${item.status} (${item.gradeStatus})',
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
