import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/utils/session_manager.dart';
import '../../data/repositories/assignment_repository.dart';
import '../../data/repositories/playback_repository.dart'
    show playbackRequestId;

class AssignmentController extends ChangeNotifier {
  final AssignmentRepository repository;
  final int assignmentId;
  final int _accountVersion = SessionManager.sessionVersion;

  AssignmentDetailData? detail;
  String draftText = '';
  List<AssignmentFileItem> attachments = [];
  AssignmentFailure? failure;
  String? statusMessage;
  bool busy = false;
  bool uploading = false;
  bool _closed = false;

  String? _pendingDraftRequestId;
  String? _pendingSubmitRequestId;

  bool get current =>
      !_closed && _accountVersion == SessionManager.sessionVersion;

  bool get canEdit =>
      current &&
      detail?.canSubmit == true &&
      !busy &&
      !uploading;

  bool get hasUnreadyAttachments =>
      attachments.any((f) => !f.isReady);

  bool get dirty {
    if (detail == null) return false;
    final savedIds = detail!.draft.uploadIds;
    final currentIds = attachments
        .where((f) => f.isReady)
        .map((f) => f.id)
        .toList();
    return draftText != detail!.draft.textBody ||
        !listEquals(currentIds, savedIds);
  }

  AssignmentController(this.repository, this.assignmentId) {
    SessionManager.isLoggedIn.addListener(_accountChanged);
  }

  void _accountChanged() {
    if (!current || !SessionManager.isLoggedIn.value) {
      busy = false;
      uploading = false;
      detail = null;
      draftText = '';
      attachments = [];
      _pendingDraftRequestId = null;
      _pendingSubmitRequestId = null;
      statusMessage = null;
      failure = const AssignmentFailure(
        'Sesi akun berubah. Silakan masuk kembali.',
      );
      notifyListeners();
    }
  }

  Future<void> load() async {
    if (!current || busy) return;
    busy = true;
    failure = null;
    statusMessage = null;
    notifyListeners();
    try {
      final loaded = await repository.detail(assignmentId);
      if (!current) return;
      _adopt(loaded);
    } on AssignmentFailure catch (e) {
      if (!current) return;
      failure = e;
    } finally {
      if (current) {
        busy = false;
        notifyListeners();
      }
    }
  }

  void updateText(String value) {
    if (!canEdit) return;
    draftText = value;
    _pendingDraftRequestId = null;
    _pendingSubmitRequestId = null;
    statusMessage = null;
    failure = null;
    notifyListeners();
  }

  Future<void> addAttachment({
    required String fileName,
    required Uint8List bytes,
    String? mimeType,
  }) async {
    if (!canEdit || detail == null) return;
    if (attachments.length >= detail!.maxFiles) {
      failure = AssignmentFailure(
        'Maksimal ${detail!.maxFiles} berkas lampiran untuk tugas ini.',
      );
      notifyListeners();
      return;
    }
    if (bytes.lengthInBytes > detail!.maxFileBytes) {
      final maxMb = (detail!.maxFileBytes / (1024 * 1024)).toStringAsFixed(0);
      failure = AssignmentFailure(
        'Ukuran berkas melebihi batas maksimal $maxMb MB.',
      );
      notifyListeners();
      return;
    }

    uploading = true;
    failure = null;
    statusMessage = null;
    notifyListeners();
    try {
      final uploaded = await repository.uploadAttachment(
        fileName: fileName,
        bytes: bytes,
        mimeType: mimeType,
      );
      if (!current) return;
      attachments = [...attachments, uploaded];
      _pendingDraftRequestId = null;
      _pendingSubmitRequestId = null;
      statusMessage = uploaded.isReady
          ? 'Lampiran "${uploaded.originalName}" siap dikirim.'
          : 'Lampiran "${uploaded.originalName}" sedang diperiksa keamanan.';
    } on AssignmentFailure catch (e) {
      if (!current) return;
      failure = e;
    } finally {
      if (current) {
        uploading = false;
        notifyListeners();
      }
    }
  }

