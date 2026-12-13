import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/session_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../../../core/widgets/sirkuit_icons.dart';
import '../../data/repositories/results_repository.dart';

class LearningResultsPage extends StatefulWidget {
  final String section;
  final int? courseId;
  final ResultsRepository? repository;
  const LearningResultsPage({
    super.key,
    this.section = 'dashboard',
    this.courseId,
    this.repository,
  });
  @override
  State<LearningResultsPage> createState() => _LearningResultsPageState();
}

class _LearningResultsPageState extends State<LearningResultsPage> {
  late final ResultsRepository _repository;
  ResultsPageData? _data;
  String? _error;
  bool _loading = true, _mutating = false;
  int _page = 1, _generation = 0;
  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? ResultsRepository(ApiClient(dio: Dio()));
    SessionManager.isLoggedIn.addListener(_account);
    _load();
  }

  void _account() {
    _generation++;
    if (!SessionManager.isLoggedIn.value) {
      setState(() {
        _data = null;
        _loading = false;
        _error = 'Silakan masuk kembali.';
      });
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await _repository.load(
        widget.section,
        _page,
        courseId: widget.courseId,
      );
      if (mounted && generation == _generation) {
        setState(() {
          _data = data;
          _loading = false;
        });
      }
    } on ResultsFailure catch (e) {
      if (mounted && generation == _generation) {
        setState(() {
          _loading = false;
          _error = e.message;
        });
      }
    }
  }

  Future<void> _action(Future<void> Function() action) async {
    if (_mutating) return;
    final epoch = SessionManager.sessionVersion;
    setState(() {
      _mutating = true;
    });
    try {
      await action();
      if (mounted && epoch == SessionManager.sessionVersion) await _load();
    } on ResultsFailure catch (e) {
      if (mounted && epoch == SessionManager.sessionVersion) {
        setState(() {
          _error = e.message;
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _mutating = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _generation++;
    SessionManager.isLoggedIn.removeListener(_account);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final title = switch (widget.section) {
      'history' => 'Riwayat belajar',
      'credentials' => 'Dokumen saya',
      'hardware' => 'Hardware Solution',
      _ => 'Hasil belajar',
    };
    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        elevation: 0,
        title: Text(title, style: SirkuitTypography.titleMd(tokens.textPrimary)),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(SirkuitSpacing.s16),
            children: [
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: SirkuitSpacing.s40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null) ...[
                SirkuitStateView(
                  icon: SirkuitIconName.info,
                  hue: SirkuitIconHue.amber,
                  title: 'Data belum dapat dimuat',
                  description: _error!,
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    onPressed: _load,
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.actionPrimary,
                      foregroundColor: tokens.actionOnPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                      ),
                    ),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Muat ulang'),
                  ),
                ),
              ] else if (_data != null) ...[
                if (widget.section == 'dashboard') ...[
                  Wrap(
                    spacing: SirkuitSpacing.s12,
                    runSpacing: SirkuitSpacing.s8,
                    children: [
                      OutlinedButton(
                        onPressed: () => context.push('/learning-history'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tokens.textBrand,
                          side: BorderSide(color: tokens.borderStrong),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.rFull,
                            ),
                          ),
                        ),
                        child: const Text('Riwayat nilai'),
                      ),
                      OutlinedButton(
                        onPressed: () => context.push('/certificate'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: tokens.textBrand,
                          side: BorderSide(color: tokens.borderStrong),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.rFull,
                            ),
                          ),
                        ),
                        child: const Text('Dokumen saya'),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                ],
                if (widget.section == 'credentials')
                  Container(
                    margin: const EdgeInsets.only(bottom: SirkuitSpacing.s16),
                    padding: const EdgeInsets.all(SirkuitSpacing.s12),
                    decoration: BoxDecoration(
                      color: tokens.bgBrandSubtle,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    ),
                    child: Text(
                      'Sertifikat kelulusan berbeda dari KTA membership. Daftar hanya memuat dokumen yang tercatat pada akun Anda.',
                      style: SirkuitTypography.bodySm(tokens.textBrand),
                    ),
                  ),
                if (_data!.items.isEmpty)
                  const SirkuitStateView(
                    icon: SirkuitIconName.ebook,
                    hue: SirkuitIconHue.blue,
                    title: 'Belum ada data',
                    description: 'Belum ada data untuk akun ini.',
                  ),
                for (final item in _data!.items)
                  Card(
                    color: tokens.bgSurface,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: SirkuitSpacing.s12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      side: BorderSide(color: tokens.borderDefault),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(SirkuitSpacing.s16),
                      child: widget.section == 'history'
                          ? _history(item, tokens)
                          : widget.section == 'credentials'
                          ? _credential(item, tokens)
                          : _course(item, tokens),
                    ),
                  ),
                if (_data!.lastPage > 1 || _page > 1)
                  Wrap(
                    spacing: SirkuitSpacing.s12,
                    runSpacing: SirkuitSpacing.s8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: _page > 1 && !_mutating
                            ? () {
                                _page--;
                                _load();
                              }
                            : null,
                        child: const Text('Sebelumnya'),
                      ),
                      Text(
                        'Halaman $_page dari ${_data!.lastPage}',
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                      OutlinedButton(
                        onPressed: _page < _data!.lastPage && !_mutating
                            ? () {
                                _page++;
                                _load();
                              }
                            : null,
                        child: const Text('Berikutnya'),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _course(Map<String, dynamic> item, SirkuitColors tokens) {
    final c = item['course'] as Map;
    final progress = item['progress'] as Map;
    final access = item['access'] as Map;
    final hardware = item['hardware'] as Map;
    final double percent = ((progress['percent'] as num).toDouble() / 100)
        .clamp(0.0, 1.0);
    final bool hasAccess = access['has_access'] == true;
    final bool hasHs = hardware['has_access'] == true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                c['title'] as String,
                style: SirkuitTypography.titleMd(tokens.textPrimary),
              ),
            ),
            const SizedBox(width: SirkuitSpacing.s8),
            SirkuitStatusPill(
              status: hasAccess
                  ? SirkuitStatusKind.success
                  : SirkuitStatusKind.failed,
              customLabel: hasAccess ? 'Aktif' : 'Terkunci',
            ),
          ],
        ),
        const SizedBox(height: SirkuitSpacing.s12),
        SirkuitProgressBar(progress: percent),
        const SizedBox(height: SirkuitSpacing.s8),
        Text(
          'Aktivitas wajib selesai: ${(progress['percent'] as num).toStringAsFixed(0)}%',
          style: SirkuitTypography.labelMd(tokens.textPrimary),
        ),
        const SizedBox(height: SirkuitSpacing.s4),
        Text(
          hasAccess
              ? 'Akses kelas aktif'
              : _reason(access['reason'] as String),
          style: SirkuitTypography.bodySm(tokens.textSecondary),
        ),
        Text(
          hasHs
              ? 'HS: syarat akses terpenuhi'
              : _reason(hardware['reason'] as String),
          style: SirkuitTypography.bodySm(tokens.textSecondary),
        ),
        const SizedBox(height: SirkuitSpacing.s12),
        Wrap(
          spacing: SirkuitSpacing.s12,
          runSpacing: SirkuitSpacing.s8,
          children: [
            OutlinedButton(
              onPressed: () => context.push('/courses/${c['id']}'),
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.textBrand,
                side: BorderSide(color: tokens.borderStrong),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                ),
              ),
              child: const Text('Buka silabus'),
            ),
            if (widget.section != 'hardware')
              OutlinedButton(
                onPressed: () =>
                    context.push('/hardware-solution?courseId=${c['id']}'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.textBrand,
                  side: BorderSide(color: tokens.borderStrong),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  ),
                ),
                child: const Text('Lihat status HS'),
              ),
            if (item['can_issue_certificate'] == true &&
                item['certificate_id'] == null)
              FilledButton(
                onPressed: _mutating
                    ? null
                    : () => _action(() => _repository.issue(c['id'] as int)),
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.actionPrimary,
                  foregroundColor: tokens.actionOnPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  ),
                ),
                child: const Text('Terbitkan sertifikat'),
              ),
            if (item['certificate_id'] != null)
              OutlinedButton(
                onPressed: () => context.push('/certificate'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: tokens.textBrand,
                  side: BorderSide(color: tokens.actionPrimary),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  ),
                ),
                child: const Text('Lihat sertifikat'),
              ),
          ],
        ),
        if (widget.section == 'hardware' && hasHs) ...[
          const SizedBox(height: SirkuitSpacing.s12),
          if ((hardware['courses'] as List).isEmpty)
            Text(
              'Belum ada konten HS yang diterbitkan untuk kelas ini.',
              style: SirkuitTypography.bodySm(tokens.textSecondary),
            ),
          for (final course in hardware['courses'] as List)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const SirkuitIconTile(
                icon: SirkuitIconName.chip,
                hue: SirkuitIconHue.orange,
                size: SirkuitIconTileSize.s40,
              ),
              title: Text(
                course['title'] as String,
                style: SirkuitTypography.labelLg(tokens.textPrimary),
              ),
              trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
              onTap: () => context.push('/courses/${course['id']}'),
            ),
        ],
      ],
    );
  }

  Widget _history(Map<String, dynamic> item, SirkuitColors tokens) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        item['title'] as String,
        style: SirkuitTypography.titleSm(tokens.textPrimary),
      ),
      const SizedBox(height: SirkuitSpacing.s8),
      Text(
        item['grade_status'] == 'pending_review'
            ? 'Menunggu penilaian'
            : item['score'] == null
            ? 'Attempt tidak dinilai'
            : 'Nilai: ${(item['score'] as num).toStringAsFixed(2)}/100 · ${item['passed'] == true ? 'Lulus' : 'Belum lulus'}',
        style: SirkuitTypography.bodyMd(tokens.textSecondary),
      ),
      for (final feedback in item['feedback'] as List)
        if ((feedback['feedback'] as String).isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: SirkuitSpacing.s4),
            child: Text(
              feedback['feedback'] as String,
              style: SirkuitTypography.bodySm(tokens.textSecondary),
            ),
          ),
    ],
  );

  Widget _credential(Map<String, dynamic> item, SirkuitColors tokens) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          SirkuitIconTile(
            icon: item['type'] == 'kta'
                ? SirkuitIconName.kta
                : SirkuitIconName.certificate,
            hue: item['type'] == 'kta'
                ? SirkuitIconHue.blue
                : SirkuitIconHue.green,
            size: SirkuitIconTileSize.s40,
          ),
          const SizedBox(width: SirkuitSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['type'] == 'course_completion'
                      ? 'Sertifikat kelulusan'
                      : item['type'] == 'kta'
                      ? 'KTA membership'
                      : 'Dokumen tercatat',
                  style: SirkuitTypography.labelSm(tokens.textSecondary),
                ),
                Text(
                  item['title'] as String,
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
              ],
            ),
          ),
          SirkuitStatusPill(
            status: item['is_valid'] == true
                ? SirkuitStatusKind.success
                : SirkuitStatusKind.failed,
            customLabel: item['is_valid'] == true ? 'Lulus' : 'Dicabut',
          ),
        ],
      ),
      const SizedBox(height: SirkuitSpacing.s12),
      Text(
        item['learner_name'] as String,
        style: SirkuitTypography.titleMd(tokens.textBrand),
      ),
      const SizedBox(height: SirkuitSpacing.s4),
      SelectableText(
        item['number'] as String,
        style: SirkuitTypography.bodySm(tokens.textSecondary),
      ),
      const SizedBox(height: SirkuitSpacing.s4),
      Text(
        item['is_valid'] == true
            ? 'Status: valid'
            : 'Status: dicabut/tidak berlaku',
        style: SirkuitTypography.bodySm(
          item['is_valid'] == true ? tokens.textSuccess : tokens.textDanger,
        ),
      ),
      if (item['revoke_reason'] != null)
        Padding(
          padding: const EdgeInsets.only(top: SirkuitSpacing.s4),
          child: Text(
            item['revoke_reason'] as String,
            style: SirkuitTypography.bodySm(tokens.textDanger),
          ),
        ),
      if (item['type'] == 'course_completion')
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(
            'Izinkan verifikasi publik',
            style: SirkuitTypography.labelLg(tokens.textPrimary),
          ),
          subtitle: Text(
            'Nama dan judul kelas dapat dilihat melalui tautan verifikasi.',
            style: SirkuitTypography.bodySm(tokens.textSecondary),
          ),
          activeThumbColor: tokens.actionPrimary,
          value: item['is_public'] as bool,
          onChanged: _mutating
              ? null
              : (v) =>
                    _action(() => _repository.visibility(item['id'] as int, v)),
        ),
      if (item['is_public'] == true && item['verification_url'] != null) ...[
        const SizedBox(height: SirkuitSpacing.s8),
        QrImageView(
          data: item['verification_url'] as String,
          size: 160,
          backgroundColor: Colors.white,
        ),
      ],
      if (item['has_document'] == true) ...[
        const SizedBox(height: SirkuitSpacing.s12),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => CredentialDocumentPage(
                id: item['id'] as int,
                title: item['title'] as String,
                repository: _repository,
              ),
            ),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: tokens.textBrand,
            side: BorderSide(color: tokens.actionPrimary),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            ),
          ),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('Buka dokumen PDF'),
        ),
      ],
    ],
  );
  String _reason(String reason) => switch (reason) {
    'premium_required' => 'HS terkunci: premium belum aktif.',
    'course_incomplete' => 'HS terkunci: tuntaskan materi dan kuis wajib.',
    'expired' => 'Akses paket kelas berakhir.',
    'revoked' => 'Akses paket kelas dicabut.',
    'prerequisite_unavailable' => 'Kelas prasyarat HS belum ditetapkan.',
    _ => 'Akses belum tersedia: $reason',
  };
}

