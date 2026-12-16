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

class OfflineDownloadsPage extends StatefulWidget {
  const OfflineDownloadsPage({super.key});

  @override
  State<OfflineDownloadsPage> createState() => _OfflineDownloadsPageState();
}

class _OfflineDownloadsPageState extends State<OfflineDownloadsPage> {
  bool _syncing = false;
  int? _renewingMaterialId;
  bool _groupExpanded = true;

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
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
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Gagal menyinkronkan progres offline. Pastikan koneksi internet aktif.',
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
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Lisensi materi #${license.materialId} berhasil diperbarui.',
          ),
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
          builder: (_) => _OfflinePdfViewerScreen(
            materialId: license.materialId,
            contentRevision: license.contentRevision,
            bytes: bytes,
          ),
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
      await OfflineMediaManager.clearForSession();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final licenses = OfflineMediaManager.activeLicensesForCurrentUser;
    final pendingEvents = OfflineMediaManager.pendingEventsForCurrentUser;
    final int totalBytes = licenses.fold<int>(0, (sum, l) => sum + l.sizeBytes);
    final String totalFormatted = _formatBytes(totalBytes);
    final double barFraction = licenses.isEmpty
        ? 0.0
        : (totalBytes / (500 * 1024 * 1024)).clamp(0.06, 1.0);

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
            onPressed: () => context.canPop()
                ? context.pop()
                : Navigator.of(context).maybePop(),
          ),
          title: Text(
            'Unduhan',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
        body: SafeArea(
          child: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.all(SirkuitSpacing.s16),
            children: [
              SirkuitAdaptiveBody(
                maxWidth: 720,
                padding: EdgeInsets.zero,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(SirkuitSpacing.s12),
                      decoration: BoxDecoration(
                        color: tokens.bgBrandSubtle,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.lock_rounded,
                            size: 20,
                            color: tokens.textBrand,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'File terenkripsi dan hanya bisa dibuka di aplikasi ini. Terpakai $totalFormatted.',
                              style: SirkuitTypography.bodySm(tokens.textBrand),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: SirkuitSpacing.s16),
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
                                  ),
                                ),
                              ),
                              Text(
                                '$totalFormatted dipakai',
                                style: SirkuitTypography.labelMd(
                                  tokens.textSecondary,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: barFraction,
                              minHeight: 8,
                              color: tokens.actionPrimary,
                              backgroundColor: tokens.bgMuted,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 14,
                            runSpacing: 6,
                            children: [
                              _LegendDot(
                                color: tokens.actionPrimary,
                                label: 'E-book (${licenses.length} file)',
                                tokens: tokens,
                              ),
                              _LegendDot(
                                color: tokens.badgePromo,
                                label:
                                    'Antrean sinkron (${pendingEvents.length})',
                                tokens: tokens,
                              ),
                            ],
                          ),
                          if (pendingEvents.isNotEmpty) ...[
                            const SizedBox(height: 12),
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
                        ],
                      ),
                    ),
                    const SizedBox(height: SirkuitSpacing.s16),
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
                              'Siap dibaca offline',
                              style: SirkuitTypography.titleSm(
                                tokens.textPrimary,
                              ),
                            ),
                          ),
                          Text(
                            '${licenses.length} berkas',
                            style: SirkuitTypography.labelMd(
                              tokens.textSecondary,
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
                                            '${licenses.length} file · $totalFormatted',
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
                      'Unduhan terenkripsi dan hanya bisa dibuka di aplikasi VBAT. Sambungkan internet minimal 1× per 30 hari agar lisensi offline tetap aktif. Akses berakhir = unduhan ikut terkunci.',
                      style: SirkuitTypography.bodySm(tokens.textTertiary),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Progres yang dibaca offline disinkronkan saat online.',
                      textAlign: TextAlign.center,
                      style: SirkuitTypography.bodySm(tokens.textTertiary),
                    ),
                    if (licenses.isNotEmpty) ...[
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
                ),
              ),
            ],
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
        Text(
          label,
          style: SirkuitTypography.bodySm(
            tokens.textSecondary,
          ).copyWith(fontSize: 11),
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
  final SirkuitColors tokens;
  final VoidCallback onAction;

  const _OfflineLicenseRow({
    required this.license,
    required this.usable,
    required this.formattedSize,
    required this.busy,
    required this.tokens,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(SirkuitSpacing.s12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SirkuitIcon(SirkuitIconName.ebook, size: 32),
          const SizedBox(width: SirkuitSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Materi #${license.materialId}',
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  usable
                      ? 'PDF · Revisi ${license.contentRevision} · $formattedSize'
                      : 'PDF · lisensi berakhir',
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
                const SizedBox(height: 6),
                SirkuitStatusPill(
                  status: usable
                      ? SirkuitStatusKind.success
                      : SirkuitStatusKind.pending,
                  customLabel: usable
                      ? 'Siap dibaca'
                      : 'Perbarui lisensi saat online',
                ),
              ],
            ),
          ),
          const SizedBox(width: SirkuitSpacing.s8),
          TextButton(
            onPressed: busy ? null : onAction,
            child: Text(
              busy ? '...' : (usable ? 'Buka' : 'Perbarui'),
              style: SirkuitTypography.labelMd(tokens.textBrand),
            ),
          ),
        ],
      ),
    );
  }
}

class _OfflinePdfViewerScreen extends StatefulWidget {
  final int materialId;
  final int contentRevision;
  final Uint8List bytes;

  const _OfflinePdfViewerScreen({
    required this.materialId,
    required this.contentRevision,
    required this.bytes,
  });

  @override
  State<_OfflinePdfViewerScreen> createState() =>
      _OfflinePdfViewerScreenState();
}

class _OfflinePdfViewerScreenState extends State<_OfflinePdfViewerScreen> {
  @override
  void initState() {
    super.initState();
    NativeSecurityService.enableSecureMode();
  }

  @override
  void dispose() {
    NativeSecurityService.disableSecureMode();
    super.dispose();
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
            elevation: 0,
            scrolledUnderElevation: 0,
            toolbarHeight: 56,
            titleSpacing: 4,
            title: Text(
              'Materi #${widget.materialId} (Offline)',
              style: SirkuitTypography.titleSm(tokens.textPrimary),
            ),
          ),
          body: SafeArea(
            child: Container(
              color: tokens.bgMuted,
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              child: Container(
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  boxShadow: SirkuitShadows.card(isDark),
                ),
                clipBehavior: Clip.antiAlias,
                child: PdfViewer.data(
                  widget.bytes,
                  sourceName:
                      'offline-${widget.materialId}-rev${widget.contentRevision}-${SessionManager.sessionVersion}',
                  params: PdfViewerParams(
                    linkHandlerParams: PdfLinkHandlerParams(onLinkTap: (_) {}),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
