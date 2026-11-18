import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../../../core/utils/offline_media_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/utils/session_manager.dart';

class OfflineLibraryPage extends StatefulWidget {
  const OfflineLibraryPage({super.key});
  @override
  State<OfflineLibraryPage> createState() => _OfflineLibraryPageState();
}

class _OfflineLibraryPageState extends State<OfflineLibraryPage> {
  bool busy = true;
  String? error;
  @override
  void initState() {
    super.initState();
    SessionManager.isLoggedIn.addListener(_changed);
    OfflineMediaManager.changes.addListener(_changed);
    _load();
  }

  void _changed() {
    if (mounted) {
      setState(() {
        busy = false;
        error = 'Sesi berubah. Muat ulang daftar bila sudah masuk kembali.';
      });
    }
  }

  Future<void> _load() async {
    await OfflineMediaManager.init();
    if (mounted) setState(() => busy = false);
  }

  Future<void> _action(Future<void> Function() action) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await action();
      error = null;
    } catch (_) {
      error =
          'Belum berhasil. Periksa sesi, koneksi, atau masa berlaku lisensi lalu coba lagi.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  void dispose() {
    SessionManager.isLoggedIn.removeListener(_changed);
    OfflineMediaManager.changes.removeListener(_changed);
    super.dispose();
  }

  String _wib(DateTime value) {
    final t = value.toUtc().add(const Duration(hours: 7));
    String p(int n) => n.toString().padLeft(2, '0');
    return '${p(t.day)}/${p(t.month)}/${t.year} ${p(t.hour)}.${p(t.minute)} WIB';
  }

  @override
  Widget build(BuildContext context) {
    final docs = OfflineMediaManager.activeLicensesForCurrentUser;
    final pending = OfflineMediaManager.pendingEventsForCurrentUser;
    final rejected = OfflineMediaManager.rejectedEventsForCurrentUser;
    return Scaffold(
      appBar: AppBar(title: const Text('Bacaan offline')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Text(
              'Hanya PDF yang sudah diunduh dan berlisensi di perangkat ini. Kuis dan tugas tetap online.',
            ),
            const SizedBox(height: 12),
            if (busy)
              const LinearProgressIndicator(
                semanticsLabel: 'Memproses bacaan offline',
              ),
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            Text('${pending.length} progres menunggu sinkronisasi'),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  onPressed: busy || !SessionManager.isLoggedIn.value
                      ? null
                      : () => _action(() async {
                          await OfflineMediaManager.syncPendingEvents();
                        }),
                  icon: const Icon(Icons.sync),
                  label: const Text('Sinkronkan progres'),
                ),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => _action(() async {
                          await SessionManager.initSession();
                          await OfflineMediaManager.auditOfflineEntitlements();
                        }),
                  child: const Text('Periksa sesi online'),
                ),
              ],
            ),
            if (!SessionManager.isLoggedIn.value)
              const Text(
                'Sesi online belum terverifikasi. Bacaan tersimpan tetap mengikuti lisensi offline; masuk/verifikasi online untuk menyinkronkan.',
              ),
            for (final event in rejected)
              Text(
                'Progres ditolak: ${event.reasonCode ?? 'tidak valid'}. ${event.message ?? 'Periksa akses dan buka bacaan online.'}',
              ),
            if (!busy && docs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Belum ada PDF tersimpan. Buka bacaan dari silabus saat online, lalu pilih Simpan offline.',
                ),
              ),
            for (final doc in docs)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.title,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text('Lisensi sampai ${_wib(doc.expiresAt)}'),
                      Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: [
                          FilledButton(
                            onPressed: busy
                                ? null
                                : () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => OfflinePdfPage(
                                        materialId: doc.materialId,
                                      ),
                                    ),
                                  ),
                            child: const Text('Buka PDF'),
                          ),
                          OutlinedButton(
                            onPressed: busy || !SessionManager.isLoggedIn.value
                                ? null
                                : () => _action(() async {
                                    await OfflineMediaManager.renewPdfLicense(
                                      doc.materialId,
                                    );
                                  }),
                            child: const Text('Perbarui lisensi'),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => _action(() async {
                                    await OfflineMediaManager.removeDownloadedPdf(
                                      doc.materialId,
                                    );
                                  }),
                            child: const Text('Hapus dari perangkat'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class OfflinePdfPage extends StatefulWidget {
  final int materialId;
  final Widget Function(Uint8List, ValueChanged<int>)? viewerBuilder;
  const OfflinePdfPage({
    super.key,
    required this.materialId,
    this.viewerBuilder,
  });
  @override
  State<OfflinePdfPage> createState() => _OfflinePdfPageState();
}

class _OfflinePdfPageState extends State<OfflinePdfPage>
    with WidgetsBindingObserver {
  Timer? _timer;
  Uint8List? bytes;
  String? error;
  OfflinePdfLicense? license;
  int page = 1;
  bool lastReported = false, confirmed = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    NativeSecurityService.enableSecureMode();
    SessionManager.isLoggedIn.addListener(_account);
    OfflineMediaManager.changes.addListener(_account);
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      try {
        OfflineMediaManager.openOfflinePdfBytes(widget.materialId);
      } catch (_) {
        _account();
      }
    });
    _load();
  }

  void _account() {
    if (mounted) {
      setState(() {
        bytes = null;
        error = 'Sesi berubah. Buka ulang dari daftar unduhan.';
      });
    }
  }

  void _load() {
    try {
      license = OfflineMediaManager.getLicenseForMaterial(widget.materialId);
      bytes = OfflineMediaManager.openOfflinePdfBytes(widget.materialId);
      error = null;
    } catch (_) {
      bytes = null;
      error =
          'Bacaan tidak dapat dibuka. Periksa masa lisensi dan sesi, atau unduh ulang saat online.';
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  void _page(int value) {
    try {
      OfflineMediaManager.queueReadingProgress(
        materialId: widget.materialId,
        pageNumber: value,
        pageCount: license!.pageCount,
        scrollRatio: value / license!.pageCount,
        activeSecondsDelta: 0,
      );
      setState(() {
        page = value;
        lastReported = value == license!.pageCount;
      });
    } catch (_) {
      setState(() {
        bytes = null;
        error = 'Lisensi tidak berlaku. Buka ulang saat online.';
      });
    }
  }

  void _confirm() {
    try {
      OfflineMediaManager.queueReadingProgress(
        materialId: widget.materialId,
        pageNumber: page,
        pageCount: license!.pageCount,
        scrollRatio: 1,
        activeSecondsDelta: 0,
        confirmRead: true,
      );
      setState(() => confirmed = true);
    } catch (_) {
      setState(
        () => error = 'Konfirmasi belum dapat disimpan. Periksa lisensi.',
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    NativeSecurityService.disableSecureMode();
    SessionManager.isLoggedIn.removeListener(_account);
    OfflineMediaManager.changes.removeListener(_account);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(license?.title ?? 'PDF offline')),
    body: SafeArea(
      child: error != null
          ? Padding(padding: const EdgeInsets.all(20), child: Text(error!))
          : bytes == null
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Expanded(
                  child:
                      widget.viewerBuilder?.call(bytes!, _page) ??
                      PdfViewer.data(
                        bytes!,
                        sourceName:
                            'offline-${license!.licenseId}-${license!.sha256}',
                        params: PdfViewerParams(
                          onViewerReady: (document, controller) {
                            if (document.pages.length != license!.pageCount) {
                              setState(() {
                                bytes = null;
                                error =
                                    'Jumlah halaman tidak sesuai. Unduh ulang.';
                              });
                            } else {
                              _page(1);
                            }
                          },
                          onPageChanged: (p) {
                            if (p != null) _page(p);
                          },
                          linkHandlerParams: PdfLinkHandlerParams(
                            onLinkTap: (_) {},
                          ),
                        ),
                      ),
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Halaman $page dari ${license!.pageCount}. Progres tersimpan di perangkat; kelulusan menunggu verifikasi server.',
                      ),
                      if (confirmed)
                        const Text('Konfirmasi menunggu sinkronisasi.')
                      else
                        FilledButton(
                          onPressed: lastReported ? _confirm : null,
                          child: const Text('Saya sudah selesai membaca'),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    ),
  );
}
