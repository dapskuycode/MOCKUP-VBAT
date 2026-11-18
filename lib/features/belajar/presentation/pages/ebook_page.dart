import '../../../../core/utils/offline_media_manager.dart';
import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../data/repositories/reading_repository.dart';
import '../bloc/reading_controller.dart';

typedef ReadingViewerBuilder =
    Widget Function(
      BuildContext,
      Uint8List,
      int,
      ValueChanged<int>,
      ValueChanged<int>,
    );

class EbookPage extends StatefulWidget {
  final int? materialId;
  final String? title;
  final bool isFreeClass;
  final ReadingRepository? repository;
  final ReadingViewerBuilder? viewerBuilder;
  const EbookPage({
    super.key,
    this.materialId,
    this.title,
    this.isFreeClass = false,
    this.repository,
    this.viewerBuilder,
  });
  @override
  State<EbookPage> createState() => _EbookPageState();
}

class _EbookPageState extends State<EbookPage> with WidgetsBindingObserver {
  ReadingController? _reader;
  Timer? _timer;
  int _initialPage = 1;
  bool _downloading = false;
  Future<void> _download() async {
    setState(() => _downloading = true);
    String message;
    try {
      await OfflineMediaManager.downloadLicensedPdf(
        materialId: widget.materialId!,
        title: widget.title ?? 'Bacaan PDF',
      );
      message = 'PDF tersimpan. Buka melalui Bacaan offline.';
    } catch (_) {
      message = 'Unduhan belum berhasil. Periksa akses, koneksi dan lisensi.';
    }
    if (mounted) {
      setState(() => _downloading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!widget.isFreeClass) NativeSecurityService.enableSecureMode();
    _open();
  }

  Future<void> _open() async {
    _reader?.dispose();
    if (widget.materialId == null || widget.materialId! < 1) return;
    final reader = ReadingController(
      widget.repository ?? ReadingRepository(ApiClient(dio: Dio())),
      widget.materialId!,
    );
    _reader = reader;
    if (mounted) setState(() {});
    await reader.load();
    if (!mounted || _reader != reader) return;
    _initialPage = reader.snapshot?.resumePage ?? 1;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 60), (_) {
      if (_reader == reader) reader.reportPage(reader.page);
    });
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _open();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _timer?.cancel();
      _reader?.dispose();
      _reader = null;
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _reader?.dispose();
    NativeSecurityService.disableSecureMode();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reader = _reader;
    if (reader == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Bacaan')),
        body: const Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Pilih bacaan dengan ID valid dari silabus. Reader dijeda saat aplikasi di latar belakang.',
          ),
        ),
      );
    }
    return AnimatedBuilder(
      animation: reader,
      builder: (context, _) {
        final doc = reader.snapshot;
        final error = reader.failure;
        return Scaffold(
          appBar: AppBar(
            title: Text(widget.title ?? 'Bacaan PDF'),
            actions: [
              IconButton(
                tooltip: 'Simpan offline',
                onPressed: reader.snapshot == null || _downloading
                    ? null
                    : _download,
                icon: const Icon(Icons.download_outlined),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                if (_downloading)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Mengunduh PDF',
                  ),
                if (reader.busy)
                  const LinearProgressIndicator(
                    semanticsLabel: 'Menyinkronkan bacaan',
                  ),
                if (error != null)
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        children: [
                          Text(error.message),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: reader.busy
                                ? null
                                : error.retryable
                                ? reader.retry
                                : reader.current
                                ? _open
                                : () => Navigator.of(context).maybePop(),
                            icon: const Icon(Icons.refresh),
                            label: Text(
                              !reader.current
                                  ? 'Kembali'
                                  : error.retryable
                                  ? 'Coba sinkronkan lagi'
                                  : 'Buka ulang bacaan',
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (reader.bytes == null || doc == null)
                  const Expanded(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else ...[
                  Expanded(
                    child:
                        widget.viewerBuilder?.call(
                          context,
                          reader.bytes!,
                          _initialPage,
                          reader.reportPage,
                          reader.ready,
                        ) ??
                        PdfViewer.data(
                          reader.bytes!,
                          sourceName: 'lms-${doc.id}-${doc.sourceHash}',
                          initialPageNumber: _initialPage,
                          params: PdfViewerParams(
                            onPageChanged: (p) {
                              if (p != null) reader.reportPage(p);
                            },
                            onViewerReady: (document, controller) =>
                                reader.ready(document.pages.length),
                            onDocumentLoadFinished: (ref, succeeded) {
                              if (!succeeded) reader.renderFailed();
                            },
                            linkHandlerParams: PdfLinkHandlerParams(
                              onLinkTap: (_) {},
                            ),
                          ),
                        ),
                  ),
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(context).height * .4,
                    ),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Halaman ${reader.page} dari ${doc.pageCount} · ${reader.pending ? 'belum tersimpan' : 'posisi tersimpan di server'}',
                          ),
                          const SizedBox(height: 8),
                          if (doc.completed)
                            const Text('Bacaan selesai · dikonfirmasi server')
                          else
                            const Text(
                              'Buka halaman terakhir, lalu konfirmasi setelah selesai membaca. Posisi halaman bukan bukti pemahaman.',
                            ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              if (!doc.completed)
                                FilledButton.icon(
                                  onPressed: reader.canConfirm
                                      ? reader.confirm
                                      : null,
                                  icon: const Icon(Icons.check),
                                  label: const Text(
                                    'Saya sudah selesai membaca',
                                  ),
                                ),
                              if (doc.completed)
                                OutlinedButton(
                                  onPressed: () =>
                                      Navigator.of(context).maybePop(),
                                  child: const Text('Kembali ke silabus'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