  Future<void> refreshAttachmentStatus(String uploadId) async {
    if (!current || busy || uploading) return;
    uploading = true;
    failure = null;
    notifyListeners();
    try {
      final updated = await repository.checkUploadStatus(uploadId);
      if (!current) return;
      attachments = attachments
          .map((item) => item.id == uploadId ? updated : item)
          .toList(growable: false);
      if (updated.isRejected) {
        failure = AssignmentFailure(
          'Lampiran "${updated.originalName}" ditolak (${updated.reason ?? 'tidak valid'}). Hapus lampiran tersebut.',
        );
      } else if (updated.isReady) {
        statusMessage = 'Lampiran "${updated.originalName}" lolos pemeriksaan.';
      }
    } on AssignmentFailure catch (e) {
      if (!current) return;
      failure = e;
    } finally {
      if (current) {
        uploading = false;
        notifyListeners();
      }
    }
  }

  void removeAttachment(String uploadId) {
    if (!canEdit) return;
    attachments = attachments
        .where((item) => item.id != uploadId)
        .toList(growable: false);
    _pendingDraftRequestId = null;
    _pendingSubmitRequestId = null;
    failure = null;
    statusMessage = 'Lampiran dihapus dari draft.';
    notifyListeners();
  }

  Future<bool> saveDraft() async {
    if (!canEdit || detail == null) return false;
    if (hasUnreadyAttachments) {
      failure = const AssignmentFailure(
        'Tunggu semua lampiran berstatus siap (ready) atau hapus berkas yang belum siap sebelum menyimpan draft.',
      );
      notifyListeners();
      return false;
    }
    busy = true;
    failure = null;
    statusMessage = null;
    final reqId = _pendingDraftRequestId ??= playbackRequestId();
    notifyListeners();
    try {
      final readyIds = attachments.map((f) => f.id).toList(growable: false);
      final updated = await repository.saveDraft(
        assignmentId,
        requestId: reqId,
        expectedVersion: detail!.studentState == 'not_started' &&
                detail!.draft.updatedAt == null
            ? null
            : detail!.draft.version,
        textBody: draftText,
        uploadIds: readyIds,
      );
      if (!current) return false;
      _pendingDraftRequestId = null;
      _adopt(updated);
      statusMessage = 'Draft tugas berhasil disimpan.';
      return true;
    } on AssignmentFailure catch (e) {
      if (!current) return false;
      if (!e.retryable) _pendingDraftRequestId = null;
      failure = e;
      return false;
    } finally {
      if (current) {
        busy = false;
        notifyListeners();
      }
    }
  }

  Future<bool> submit() async {
    if (!canEdit || detail == null) return false;
    if (hasUnreadyAttachments) {
      failure = const AssignmentFailure(
        'Semua lampiran harus berstatus siap (ready) sebelum tugas dikirim.',
      );
      notifyListeners();
      return false;
    }
    final trimmed = draftText.trim();
    final readyIds = attachments.map((f) => f.id).toList(growable: false);
    if (detail!.requiresText && trimmed.isEmpty) {
      failure = const AssignmentFailure(
        'Jawaban teks wajib diisi untuk tugas ini.',
      );
      notifyListeners();
      return false;
    }
    if (detail!.requiresAttachment && readyIds.isEmpty) {
      failure = const AssignmentFailure(
        'Lampiran berkas wajib diunggah untuk tugas ini.',
      );
      notifyListeners();
      return false;
    }
    if (trimmed.isEmpty && readyIds.isEmpty) {
      failure = const AssignmentFailure(
        'Isi jawaban teks atau unggah lampiran sebelum mengirim tugas.',
      );
      notifyListeners();
      return false;
    }

    busy = true;
    failure = null;
    statusMessage = null;
    final reqId = _pendingSubmitRequestId ??= playbackRequestId();
    notifyListeners();
    try {
      final submitted = await repository.submit(
        assignmentId,
        requestId: reqId,
        textBody: draftText,
        uploadIds: readyIds,
      );
      if (!current) return false;
      _pendingSubmitRequestId = null;
      _pendingDraftRequestId = null;
      _adopt(submitted);
      statusMessage =
          'Tugas berhasil dikirim. Bukti pengiriman: ${submitted.latestSubmission?.receiptCode ?? '-'}';
      return true;
    } on AssignmentFailure catch (e) {
      if (!current) return false;
      if (!e.retryable) _pendingSubmitRequestId = null;
      failure = e;
      return false;
    } finally {
      if (current) {
        busy = false;
        notifyListeners();
      }
    }
  }

  void _adopt(AssignmentDetailData data) {
    detail = data;
    draftText = data.draft.textBody;
    attachments = List<AssignmentFileItem>.from(data.draft.files);
  }

  @override
  void dispose() {
    _closed = true;
    SessionManager.isLoggedIn.removeListener(_accountChanged);
    super.dispose();
  }
}

