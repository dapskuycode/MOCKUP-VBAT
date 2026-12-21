import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/utils/offline_media_manager.dart';
import '../../../../core/utils/session_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../../../core/widgets/sirkuit_state_view.dart';
import '../../../../core/widgets/vbat_navigation.dart';

class OfflineDownloadsPage extends StatefulWidget {
  const OfflineDownloadsPage({super.key});

  @override
  State<OfflineDownloadsPage> createState() => _OfflineDownloadsPageState();
}

class _OfflineDownloadsPageState extends State<OfflineDownloadsPage> {
  bool _syncing = false;
  int? _renewingMaterialId;
  bool _groupExpanded = true;
  bool _manageMode = false;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    OfflineMediaManager.changes.addListener(_onThemeChanged);
    // Reads the library from disk, also when the server could not verify the session.
    // Online, the server's time and license list correct the library.
    OfflineMediaManager.init().then((_) {
      OfflineMediaManager.syncWhenOnline();
      OfflineMediaManager.reconcileWithServer();
    });
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    OfflineMediaManager.changes.removeListener(_onThemeChanged);
    super.dispose();
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return '0 MB';
    final mb = bytes / (1024 * 1024);
    if (mb < 1) {
      final kb = (bytes / 1024).toStringAsFixed(0);
      return '$kb KB';
    }
    if (mb >= 1024) {
      return '${(mb / 1024).toStringAsFixed(1)} GB';
    }
    return '${mb.toStringAsFixed(1)} MB';
  }

  bool _isLicenseUsable(OfflinePdfLicense license) {
    return license.status == 'active' &&
        !license.expiresAt.isBefore(DateTime.now().toUtc());
  }

  Future<void> _syncProgress() async {
    if (_syncing) return;
    setState(() => _syncing = true);
    final tokens = ThemeManager.tokens(context);
    try {
      final result = await OfflineMediaManager.syncPendingEvents();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sinkronisasi selesai: ${result.acceptedCount} diterima, ${result.rejectedCount} ditolak.',
          ),
          backgroundColor: tokens.textBrand,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is OfflinePolicyException
                ? e.message
                : 'Gagal menyinkronkan progres offline. Pastikan koneksi internet aktif.',
          ),
          backgroundColor: tokens.statusDanger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _renewLicense(OfflinePdfLicense license) async {
    if (_renewingMaterialId != null) return;
    setState(() => _renewingMaterialId = license.materialId);
    final tokens = ThemeManager.tokens(context);
    try {
      await OfflineMediaManager.downloadLicensedPdf(
        materialId: license.materialId,
        title: license.title,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lisensi "${license.title}" berhasil diperbarui.'),
          backgroundColor: tokens.statusSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on OfflinePolicyException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: tokens.statusDanger,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _renewingMaterialId = null);
    }
  }

  void _openOfflinePdf(OfflinePdfLicense license) {
    final tokens = ThemeManager.tokens(context);
    try {
      final bytes = OfflineMediaManager.openOfflinePdfBytes(license.materialId);
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OfflinePdfReader(license: license, bytes: bytes),
        ),
      );
    } on OfflinePolicyException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: tokens.statusDanger,
          behavior: SnackBarBehavior.floating,
        ),
      );
      setState(() {});
    }
  }

  Future<void> _confirmClearAll() async {
    final tokens = ThemeManager.tokens(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus semua unduhan?'),
        content: const Text(
          'Seluruh berkas PDF offline pada perangkat ini akan dihapus dan harus diunduh ulang saat online.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: tokens.statusDanger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus semua'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final removal = OfflineMediaManager.removeAll();
      if (mounted) {
        setState(() {
          _manageMode = false;
        });
      }
      await removal;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isCompact = !SirkuitBreakpoints.useNavRail(screenWidth);
    final licenses = OfflineMediaManager.activeLicensesForCurrentUser;
    final pendingEvents = OfflineMediaManager.pendingEventsForCurrentUser;
    final rejectedEvents = OfflineMediaManager.rejectedEventsForCurrentUser;
    final int ebookBytes = licenses.fold<int>(0, (sum, l) => sum + l.sizeBytes);
    final int totalBytes = ebookBytes;
    final String totalFormatted = _formatBytes(totalBytes);
    final String ebookFormatted = _formatBytes(ebookBytes);
    final double totalBarRatio = totalBytes == 0
        ? 0.0
        : (totalBytes / OfflineMediaManager.quotaBytes).clamp(0.06, 1.0);
    final double ebookPortion = totalBytes == 0
        ? 0.0
        : (ebookBytes / totalBytes) * totalBarRatio;
    final bool hasAnyItem = licenses.isNotEmpty;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        bottomNavigationBar: isCompact
            ? VbatBottomNav(
                activeLogicalIndex: 2,
                tokens: tokens,
                onSelectLogicalIndex: (index) {
                  SessionManager.currentTabIndex.value = index;
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/main');
                  }
                },
              )
            : null,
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
            onPressed: () => context.canPop()
                ? context.pop()
                : Navigator.of(context).maybePop(),
          ),
          title: Text(
            'Unduhan',
            style: SirkuitTypography.titleLg(tokens.textPrimary).copyWith(
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final bool isSplit =
                  constraints.maxWidth >= SirkuitBreakpoints.mediumMax;
              final Widget storageAndActive = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- KARTU PENYIMPANAN (Figma 114:6207) ---
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(14),
                        border: isDark
                            ? Border.all(color: tokens.borderDefault)
                            : null,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Penyimpanan',
                                  style: SirkuitTypography.labelLg(
                                    tokens.textPrimary,
                                  ).copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Flexible(
                                child: Text(
                                  '$totalFormatted dari ${OfflineMediaManager.quotaBytes ~/ (1024 * 1024)} MB dipakai',
                                  textAlign: TextAlign.end,
                                  style: SirkuitTypography.labelMd(
                                    tokens.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: Container(
                              height: 8,
                              color: tokens.bgMuted,
                              child: LayoutBuilder(
                                builder: (_, c) {
                                  final w = c.maxWidth;
                                  return Row(
                                    children: [
                                      if (ebookPortion > 0)
                                        Container(
                                          width: w * ebookPortion,
                                          height: 8,
                                          color: tokens.badgePromo,
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              _LegendDot(
                                color: tokens.badgePromo,
                                label: 'E-book $ebookFormatted',
                                tokens: tokens,
                              ),
                              _LegendDot(
                                color: tokens.borderStrong,
                                label: 'Antrean sinkron ${pendingEvents.length}',
                                tokens: tokens,
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Bacaan offline hanya dihitung bila HP kembali online dalam 24 jam setelah membaca.',
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
                          ),
                          if (pendingEvents.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Divider(height: 1, color: tokens.borderDefault),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${pendingEvents.length} progres baca menunggu sinkronisasi ke server.',
                                    style: SirkuitTypography.bodySm(
                                      tokens.textSecondary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: _syncing ? null : _syncProgress,
                                  child: Text(
                                    _syncing ? 'Menyinkronkan…' : 'Sinkronkan',
                                    style: SirkuitTypography.labelMd(
                                      tokens.textBrand,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (rejectedEvents.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(
                              '${rejectedEvents.length} progres baca ditolak server: ${rejectedEvents.last.message ?? rejectedEvents.last.reasonCode ?? 'tanpa alasan'}',
                              style: SirkuitTypography.bodySm(
                                tokens.textDanger,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              );

              final Widget readySection = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (licenses.isEmpty)
                    const SirkuitStateView(
                      icon: SirkuitIconName.ebook,
                      hue: SirkuitIconHue.blue,
                      title: 'Belum ada unduhan offline',
                      description:
                          'Materi PDF/E-Book berlisensi yang diunduh untuk dibaca offline akan muncul di sini.',
                    )
                  else ...[
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Siap ditonton offline',
                              style: SirkuitTypography.titleSm(
                                tokens.textPrimary,
                              ).copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () =>
                                setState(() => _manageMode = !_manageMode),
                            child: Text(
                              _manageMode ? 'Selesai' : 'Kelola',
                              style: SirkuitTypography.labelMd(
                                tokens.textBrand,
                              ).copyWith(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      Container(
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(14),
                          border: isDark
                              ? Border.all(color: tokens.borderDefault)
                              : null,
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                            InkWell(
                              onTap: () => setState(
                                () => _groupExpanded = !_groupExpanded,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'E-book & PDF Terlisensi',
                                            style: SirkuitTypography.labelLg(
                                              tokens.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${licenses.length} file · $ebookFormatted',
                                            style: SirkuitTypography.bodySm(
                                              tokens.textTertiary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Icon(
                                      _groupExpanded
                                          ? Icons.expand_less_rounded
                                          : Icons.expand_more_rounded,
                                      size: 22,
                                      color: tokens.textSecondary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_groupExpanded)
                              for (final lic in licenses) ...[
                                Divider(height: 1, color: tokens.borderDefault),
                                _OfflineLicenseRow(
                                  license: lic,
                                  usable: _isLicenseUsable(lic),
                                  formattedSize: _formatBytes(lic.sizeBytes),
                                  busy: _renewingMaterialId == lic.materialId,
                                  manageMode: _manageMode,
                                  tokens: tokens,
                                  onAction: _isLicenseUsable(lic)
                                      ? () => _openOfflinePdf(lic)
                                      : () => _renewLicense(lic),
                                ),
                              ],
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: SirkuitSpacing.s16),
                    Text(
                      'Unduhan terenkripsi dan hanya bisa dibuka di aplikasi VBAT. Lisensi offline berlaku 7 hari; sambungkan internet lalu perbarui sebelum berakhir. Akses berakhir = unduhan ikut terkunci.',
                      style: SirkuitTypography.bodySm(tokens.textTertiary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Progres yang dibaca offline disinkronkan saat online.',
                      textAlign: TextAlign.center,
                      style: SirkuitTypography.bodySm(tokens.textTertiary),
                    ),
                    if (hasAnyItem) ...[
                      const SizedBox(height: SirkuitSpacing.s12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: _confirmClearAll,
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            foregroundColor: tokens.textDanger,
                          ),
                          child: Text(
                            'Hapus semua unduhan',
                            style: SirkuitTypography.labelLg(tokens.textDanger),
                          ),
                        ),
                      ),
                    ],
                  ],
              );

              return ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.all(isSplit ? SirkuitSpacing.s24 : SirkuitSpacing.s16),
                children: [
                  SirkuitAdaptiveBody(
                    maxWidth: isSplit ? 1120 : 720,
                    padding: EdgeInsets.zero,
                    child: isSplit
                        ? SirkuitSplitLayout(
                            primaryFlex: 4,
                            secondaryFlex: 6,
                            spacing: SirkuitSpacing.s24,
                            primary: storageAndActive,
                            secondary: readySection,
                          )
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              storageAndActive,
                              const SizedBox(height: SirkuitSpacing.s16),
                              readySection,
                            ],
                          ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final SirkuitColors tokens;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.tokens,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: SirkuitTypography.bodySm(
              tokens.textSecondary,
            ).copyWith(fontSize: 11),
          ),
        ),
      ],
    );
  }
}

class _OfflineLicenseRow extends StatelessWidget {
  final OfflinePdfLicense license;
  final bool usable;
  final String formattedSize;
  final bool busy;
  final bool manageMode;
  final SirkuitColors tokens;
  final VoidCallback onAction;

  const _OfflineLicenseRow({
    required this.license,
    required this.usable,
    required this.formattedSize,
    required this.busy,
    required this.manageMode,
    required this.tokens,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(26, 8, 14, 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              color: tokens.bgMuted,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              usable ? '✓ Offline' : 'Terkunci',
              style: SirkuitTypography.labelSm(
                usable ? tokens.textSuccess : tokens.textWarning,
              ).copyWith(fontSize: 10, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${license.title} · Rev ${license.contentRevision}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SirkuitTypography.bodySm(tokens.textPrimary).copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            formattedSize,
            style: SirkuitTypography.bodySm(tokens.textTertiary).copyWith(
              fontSize: 11,
            ),
          ),
          if (manageMode || !usable) ...[
            const SizedBox(width: 6),
            TextButton(
              onPressed: busy ? null : onAction,
              style: TextButton.styleFrom(
                minimumSize: const Size(0, 32),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(
                busy ? '...' : (usable ? 'Buka' : 'Perbarui'),
                style: SirkuitTypography.labelMd(tokens.textBrand),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Reads a downloaded PDF and queues each page reached for the server.
class OfflinePdfReader extends StatefulWidget {
  final OfflinePdfLicense license;
  final Uint8List bytes;

  /// Replaces the PDF view in tests; call `onPage` with a page number.
  final Widget Function(Uint8List bytes, ValueChanged<int> onPage)?
  viewerBuilder;

  const OfflinePdfReader({
    super.key,
    required this.license,
    required this.bytes,
    this.viewerBuilder,
  });

  @override
  State<OfflinePdfReader> createState() => _OfflinePdfReaderState();
}

class _OfflinePdfReaderState extends State<OfflinePdfReader>
    with SecureScreenMixin {
  Timer? _check;
  int _page = 0;
  bool _confirmed = false;

  int get _pageCount => widget.license.pageCount;

  @override
  void initState() {
    super.initState();
    OfflineMediaManager.changes.addListener(_recheck);
    // The license can end while the PDF is open.
    _check = Timer.periodic(const Duration(minutes: 1), (_) => _recheck());
  }

  @override
  void dispose() {
    _check?.cancel();
    OfflineMediaManager.changes.removeListener(_recheck);
    super.dispose();
  }

  void _recheck() {
    if (!mounted) return;
    try {
      OfflineMediaManager.checkLicense(widget.license.materialId);
    } on OfflinePolicyException catch (e) {
      _check?.cancel();
      final messenger = ScaffoldMessenger.maybeOf(context);
      Navigator.of(context).maybePop();
      messenger?.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  void _queue(int page, {bool confirm = false}) {
    if (page < 1 || page > _pageCount || (page == _page && !confirm)) return;
    try {
      OfflineMediaManager.queueReadingProgress(
        materialId: widget.license.materialId,
        pageNumber: page,
        pageCount: _pageCount,
        confirmRead: confirm,
      );
      setState(() {
        _page = page;
        _confirmed = _confirmed || confirm;
      });
    } on OfflinePolicyException catch (e) {
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    return ScreenRecordingGuard(
      onBack: () => Navigator.of(context).maybePop(),
      child: AnnotatedRegion<SystemUiOverlayStyle>(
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
            title: Text(
              '${widget.license.title} (Offline)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SirkuitTypography.titleSm(tokens.textPrimary),
            ),
          ),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: Container(
                    color: tokens.bgMuted,
                    padding: const EdgeInsets.all(SirkuitSpacing.s16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        border: isDark
                            ? Border.all(color: tokens.borderDefault)
                            : null,
                        boxShadow: SirkuitShadows.card(isDark),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child:
                          widget.viewerBuilder?.call(widget.bytes, _queue) ??
                          PdfViewer.data(
                            widget.bytes,
                            sourceName:
                                'offline-${widget.license.materialId}-rev${widget.license.contentRevision}-${SessionManager.sessionVersion}',
                            params: PdfViewerParams(
                              onPageChanged: (p) {
                                if (p != null) _queue(p);
                              },
                              linkHandlerParams: PdfLinkHandlerParams(
                                onLinkTap: (_) {},
                              ),
                            ),
                          ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(SirkuitSpacing.s16),
                  child: _confirmed
                      ? Text(
                          'Konfirmasi tersimpan dan dikirim saat online.',
                          style: SirkuitTypography.bodySm(tokens.textSuccess),
                        )
                      : SirkuitButton(
                          label: 'Saya sudah selesai membaca',
                          onPressed: _page == _pageCount
                              ? () => _queue(_page, confirm: true)
                              : null,
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
