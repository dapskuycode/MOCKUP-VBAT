import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import '../widgets/course_widgets.dart';
import 'course_completed_page.dart';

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
  final TextEditingController _hwSearchController = TextEditingController();
  ResultsPageData? _data;
  String? _error;
  bool _loading = true, _mutating = false;
  int _page = 1, _generation = 0;
  String _hwSearchQuery = '';
  String _hwFilter = 'Semua';
  String? _selectedBrand;
  String _hwCaseCategory = 'Semua';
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
    _hwSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);
    final title = switch (widget.section) {
      'history' => 'Riwayat belajar',
      'credentials' => 'Sertifikat Saya',
      'hardware' => 'Hardware Solution',
      _ => 'Hasil belajar',
    };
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
          toolbarHeight: 56,
          shape: isDark
              ? Border(bottom: BorderSide(color: tokens.borderDefault))
              : null,
          titleSpacing: 4,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_rounded, color: tokens.textPrimary),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            title,
            style: (widget.section == 'hardware'
                    ? SirkuitTypography.titleLg(tokens.textPrimary)
                    : SirkuitTypography.titleSm(tokens.textPrimary))
                .copyWith(
                  fontSize: widget.section == 'hardware' ? 22 : null,
                  fontWeight: widget.section == 'hardware'
                      ? FontWeight.w800
                      : null,
                ),
          ),
        ),
        body: SafeArea(
          child: RefreshIndicator(
            onRefresh: _load,
            child: SirkuitAdaptiveBody(
              maxWidth: (widget.section == 'hardware' ||
                      widget.section == 'credentials')
                  ? 1120
                  : 840,
              padding: EdgeInsets.zero,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                children: [
                  if (_loading)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: SirkuitSpacing.s40,
                      ),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: tokens.actionPrimary,
                        ),
                      ),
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
                      child: SirkuitButton(
                        label: 'Muat ulang',
                        expand: false,
                        leading: const Icon(Icons.refresh_rounded, size: 18),
                        onPressed: _load,
                      ),
                    ),
                  ] else if (_data != null) ...[
                    if (widget.section == 'dashboard') ...[
                      Wrap(
                        spacing: SirkuitSpacing.s8,
                        runSpacing: SirkuitSpacing.s8,
                        children: [
                          SirkuitChip(
                            label: 'Dokumen saya',
                            selected: false,
                            onTap: () => context.push('/certificate'),
                          ),
                          SirkuitChip(
                            label: 'Riwayat nilai',
                            selected: false,
                            onTap: () => context.push('/learning-history'),
                          ),
                          SirkuitChip(
                            label: 'Hardware Solution',
                            selected: false,
                            onTap: () => context.push('/hardware-solution'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_data!.items.isEmpty)
                      const SirkuitStateView(
                        icon: SirkuitIconName.ebook,
                        hue: SirkuitIconHue.blue,
                        title: 'Belum ada data',
                        description: 'Belum ada data untuk akun ini.',
                      ),
                    if (widget.section == 'hardware' && _data!.items.isNotEmpty)
                      ..._buildHardwareSection(tokens, isDark, _data!.items)
                    else
                      for (final item in _data!.items)
                        if (widget.section == 'credentials')
                          Padding(
                            padding: const EdgeInsets.only(
                              bottom: SirkuitSpacing.s20,
                            ),
                            child: _credential(item, tokens, isDark),
                          )
                        else
                          Container(
                            margin: const EdgeInsets.only(bottom: 14),
                            padding: const EdgeInsets.all(SirkuitSpacing.s16),
                            decoration: BoxDecoration(
                              color: tokens.bgSurface,
                              borderRadius: BorderRadius.circular(
                                SirkuitSpacing.r16,
                              ),
                              border: isDark
                                  ? Border.all(color: tokens.borderDefault)
                                  : null,
                            ),
                            child: widget.section == 'history'
                                ? _history(item, tokens)
                                : _course(item, tokens),
                          ),
                    if (widget.section == 'credentials' &&
                        _data!.items.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(
                          bottom: SirkuitSpacing.s12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Sertifikat dan KTA tetap valid walaupun langganan materi berakhir.',
                              style: SirkuitTypography.bodySm(
                                tokens.textSecondary,
                              ),
                            ),
                            const SizedBox(height: SirkuitSpacing.s4),
                            Text(
                              'Sertifikat kelulusan berbeda dari KTA membership. Daftar hanya memuat dokumen yang tercatat pada akun Anda.',
                              style: SirkuitTypography.bodySm(
                                tokens.textTertiary,
                              ),
                            ),
                          ],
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
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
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
        ),
      ),
    );
  }

  List<Widget> _buildHardwareSection(
    SirkuitColors tokens,
    bool isDark,
    List<Map<String, dynamic>> items,
  ) {
    final String query = _hwSearchQuery.trim().toLowerCase();
    final String? activeBrand = _selectedBrand?.toLowerCase();
    final String activeCategory = _hwCaseCategory.toLowerCase();
    final unlockedTitles = <String>[];
    final lockedTitles = <String>[];
    for (final item in items) {
      final courseTitle = (item['course'] as Map)['title'] as String;
      final hw = item['hardware'] as Map;
      if (hw['has_access'] == true) {
        unlockedTitles.add(courseTitle);
      } else {
        lockedTitles.add(courseTitle);
      }
    }

    final String bannerText;
    if (unlockedTitles.isNotEmpty && lockedTitles.isNotEmpty) {
      bannerText =
          'Terbuka untuk ${unlockedTitles.join(', ')}. ${lockedTitles.join(', ')} masih terkunci.';
    } else if (unlockedTitles.isNotEmpty) {
      bannerText =
          'Terbuka karena syarat kelas ${unlockedTitles.join(', ')} selesai 100%.';
    } else {
      bannerText =
          'Hardware Solution terbuka setelah kelas selesai 100% dan langganan aktif.';
    }

    final filteredItems = items
        .where((item) {
          final hasHs = (item['hardware'] as Map)['has_access'] == true;
          if (_hwFilter == 'Terbuka' && !hasHs) return false;
          if (_hwFilter == 'Terkunci' && hasHs) return false;
          final courseTitle = ((item['course'] as Map)['title'] as String)
              .toLowerCase();
          final hsCourses = ((item['hardware'] as Map)['courses'] as List)
              .cast<Map>();
          if (activeBrand != null) {
            final brandMatch =
                courseTitle.contains(activeBrand) ||
                (activeBrand == 'apple' && courseTitle.contains('iphone')) ||
                hsCourses.any(
                  (hc) =>
                      (hc['title']?.toString().toLowerCase() ?? '').contains(
                        activeBrand,
                      ) ||
                      (hc['description']?.toString().toLowerCase() ?? '')
                          .contains(activeBrand),
                );
            if (!brandMatch) return false;
          }
          if (query.isEmpty) return true;
          return courseTitle.contains(query) ||
              hsCourses.any(
                (hc) =>
                    (hc['title']?.toString().toLowerCase() ?? '').contains(
                      query,
                    ) ||
                    (hc['description']?.toString().toLowerCase() ?? '')
                        .contains(query),
              );
        })
        .toList(growable: false);

    final hsEntries = <({Map hsCourse, String parentTitle})>[];
    if (_hwFilter != 'Terkunci') {
      for (final item in filteredItems) {
        final parentTitle = (item['course'] as Map)['title'] as String;
        final hw = item['hardware'] as Map;
        if (hw['has_access'] != true) continue;
        for (final hc in (hw['courses'] as List).cast<Map>()) {
          final hcTitle = hc['title']?.toString().toLowerCase() ?? '';
          final hcDesc = hc['description']?.toString().toLowerCase() ?? '';
          final matchesBrand =
              activeBrand == null ||
              hcTitle.contains(activeBrand) ||
              hcDesc.contains(activeBrand) ||
              (activeBrand == 'apple' &&
                  (hcTitle.contains('iphone') ||
                      hcDesc.contains('iphone') ||
                      parentTitle.toLowerCase().contains('iphone')));
          final matchesQuery =
              query.isEmpty ||
              hcTitle.contains(query) ||
              hcDesc.contains(query) ||
              parentTitle.toLowerCase().contains(query);
          final matchesCategory =
              activeCategory == 'semua' ||
              hcTitle.contains(activeCategory) ||
              hcDesc.contains(activeCategory);
          if (matchesBrand && matchesQuery && matchesCategory) {
            hsEntries.add((hsCourse: hc, parentTitle: parentTitle));
          }
        }
      }
    }

    const brands = [
      (label: 'Apple', asset: 'assets/images/brand_apple.png'),
      (label: 'Samsung', asset: 'assets/images/brand_samsung.png'),
      (label: 'Oppo', asset: 'assets/images/brand_oppo.png'),
      (label: 'Xiaomi', asset: 'assets/images/brand_xiaomi.png'),
      (label: 'Vivo', asset: 'assets/images/brand_vivo.png'),
    ];
    const caseCategories = [
      'Semua',
      'Mati total',
      'Bootloop',
      'Sinyal',
      'Charging',
      'LCD & touch',
      'Audio',
    ];

    final bool isSplit =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax;

    final leftControls = <Widget>[
      // Search bar (Figma 134:6410 dengan borderInput)
      Container(
        constraints: const BoxConstraints(minHeight: 46),
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          border: Border.all(color: tokens.borderInput),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Row(
          children: [
            const SirkuitIcon(SirkuitIconName.search, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _hwSearchController,
                onChanged: (v) => setState(() => _hwSearchQuery = v),
                style: SirkuitTypography.bodyMd(tokens.textPrimary),
                decoration: InputDecoration(
                  isDense: true,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  hintText: 'Cari kasus atau model HP',
                  hintStyle: SirkuitTypography.bodyMd(tokens.textTertiary),
                  contentPadding: const EdgeInsets.symmetric(vertical: 11),
                ),
              ),
            ),
            if (_hwSearchQuery.isNotEmpty)
              IconButton(
                icon: Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: tokens.textTertiary,
                ),
                onPressed: () {
                  _hwSearchController.clear();
                  setState(() => _hwSearchQuery = '');
                },
              ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      // Pilih brand HP (Figma 134:6418)
      Text(
        'Pilih brand HP',
        style: SirkuitTypography.titleSm(tokens.textPrimary).copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 12),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (int i = 0; i < brands.length; i++) ...[
              if (i > 0) const SizedBox(width: 14),
              Builder(
                builder: (_) {
                  final b = brands[i];
                  final bool isSelected = _selectedBrand == b.label;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _selectedBrand = isSelected ? null : b.label;
                    }),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isSelected
                                  ? tokens.actionPrimary
                                  : tokens.borderDefault,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          padding: const EdgeInsets.all(10),
                          child: Image.asset(
                            b.asset,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const SirkuitIcon(
                              SirkuitIconName.phone,
                              size: 26,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          b.label,
                          style: SirkuitTypography.labelSm(
                            isSelected ? tokens.textBrand : tokens.textSecondary,
                          ).copyWith(
                            fontSize: 11,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 16),
      // Kategori kasus (Figma 134:6441)
      Text(
        'Kategori kasus',
        style: SirkuitTypography.titleSm(tokens.textPrimary).copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final cat in caseCategories)
            Material(
              color: _hwCaseCategory == cat
                  ? tokens.bgBrandSubtle
                  : tokens.bgSurface,
              borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
              child: InkWell(
                onTap: () => setState(() => _hwCaseCategory = cat),
                borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                    border: _hwCaseCategory == cat
                        ? null
                        : Border.all(color: tokens.borderDefault),
                  ),
                  child: Text(
                    cat,
                    style: SirkuitTypography.labelMd(
                      _hwCaseCategory == cat
                          ? tokens.textBrand
                          : tokens.textSecondary,
                    ).copyWith(
                      fontSize: 12,
                      fontWeight: _hwCaseCategory == cat
                          ? FontWeight.w700
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: SirkuitSpacing.s16),
      Container(
        padding: const EdgeInsets.all(SirkuitSpacing.s12),
        decoration: BoxDecoration(
          color: tokens.bgBrandSubtle,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        ),
        child: Row(
          children: [
            const SirkuitIcon(SirkuitIconName.chip, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                bannerText,
                style: SirkuitTypography.bodySm(tokens.textPrimary),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: SirkuitSpacing.s12),
      Wrap(
        spacing: SirkuitSpacing.s8,
        runSpacing: SirkuitSpacing.s8,
        children: [
          for (final label in const ['Semua', 'Terbuka', 'Terkunci'])
            SirkuitChip(
              label: label,
              selected: _hwFilter == label,
              onTap: () => setState(() => _hwFilter = label),
            ),
        ],
      ),
      const SizedBox(height: SirkuitSpacing.s16),
    ];

    final rightResults = <Widget>[
      Text(
        _selectedBrand != null
            ? '$_selectedBrand · ${hsEntries.length} kasus'
            : 'Daftar kasus · ${hsEntries.length} kasus',
        style: SirkuitTypography.titleSm(tokens.textPrimary).copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      const SizedBox(height: 10),
      if (hsEntries.isNotEmpty) ...[
        Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(14),
            border: isDark ? Border.all(color: tokens.borderDefault) : null,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (int i = 0; i < hsEntries.length; i++) ...[
                InkWell(
                  onTap: () =>
                      context.push('/courses/${hsEntries[i].hsCourse['id']}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          // The server sends only the id and title here.
                          child: const SizedBox.square(
                            dimension: 56,
                            child: CourseThumbnail(url: ''),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hsEntries[i].hsCourse['title'] as String,
                                style: SirkuitTypography.labelLg(
                                  tokens.textPrimary,
                                ).copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                (hsEntries[i]
                                            .hsCourse['description']
                                            ?.toString()
                                            .trim()
                                            .isNotEmpty ??
                                        false)
                                    ? hsEntries[i].hsCourse['description']
                                          .toString()
                                    : 'Hardware Solution · ${hsEntries[i].parentTitle}',
                                style: SirkuitTypography.bodySm(
                                  tokens.textTertiary,
                                ).copyWith(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '›',
                          style: SirkuitTypography.titleSm(
                            tokens.textTertiary,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                if (i < hsEntries.length - 1)
                  Divider(height: 1, color: tokens.borderDefault),
              ],
            ],
          ),
        ),
        const SizedBox(height: SirkuitSpacing.s16),
      ],
      if (filteredItems.isEmpty && hsEntries.isEmpty)
        const SirkuitStateView(
          icon: SirkuitIconName.search,
          hue: SirkuitIconHue.blue,
          title: 'Tidak ditemukan',
          description: 'Coba ubah kata kunci pencarian atau filter status.',
        )
      else
        for (final item in filteredItems)
          GestureDetector(
            onTap: (item['hardware'] as Map)['has_access'] == true
                ? null
                : () {
                    final course = item['course'] as Map;
                    final progress = item['progress'] as Map;
                    final num pctNum = (progress['percent'] as num?) ?? 0;
                    final String title =
                        (course['title'] ?? 'Kelas').toString();
                    // A finished class can still be locked: premium is off.
                    final bool needsPremium =
                        (item['hardware'] as Map)['reason'] ==
                            'premium_required' ||
                        (progress['completed'] == true &&
                            !SessionManager.isPremium.value);
                    HardwareLockedSheet.show(
                      context,
                      prerequisiteTitle: title,
                      description: needsPremium
                          ? '$title sudah selesai. Aktifkan premium untuk membuka kasus Hardware Solution terkait.'
                          : 'Selesaikan semua materi $title untuk membuka kasus Hardware Solution terkait.',
                      progressLabel: '${pctNum.toStringAsFixed(0)}%',
                      progressRatio: (pctNum.toDouble() / 100).clamp(0.0, 1.0),
                      ctaLabel: needsPremium
                          ? 'Beli atau perpanjang premium'
                          : 'Lanjutkan $title',
                      onCta: () => context.push(
                        needsPremium
                            ? '/subscription'
                            : '/courses/${course['id']}',
                      ),
                    );
                  },
            child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                border: isDark ? Border.all(color: tokens.borderDefault) : null,
              ),
              child: _course(item, tokens, includeHardwareItems: false),
            ),
          ),
    ];

    if (isSplit) {
      return [
        SirkuitSplitLayout(
          primaryFlex: 4,
          secondaryFlex: 6,
          spacing: SirkuitSpacing.s24,
          primary: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: leftControls,
          ),
          secondary: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: rightResults,
          ),
        ),
      ];
    }
    return [...leftControls, ...rightResults];
  }

  Widget _course(
    Map<String, dynamic> item,
    SirkuitColors tokens, {
    bool includeHardwareItems = true,
  }) {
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
                    : () => _action(() async {
                        final certificate = await _repository.issue(
                          c['id'] as int,
                        );
                        if (!mounted) return;
                        context.push(
                          '/course-completed',
                          extra: {
                            'certificate': certificate,
                            'courseId': c['id'],
                            'hardwareUnlocked': hasHs,
                          },
                        );
                      }),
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
        if (includeHardwareItems && widget.section == 'hardware' && hasHs) ...[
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

  Widget _history(Map<String, dynamic> item, SirkuitColors tokens) {
    final bool pending = item['grade_status'] == 'pending_review';
    final bool passed = item['passed'] == true;
    final Color pillBorder = pending
        ? tokens.actionPrimary
        : passed
        ? tokens.statusSuccess
        : tokens.statusDanger;
    final Color pillFg = pending
        ? tokens.textBrand
        : passed
        ? tokens.textSuccess
        : tokens.textDanger;
    final IconData pillIcon = pending
        ? Icons.rate_review_rounded
        : passed
        ? Icons.check_circle_rounded
        : Icons.cancel_rounded;
    final String pillLabel = pending
        ? 'Menunggu penilaian'
        : passed
        ? 'Lulus'
        : 'Belum lulus';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item['title'] as String,
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
        const SizedBox(height: SirkuitSpacing.s8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
            border: Border.all(color: pillBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(pillIcon, size: 16, color: pillFg),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  pillLabel,
                  style: SirkuitTypography.labelMd(pillFg),
                ),
              ),
            ],
          ),
        ),
        if (item['score'] != null) ...[
          const SizedBox(height: SirkuitSpacing.s8),
          Text(
            'Nilai: ${(item['score'] as num).toStringAsFixed(2)}/100',
            style: SirkuitTypography.bodyMd(tokens.textSecondary),
          ),
        ] else if (!pending) ...[
          const SizedBox(height: SirkuitSpacing.s8),
          Text(
            'Attempt tidak dinilai',
            style: SirkuitTypography.bodyMd(tokens.textSecondary),
          ),
        ],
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
  }

  Future<void> _copyText(String value, String message) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _credential(
    Map<String, dynamic> item,
    SirkuitColors tokens,
    bool isDark,
  ) {
    final bool isValid = item['is_valid'] == true;
    final bool isPublic = item['is_public'] == true;
    final bool hasDoc = item['has_document'] == true;
    final String? verificationUrl = item['verification_url'] as String?;
    final String title = item['title'] as String;
    final String number = item['number'] as String;
    final String learnerName = item['learner_name'] as String;
    final String issuedLabel = formatIssuedDate(
      DateTime.parse(item['issued_at'] as String),
    );
    final String docHeading = item['type'] == 'course_completion'
        ? 'SERTIFIKAT KOMPETENSI'
        : item['type'] == 'kta'
        ? 'KARTU TANDA ANGGOTA'
        : 'DOKUMEN TERCATAT';
    final bool compactStacked = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    final Widget openPdfBtn = SirkuitButton(
      label: 'Buka dokumen PDF',
      leading: const Icon(Icons.picture_as_pdf_outlined, size: 18),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CredentialDocumentPage(
            id: item['id'] as int,
            title: title,
            repository: _repository,
          ),
        ),
      ),
    );
    final Widget copyNumBtn = SirkuitButton(
      label: isPublic && verificationUrl != null ? 'Salin tautan' : 'Salin nomor',
      variant: SirkuitButtonVariant.secondary,
      leading: const Icon(Icons.copy_rounded, size: 18),
      onPressed: () => _copyText(
        isPublic && verificationUrl != null ? verificationUrl : number,
        isPublic && verificationUrl != null
            ? 'Tautan verifikasi disalin.'
            : 'Nomor dokumen disalin.',
      ),
    );

    final bool isSplit =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax;
    final double singleColCertMaxW =
        MediaQuery.sizeOf(context).height < 700 ? 390 : 560;
    final String competencySummary =
        (item['competency_summary'] as String?)?.trim().isNotEmpty == true
        ? item['competency_summary'] as String
        : 'Materi pelatihan dan uji kompetensi VBAT Ponsel telah diselesaikan sesuai standar kurikulum resmi.';
    final String documentHash =
        (item['document_hash'] as String?)?.trim().isNotEmpty == true
        ? item['document_hash'] as String
        : 'Tercatat terenkripsi · ID #${item['id']}';

    final Widget certCard = CertificateA4PreviewCard(
      learnerName: learnerName,
      courseTitle: title,
      certificateNumber: number,
      competencySummary: competencySummary,
      issuedPlaceDate:
          issuedLabel.isEmpty ? 'Jakarta' : 'Jakarta, $issuedLabel',
      issuedTimestamp:
          issuedLabel.isEmpty ? 'Dokumen tercatat resmi' : issuedLabel,
      signedAtStamp: issuedLabel.isEmpty
          ? 'Ditandatangani secara elektronik'
          : 'Ditandatangani secara elektronik · $issuedLabel',
      documentHash: documentHash,
      verificationUrl:
          isPublic && verificationUrl != null ? verificationUrl : null,
      onTapVerificationUrl:
          isPublic && verificationUrl != null
          ? () => _copyText(
              verificationUrl,
              'Tautan verifikasi disalin.',
            )
          : null,
    );

    final Widget previewCard = item['type'] == 'course_completion'
        ? (isSplit
            ? certCard
            : Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: singleColCertMaxW),
                  child: certCard,
                ),
              ))
        : Container(
            width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x240F1729),
                blurRadius: 18,
                offset: Offset(0, 6),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 5,
                child: Container(color: const Color(0xFF173373)),
              ),
              Positioned(
                left: 6.5,
                top: 0,
                bottom: 0,
                width: 1,
                child: Container(color: const Color(0xFFB88A33)),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: const Color(0xFFD9D1BD),
                        width: 0.8,
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 18, 20, 16),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Image.asset(
                          'assets/images/vbat_logo_simple.png',
                          height: 20,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Text(
                            'VBAT PONSEL',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF173373),
                            ),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SirkuitIcon(
                              item['type'] == 'kta'
                                  ? SirkuitIconName.kta
                                  : SirkuitIconName.seal,
                              size: 18,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item['type'] == 'kta'
                                  ? 'KTA Resmi'
                                  : 'Resmi VBAT',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF173373),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      docHeading,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.0,
                        color: Color(0xFF173373),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 4,
                      children: [
                        const Text(
                          'Nomor',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF636E80),
                          ),
                        ),
                        SelectableText(
                          number,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0F1729),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Diberikan kepada',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFF636E80),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      learnerName,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'PlayfairDisplay',
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F1729),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 120,
                      height: 1,
                      color: const Color(0xFFB88A33),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item['type'] == 'course_completion'
                          ? 'atas keberhasilannya menyelesaikan kelas'
                          : 'keanggotaan resmi terverifikasi',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFF636E80),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF173373),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      height: 1,
                      width: double.infinity,
                      color: const Color(0xFFD9D1BD),
                    ),
                    const SizedBox(height: 8),
                    if (isPublic && verificationUrl != null)
                      Row(
                        children: [
                          QrImageView(
                            data: verificationUrl,
                            size: 56,
                            padding: EdgeInsets.zero,
                            backgroundColor: Colors.white,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'VERIFIKASI KEASLIAN',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                    color: Color(0xFF173373),
                                  ),
                                ),
                                if (issuedLabel.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Terbit: $issuedLabel',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      color: Color(0xFF636E80),
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 2),
                                Text(
                                  verificationUrl,
                                  style: const TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF1C4FD9),
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    else
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              issuedLabel.isEmpty
                                  ? 'Dokumen tercatat resmi'
                                  : 'Terbit: $issuedLabel',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xFF636E80),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            isValid ? 'Valid' : 'Dicabut',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: isValid
                                  ? const Color(0xFF047857)
                                  : const Color(0xFFB91C1C),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        );

    final Widget detailsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Status tanda tangan (Figma 153:15649 / 150:6263)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
            border: Border.all(color: tokens.borderDefault),
            boxShadow: SirkuitShadows.card(isDark),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (item['type'] == 'kta')
                const SirkuitIcon(SirkuitIconName.kta, size: 28)
              else if (isValid)
                const SirkuitIcon(SirkuitIconName.shieldCheck, size: 28)
              else
                Icon(
                  Icons.gpp_bad_rounded,
                  size: 28,
                  color: tokens.textDanger,
                ),
              const SizedBox(width: SirkuitSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: SirkuitSpacing.s8,
                      runSpacing: SirkuitSpacing.s4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          isValid
                              ? 'Sertifikat valid · tercatat resmi'
                              : 'Status: dicabut/tidak berlaku',
                          style: SirkuitTypography.labelLg(
                            isValid ? tokens.textSuccess : tokens.textDanger,
                          ),
                        ),
                        SirkuitStatusPill(
                          status: isValid
                              ? SirkuitStatusKind.success
                              : SirkuitStatusKind.failed,
                          customLabel: isValid ? 'Lulus' : 'Dicabut',
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      issuedLabel.isEmpty
                          ? (isValid
                              ? 'Status: valid · $title'
                              : 'Status: dicabut/tidak berlaku · $title')
                          : '${isValid ? 'Status: valid' : 'Status: dicabut/tidak berlaku'} · $issuedLabel',
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                    if (item['revoke_reason'] != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        item['revoke_reason'] as String,
                        style: SirkuitTypography.bodySm(tokens.textDanger),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: SirkuitSpacing.s16),
        if (hasDoc)
          compactStacked
              ? Column(
                  children: [
                    openPdfBtn,
                    const SizedBox(height: SirkuitSpacing.s12),
                    copyNumBtn,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: openPdfBtn),
                    const SizedBox(width: SirkuitSpacing.s12),
                    Expanded(child: copyNumBtn),
                  ],
                )
        else
          copyNumBtn,
        if (isPublic && verificationUrl != null) ...[
          const SizedBox(height: SirkuitSpacing.s16),
          Material(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            child: InkWell(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              onTap: () => _copyText(
                verificationUrl,
                'Tautan verifikasi disalin.',
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: SirkuitSpacing.s16,
                  vertical: SirkuitSpacing.s12,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  border: Border.all(color: tokens.borderDefault),
                ),
                child: Row(
                  children: [
                    Icon(Icons.link_rounded, size: 20, color: tokens.textBrand),
                    const SizedBox(width: SirkuitSpacing.s8),
                    Expanded(
                      child: Text(
                        verificationUrl,
                        style: SirkuitTypography.bodyMd(tokens.textPrimary),
                      ),
                    ),
                    const SizedBox(width: SirkuitSpacing.s8),
                    Text(
                      'Salin',
                      style: SirkuitTypography.labelMd(tokens.textBrand),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (item['type'] == 'course_completion') ...[
          const SizedBox(height: SirkuitSpacing.s16),
          Material(
            color: tokens.bgSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
              side: isDark
                  ? BorderSide(color: tokens.borderDefault)
                  : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: SirkuitSpacing.s16,
                vertical: SirkuitSpacing.s4,
              ),
              title: Text(
                'Izinkan verifikasi publik',
                style: SirkuitTypography.bodyMd(tokens.textPrimary),
              ),
              subtitle: Text(
                'Orang lain bisa cek keaslian lewat tautan/QR',
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
              activeThumbColor: tokens.actionPrimary,
              value: isPublic,
              onChanged: _mutating
                  ? null
                  : (v) => _action(
                      () => _repository.visibility(item['id'] as int, v),
                    ),
            ),
          ),
        ],
      ],
    );

    if (isSplit) {
      return SirkuitSplitLayout(
        primaryFlex: 6,
        secondaryFlex: 4,
        spacing: SirkuitSpacing.s24,
        primary: previewCard,
        secondary: detailsColumn,
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        previewCard,
        const SizedBox(height: SirkuitSpacing.s16),
        detailsColumn,
      ],
    );
  }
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
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    return Scaffold(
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
          widget.title,
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
      ),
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
}
