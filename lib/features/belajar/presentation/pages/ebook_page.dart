import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/utils/offline_media_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../../../core/widgets/sirkuit_state_view.dart';
import '../../data/repositories/reading_repository.dart';
import '../bloc/reading_controller.dart';
import 'course_completed_page.dart' show formatIssuedDate;

/// The server ends a license with the class access, so it can be shorter than 7 days.
String savedOfflineMessage(DateTime expiresAt) =>
    'Tersimpan offline sampai ${formatIssuedDate(expiresAt)} WIB. Buka dari menu Unduhan.';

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

class _EbookPageState extends State<EbookPage>
    with WidgetsBindingObserver, SecureScreenMixin {
  @override
  bool get secureScreen => !widget.isFreeClass;

  ReadingController? _reader;
  Timer? _timer;
  int _initialPage = 1;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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

  bool _saving = false;

  /// Stores an encrypted copy that opens from Unduhan without a connection.
  Future<void> _saveOffline() async {
    setState(() => _saving = true);
    String message;
    try {
      final license = await OfflineMediaManager.downloadLicensedPdf(
        materialId: widget.materialId!,
        title: widget.title ?? 'Bacaan PDF',
      );
      message = savedOfflineMessage(license.expiresAt);
    } on OfflinePolicyException catch (e) {
      message = e.message;
    }
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final reader = _reader;

    if (reader == null) {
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
              onPressed: () => Navigator.of(context).maybePop(),
            ),
            title: Text(
              'Bacaan',
              style: SirkuitTypography.titleSm(tokens.textPrimary),
            ),
            bottom: isDark
                ? PreferredSize(
                    preferredSize: const Size.fromHeight(1),
                    child: Container(height: 1, color: tokens.borderDefault),
                  )
                : null,
          ),
          body: SafeArea(
            child: const SirkuitStateView(
              icon: SirkuitIconName.ebook,
              hue: SirkuitIconHue.blue,
              title: 'Belum ada bacaan dibuka',
              description:
                  'Buka materi bacaan atau e-book langsung dari silabus kelas di tab Belajar.',
            ),
          ),
        ),
      );
    }

    return AnimatedBuilder(
      animation: reader,
      builder: (context, _) {
        final doc = reader.snapshot;
        final error = reader.failure;
        return ScreenRecordingGuard(
          enabled: !widget.isFreeClass,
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
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 56,
              titleSpacing: 4,
              leading: IconButton(
                icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
              title: Text(
                widget.title ?? 'Bacaan PDF',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Center(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: _saving ? null : _saveOffline,
                        borderRadius: BorderRadius.circular(14),
                        child: const Tooltip(
                          message: 'Simpan offline',
                          child: SirkuitIconTile(
                            icon: SirkuitIconName.download,
                            hue: SirkuitIconHue.blue,
                            size: SirkuitIconTileSize.s48,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              bottom: isDark
                  ? PreferredSize(
                      preferredSize: const Size.fromHeight(1),
                      child: Container(height: 1, color: tokens.borderDefault),
                    )
                  : null,
            ),
            body: Column(
              children: [
                if (reader.busy)
                  LinearProgressIndicator(
                    semanticsLabel: 'Menyinkronkan bacaan',
                    color: tokens.progressFill,
                    backgroundColor: tokens.progressTrack,
                  ),
                if (error != null)
                  Expanded(
                    child: SirkuitAdaptiveBody(
                      maxWidth: 820,
                      padding: EdgeInsets.zero,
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
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                error.message,
                                style: SirkuitTypography.bodyMd(
                                  tokens.textPrimary,
                                ),
                              ),
                              const SizedBox(height: SirkuitSpacing.s12),
                              SirkuitButton(
                                label: !reader.current
                                    ? 'Kembali'
                                    : error.retryable
                                    ? 'Coba sinkronkan lagi'
                                    : 'Buka ulang bacaan',
                                leading: const Icon(Icons.refresh, size: 18),
                                onPressed: reader.busy
                                    ? null
                                    : error.retryable
                                    ? reader.retry
                                    : reader.current
                                    ? _open
                                    : () => Navigator.of(context).maybePop(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else if (reader.bytes == null || doc == null)
                  Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: tokens.actionPrimary,
                      ),
                    ),
                  )
                else ...[
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      color: tokens.bgMuted,
                      child: SirkuitAdaptiveBody(
                        maxWidth: 820,
                        padding: const EdgeInsets.all(SirkuitSpacing.s16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Container(
                                decoration: BoxDecoration(
                                  color: tokens.bgSurface,
                                  boxShadow: SirkuitShadows.card(isDark),
                                  border: isDark
                                      ? Border.all(color: tokens.borderDefault)
                                      : null,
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
                                      sourceName:
                                          'lms-${doc.id}-${doc.sourceHash}',
                                      initialPageNumber: _initialPage,
                                      params: PdfViewerParams(
                                        onPageChanged: (p) {
                                          if (p != null) reader.reportPage(p);
                                        },
                                        onViewerReady: (document, controller) =>
                                            reader.ready(document.pages.length),
                                        onDocumentLoadFinished:
                                            (ref, succeeded) {
                                              if (!succeeded) {
                                                reader.renderFailed();
                                              }
                                            },
                                        linkHandlerParams: PdfLinkHandlerParams(
                                          onLinkTap: (_) {},
                                        ),
                                      ),
                                    ),
                              ),
                            ),
                            const SizedBox(height: SirkuitSpacing.s12),
                            Wrap(
                              alignment: WrapAlignment.spaceBetween,
                              spacing: SirkuitSpacing.s8,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Halaman ${reader.page} / ${doc.pageCount}',
                                  style: SirkuitTypography.labelMd(
                                    tokens.textSecondary,
                                  ),
                                ),
                                Text(
                                  reader.pending
                                      ? 'Menyinkronkan posisi halaman…'
                                      : 'Hanya baca · tidak bisa diunduh bebas',
                                  style: SirkuitTypography.bodySm(
                                    tokens.textTertiary,
                                  ),
                                ),
                              ],
                            ),
                          ],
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
                      child: SafeArea(
                        top: false,
                        minimum: const EdgeInsets.all(SirkuitSpacing.s16),
                        child: SirkuitAdaptiveBody(
                          maxWidth: 820,
                          padding: EdgeInsets.zero,
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (doc.completed)
                                  Text(
                                    'Bacaan selesai · dikonfirmasi server',
                                    style: SirkuitTypography.bodySm(
                                      tokens.textSuccess,
                                    ),
                                  )
                                else
                                  Text(
                                    reader.canConfirm
                                        ? 'Halaman terakhir dibuka · siap konfirmasi selesai'
                                        : 'Aktif setelah sampai halaman terakhir',
                                    style: SirkuitTypography.bodySm(
                                      tokens.textSecondary,
                                    ),
                                  ),
                                const SizedBox(height: SirkuitSpacing.s8),
                                if (!doc.completed)
                                  SirkuitButton(
                                    label: 'Saya sudah selesai membaca',
                                    onPressed: reader.canConfirm
                                        ? reader.confirm
                                        : null,
                                  )
                                else
                                  SirkuitButton(
                                    label: 'Kembali ke silabus',
                                    variant: SirkuitButtonVariant.secondary,
                                    onPressed: () =>
                                        Navigator.of(context).maybePop(),
                                  ),
                              ],
                            ),
                          ),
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
