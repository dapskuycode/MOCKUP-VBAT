import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';

class ForumSearchPage extends StatefulWidget {
  final InfoRepository? repository;
  const ForumSearchPage({super.key, this.repository});

  @override
  State<ForumSearchPage> createState() => _ForumSearchPageState();
}

class _ForumSearchPageState extends State<ForumSearchPage> {
  late final InfoRepository _repository =
      widget.repository ?? InfoRepository();
  final _controller = TextEditingController();
  Timer? _debounce;
  int _request = 0;
  List<InfoItem>? _results;
  bool _loading = false;
  bool _failed = false;

  String get _query => _controller.text.trim();

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String _) {
    _debounce?.cancel();
    // Anything still on its way belongs to the older text.
    _request++;
    if (_query.isEmpty) {
      setState(() {
        _results = null;
        _loading = _failed = false;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 300), _search);
  }

  Future<void> _search() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
    });
    List<InfoItem>? results;
    try {
      results = await _repository.listPublished(query: _query);
    } catch (_) {}
    if (!mounted || request != _request) return;
    setState(() {
      _results = results;
      _failed = results == null;
      _loading = false;
    });
  }

  Widget _buildBody() {
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_failed) return SirkuitStatePresets.serverError(onRetry: _search);
    final results = _results;
    if (results == null) {
      return const SirkuitStateView(
        icon: SirkuitIconName.search,
        title: 'Cari di Pusat Informasi',
        description:
            'Gunakan kata kunci lowongan, program magang, atau jadwal pelatihan offline.',
      );
    }
    if (results.isEmpty) return SirkuitStatePresets.emptySearch(_query);
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: SirkuitSpacing.s16),
      itemCount: results.length,
      separatorBuilder: (_, _) => const SizedBox(height: SirkuitSpacing.s8),
      itemBuilder: (context, i) => _buildResult(results[i]),
    );
  }

  Widget _buildResult(InfoItem item) {
    final tokens = ThemeManager.tokens(context);
    return Material(
      color: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        side: BorderSide(color: tokens.borderDefault),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(
          item.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
        subtitle: Text(
          '${item.category} · ${item.toForumPostMap()['date']}',
          style: SirkuitTypography.bodySm(tokens.textSecondary),
        ),
        onTap: () => context.push('/info/${item.slug}'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
          tooltip: 'Kembali',
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/main'),
        ),
        title: Text(
          'Cari Informasi',
          style: SirkuitTypography.titleMd(tokens.textPrimary),
        ),
        bottom: isDark
            ? PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Container(height: 1, color: tokens.borderDefault),
              )
            : null,
      ),
      body: SirkuitAdaptiveBody(
        maxWidth: 640,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
                0,
              ),
              child: SirkuitTextField(
                controller: _controller,
                hintText: 'Cari lowongan, magang, pelatihan…',
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: tokens.textTertiary,
                ),
                textInputAction: TextInputAction.search,
                onChanged: _onChanged,
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s16,
                ),
                child: _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