class CredentialDocumentPage extends StatefulWidget {
  final int id;
  final String title;
  final ResultsRepository repository;
  const CredentialDocumentPage({
    super.key,
    required this.id,
    required this.title,
    required this.repository,
  });
  @override
  State<CredentialDocumentPage> createState() => _CredentialDocumentPageState();
}

class _CredentialDocumentPageState extends State<CredentialDocumentPage> {
  Uint8List? _bytes;
  String? _error;
  int _generation = 0;
  @override
  void initState() {
    super.initState();
    SessionManager.isLoggedIn.addListener(_account);
    _load();
  }

  void _account() {
    _generation++;
    if (mounted) {
      setState(() {
        _bytes = null;
        _error = 'Sesi akun berubah. Buka ulang dokumen.';
      });
    }
  }

  Future<void> _load() async {
    final g = ++_generation;
    try {
      final bytes = await widget.repository.document(widget.id);
      if (mounted && g == _generation) setState(() => _bytes = bytes);
    } on ResultsFailure catch (e) {
      if (mounted && g == _generation) setState(() => _error = e.message);
    }
  }

  @override
  void dispose() {
    _generation++;
    SessionManager.isLoggedIn.removeListener(_account);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: SafeArea(
      child: _error != null
          ? Padding(padding: const EdgeInsets.all(20), child: Text(_error!))
          : _bytes == null
          ? const Center(child: CircularProgressIndicator())
          : PdfViewer.data(
              _bytes!,
              sourceName:
                  'credential-${widget.id}-${SessionManager.sessionVersion}',
              params: PdfViewerParams(
                linkHandlerParams: PdfLinkHandlerParams(onLinkTap: (_) {}),
              ),
            ),
    ),
  );
}
