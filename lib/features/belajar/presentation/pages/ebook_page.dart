import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/widgets/sirkuit_components.dart';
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
    final tokens = ThemeManager.tokens(context);
    final reader = _reader;

    if (reader == null) {
      return Scaffold(
        backgroundColor: tokens.bgCanvas,
        appBar: AppBar(
          backgroundColor: tokens.bgSurface,
          elevation: 0,
          title: Text(
            'Bacaan',
            style: SirkuitTypography.titleMd(tokens.textPrimary),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(SirkuitSpacing.s24),
          child: Text(
            'Pilih bacaan dengan ID valid dari silabus. Reader dijeda saat aplikasi di latar belakang.',
            style: SirkuitTypography.bodyMd(tokens.textSecondary),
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
          backgroundColor: tokens.bgCanvas,
          appBar: AppBar(
            backgroundColor: tokens.bgSurface,
            elevation: 0,
            title: Text(
              widget.title ?? 'Bacaan PDF',
              style: SirkuitTypography.titleMd(tokens.textPrimary),
            ),
          ),
          body: SafeArea(
            child: SirkuitAdaptiveBody(
              maxWidth: 820,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  if (reader.busy)
                    const LinearProgressIndicator(
                      semanticsLabel: 'Menyinkronkan bacaan',
                    ),
                  if (error != null)
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(SirkuitSpacing.s24),
                        child: Container(
                          padding: const EdgeInsets.all(SirkuitSpacing.s16),
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                            border: Border.all(color: tokens.borderDefault),
                          ),
                          child: Column(
                            children: [
                              Text(
                                error.message,
                                style: SirkuitTypography.bodyMd(
                                  tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: SirkuitSpacing.s12),
                              FilledButton.icon(
                                onPressed: reader.busy
                                    ? null
                                    : error.retryable
                                    ? reader.retry
                                    : reader.current
                                    ? _open
                                    : () => Navigator.of(context).maybePop(),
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
                      ),
                    )
                  else if (reader.bytes == null || doc == null)
                    const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else ...[
                    Expanded(
                      child: Container(
                        margin: const EdgeInsets.all(SirkuitSpacing.s12),
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r16,
                          ),
                          border: Border.all(color: tokens.borderDefault),
                        ),
                        clipBehavior: Clip.antiAlias,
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
                    ),
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.sizeOf(context).height * .4,
                      ),
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          border: Border(
                            top: BorderSide(color: tokens.borderDefault),
                          ),
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(SirkuitSpacing.s16),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Halaman ${reader.page} dari ${doc.pageCount} · ${reader.pending ? 'belum tersimpan' : 'posisi tersimpan di server'}',
                                style: SirkuitTypography.labelMd(
                                  tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: SirkuitSpacing.s4),
                              if (doc.completed)
                                Text(
                                  'Bacaan selesai · dikonfirmasi server',
                                  style: SirkuitTypography.bodySm(
                                    tokens.textSuccess,
                                  ),
                                )
                              else
                                Text(
                                  'Buka halaman terakhir, lalu konfirmasi setelah selesai membaca. Posisi halaman bukan bukti pemahaman.',
                                  style: SirkuitTypography.bodySm(
                                    tokens.textSecondary,
                                  ),
                                ),
                              const SizedBox(height: SirkuitSpacing.s12),
                              Wrap(
                                spacing: 12,
                                runSpacing: 8,
                                children: [
                                  if (!doc.completed)
                                    FilledButton.icon(
                                      onPressed: reader.canConfirm
                                          ? reader.confirm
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
                                      icon: const Icon(Icons.check),
                                      label: const Text(
                                        'Saya sudah selesai membaca',
                                      ),
                                    ),
                                  if (doc.completed)
                                    OutlinedButton(
                                      onPressed: () =>
                                          Navigator.of(context).maybePop(),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: tokens.textBrand,
                                        side: BorderSide(
                                          color: tokens.actionPrimary,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            SirkuitSpacing.r12,
                                          ),
                                        ),
                                      ),
                                      child: const Text('Kembali ke silabus'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
