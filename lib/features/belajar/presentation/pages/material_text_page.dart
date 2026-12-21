import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/sirkuit_tokens.dart';
import '../../../../core/theme/theme_manager.dart';
import '../../../../core/utils/native_security_service.dart';
import '../../../../core/utils/safe_link.dart';
import '../../../../core/utils/session_manager.dart';
import '../../../../core/widgets/sirkuit_components.dart';
import '../../data/repositories/material_completion_repository.dart';
import '../widgets/course_widgets.dart';
import '../widgets/material_completion_bar.dart';

/// Text (`text_content`) or external-link (`external_link`) material.
/// Text: scroll to the end, then confirm. Link: open it, then confirm.
class MaterialTextPage extends StatefulWidget {
  final int courseId;
  final int materialId;
  final MaterialCompletionRepository? repository;
  final Future<bool> Function(Uri)? launcher;
  const MaterialTextPage({
    super.key,
    required this.courseId,
    required this.materialId,
    this.repository,
    this.launcher,
  });
  @override
  State<MaterialTextPage> createState() => _MaterialTextPageState();
}

class _MaterialTextPageState extends State<MaterialTextPage>
    with SecureScreenMixin {
  late final MaterialCompletionRepository _repository =
      widget.repository ?? MaterialCompletionRepository();
  // No offset restore: reloaded content must be scrolled again from the top.
  final _scroll = ScrollController(keepScrollOffset: false);
  final int _epoch = SessionManager.sessionVersion;
  MaterialContent? _content;
  MaterialFailure? _failure;
  bool _loading = true, _busy = false, _reachedEnd = false, _completed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_checkEnd);
    SessionManager.isLoggedIn.addListener(_accountChanged);
    _load();
  }

  @override
  void dispose() {
    SessionManager.isLoggedIn.removeListener(_accountChanged);
    _scroll.dispose();
    super.dispose();
  }

  void _accountChanged() {
    if (!mounted) return;
    if (!SessionManager.isLoggedIn.value ||
        _epoch != SessionManager.sessionVersion) {
      setState(() {
        _content = null;
        _failure = const MaterialFailure(
          'Sesi akun berubah. Buka kembali setelah masuk.',
        );
      });
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _content = null;
      _failure = null;
    });
    try {
      final content = await _repository.fetch(widget.materialId);
      if (!mounted) return;
      setState(() {
        _content = content;
        _reachedEnd = content.reachedEnd;
        _completed = content.completed;
      });
      // Short text that fits one screen has no scroll to wait for.
      if (content.materialType == 'text_content') {
        WidgetsBinding.instance.addPostFrameCallback((_) => _checkEnd());
      }
    } on MaterialFailure catch (e) {
      if (mounted) setState(() => _failure = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _checkEnd() {
    if (!mounted ||
        !_scroll.hasClients ||
        _content == null ||
        _reachedEnd ||
        _busy ||
        _failure != null) {
      return;
    }
    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 1) _mark('reached_end');
  }

  Future<void> _mark(String step) async {
    final content = _content!;
    setState(() {
      _busy = true;
      _failure = null;
    });
    try {
      final progress = await _repository.mark(
        content.id,
        step,
        content.sourceHash,
      );
      if (mounted && identical(content, _content)) {
        setState(() {
          _reachedEnd = progress.reachedEnd;
          _completed = progress.completed;
        });
      }
    } on MaterialFailure catch (e) {
      if (mounted) setState(() => _failure = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openLink() async {
    final uri = Uri.parse(_content!.externalUrl!);
    bool opened;
    try {
      opened = await (widget.launcher ??
          (u) => SafeLink.open(context, u.toString()))(uri);
    } catch (_) {
      opened = false;
    }
    if (!mounted) return;
    if (!opened) {
      setState(
        () => _failure = const MaterialFailure('Tautan tidak dapat dibuka.'),
      );
      return;
    }
    if (!_reachedEnd) await _mark('reached_end');
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final content = _content;
    final isText = content?.materialType == 'text_content';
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
          shape: isDark
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
          title: Text(
            content?.title ?? 'Materi',
            style: SirkuitTypography.titleMd(tokens.textPrimary),
          ),
        ),
      body: SafeArea(
        child: content == null
            ? (_loading
                  ? const Center(child: CircularProgressIndicator())
                  : CourseNotice(
                      message: _failure?.message ?? 'Materi tidak tersedia.',
                      button: 'Muat ulang',
                      onPressed: _load,
                    ))
            : SirkuitAdaptiveBody(
                maxWidth: 760,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    Expanded(
                      child: isText
                          ? SingleChildScrollView(
                              controller: _scroll,
                              padding: const EdgeInsets.all(SirkuitSpacing.s16),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                                decoration: BoxDecoration(
                                  color: tokens.bgSurface,
                                  borderRadius: BorderRadius.circular(
                                    SirkuitSpacing.r16,
                                  ),
                                  border: Border.all(
                                    color: tokens.borderDefault,
                                  ),
                                ),
                                child: Text(
                                  content.contentText!,
                                  style: SirkuitTypography.bodyLg(
                                    tokens.textPrimary,
                                  ),
                                ),
                              ),
                            )
                          : ListView(
                              padding: const EdgeInsets.all(SirkuitSpacing.s16),
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(
                                    SirkuitSpacing.s16,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.bgSurface,
                                    borderRadius: BorderRadius.circular(
                                      SirkuitSpacing.r16,
                                    ),
                                    border: Border.all(
                                      color: tokens.borderDefault,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Materi ini ada di situs luar. Buka tautan, baca sampai selesai, lalu kembali ke aplikasi untuk konfirmasi.',
                                        style: SirkuitTypography.bodyMd(
                                          tokens.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: SirkuitSpacing.s12),
                                      SelectableText(
                                        content.externalUrl!,
                                        style: SirkuitTypography.labelMd(
                                          tokens.textBrand,
                                        ),
                                      ),
                                      const SizedBox(height: SirkuitSpacing.s16),
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: OutlinedButton.icon(
                                          onPressed: _busy ? null : _openLink,
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: tokens.textBrand,
                                            side: BorderSide(
                                              color: tokens.actionPrimary,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    SirkuitSpacing.r12,
                                                  ),
                                            ),
                                          ),
                                          icon: const Icon(Icons.open_in_new),
                                          label: const Text('Buka tautan'),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                    ),
                    MaterialCompletionBar(
                      label: isText
                          ? 'Tandai selesai'
                          : 'Saya sudah selesai membaca',
                      hint: isText
                          ? 'Gulir sampai akhir bacaan untuk mengaktifkan tombol.'
                          : 'Buka tautan terlebih dahulu untuk mengaktifkan tombol.',
                      completed: _completed,
                      onConfirm: _reachedEnd && !_busy && _failure == null
                          ? () => _mark('confirm')
                          : null,
                      error: _failure?.message,
                      onReload: _load,
                    ),
                  ],
                ),
              ),
      ),
      ),
    );
  }
}
