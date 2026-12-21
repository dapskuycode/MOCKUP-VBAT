import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/popular_searches.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/core/widgets/vbat_navigation.dart';
import 'package:vbat_ponsel/features/belajar/presentation/widgets/course_widgets.dart';

enum _SearchGroup { kelas, materi, ebook }

class _LearningSearchItem {
  final String title;
  final String meta;
  final String category;
  final String image;
  final _SearchGroup group;
  final bool isLocked;
  final String route;

  const _LearningSearchItem({
    required this.title,
    required this.meta,
    required this.category,
    required this.image,
    required this.group,
    required this.isLocked,
    required this.route,
  });

  static bool _locked(Map course) =>
      course['is_free_class'] != true &&
      !SessionManager.canAccessCourse('${course['type']}');

  factory _LearningSearchItem.course(Map course) => _LearningSearchItem(
    title: '${course['title']}',
    meta: 'Kelas',
    category: courseCategory(course['type']),
    image: resolveMediaUrl(course['thumbnail_path']),
    group: _SearchGroup.kelas,
    isLocked: _locked(course),
    route: '/courses/${course['id']}',
  );

  factory _LearningSearchItem.material(Map material) {
    final course = material['lesson']['course'] as Map;
    final locked = _locked(course);
    final seconds = int.tryParse('${material['duration_seconds']}') ?? 0;
    return _LearningSearchItem(
      title: '${material['title']}',
      meta: [
        course['title'],
        if (seconds > 0) '${(seconds / 60).ceil()} mnt',
      ].join(' · '),
      category: courseCategory(course['type']),
      image: resolveMediaUrl(material['thumbnail_path']),
      group: material['material_type'] == 'pdf_document'
          ? _SearchGroup.ebook
          : _SearchGroup.materi,
      isLocked: locked,
      // The class page opens any kind of material and explains what is locked.
      route: locked
          ? '/courses/${course['id']}'
          : '/courses/${course['id']}?materialId=${material['id']}',
    );
  }
}

/// Halaman `02j Belajar · hasil cari materi · Compact` (Figma `134:6508`).
class LearningSearchPage extends StatefulWidget {
  final String initialQuery;
  final ApiClient? apiClient;

  const LearningSearchPage({
    super.key,
    this.initialQuery = '',
    this.apiClient,
  });

  @override
  State<LearningSearchPage> createState() => _LearningSearchPageState();
}

class _LearningSearchPageState extends State<LearningSearchPage> {
  late final ApiClient _api = widget.apiClient ?? ApiClient(dio: Dio());
  late final TextEditingController _searchController;
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _debounce;
  int _request = 0;
  String _query = '';
  String? _category;
  bool _loading = false;
  bool _failed = false;
  List<_LearningSearchItem> _items = const [];
  List<String> _popularQueries = const [];

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery.trim();
    _searchController = TextEditingController(text: widget.initialQuery);
    _searchFocusNode.addListener(_handleFocusChange);
    _loadPopular();
    if (_query.isNotEmpty) _search();
  }

  void _handleFocusChange() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchFocusNode.removeListener(_handleFocusChange);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadPopular() async {
    final popular = await fetchPopularSearches(_api);
    if (mounted) setState(() => _popularQueries = popular);
  }

  void _onChanged(String value) {
    final query = value.trim();
    if (query == _query) return;
    _debounce?.cancel();
    // Anything still on its way belongs to the older text.
    _request++;
    setState(() {
      _query = query;
      _category = null;
      _items = const [];
      _loading = query.isNotEmpty;
      _failed = false;
    });
    if (query.isNotEmpty) {
      _debounce = Timer(const Duration(milliseconds: 300), _search);
    }
  }

  Future<void> _search() async {
    final request = ++_request;
    setState(() {
      _loading = true;
      _failed = false;
    });
    List<_LearningSearchItem>? items;
    try {
      final params = {'search': _query, 'per_page': 50};
      final [courses, materials] = await Future.wait([
        _api.get('/courses', queryParameters: params),
        _api.get('/learning-materials', queryParameters: params),
      ]);
      items = [
        for (final course in (courses.data['data'] as List).whereType<Map>())
          _LearningSearchItem.course(course),
        for (final material
            in (materials.data['data'] as List).whereType<Map>())
          if (material['lesson'] case {'course': Map _})
            _LearningSearchItem.material(material),
      ];
    } catch (_) {}
    if (!mounted || request != _request) return;
    setState(() {
      _items = items ?? const [];
      _failed = items == null;
      _loading = false;
    });
  }

  void _applyQuery(String value) {
    _searchController.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
    _onChanged(value);
  }

  List<Widget> _buildResults(SirkuitColors tokens, bool largeText) {
    if (_query.isEmpty) {
      return [
        if (_popularQueries.isEmpty)
          const SirkuitStateView(
            icon: SirkuitIconName.search,
            title: 'Cari materi belajar',
            description: 'Ketik nama kelas atau materi yang ingin dipelajari.',
          )
        else
          _buildQuickSuggestions(tokens),
      ];
    }
    if (_loading) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    if (_failed) return [SirkuitStatePresets.serverError(onRetry: _search)];
    if (_items.isEmpty) {
      return [
        SirkuitStateView(
          icon: SirkuitIconName.search,
          title: 'Materi tidak ditemukan',
          description:
              'Tidak ada hasil untuk "$_query". Coba kata kunci lain.',
          actionLabel: 'Reset pencarian',
          onAction: () => _applyQuery(''),
          padding: const EdgeInsets.symmetric(vertical: 28),
        ),
      ];
    }
    final categories = {for (final item in _items) item.category};
    final visible = _items
        .where((i) => _category == null || i.category == _category)
        .toList();
    return [
      if (categories.length > 1) ...[
        _buildFilterRow(tokens, categories),
        const SizedBox(height: 16),
      ],
      for (final (group, title) in const [
        (_SearchGroup.kelas, 'Kelas'),
        (_SearchGroup.materi, 'Materi'),
        (_SearchGroup.ebook, 'E-book'),
      ])
        if (visible.any((i) => i.group == group)) ...[
          _buildGroupSection(
            title: title,
            items: visible.where((i) => i.group == group).toList(),
            tokens: tokens,
            largeText: largeText,
          ),
          const SizedBox(height: 16),
        ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final double screenWidth = MediaQuery.sizeOf(context).width;
    final bool isCompact = !SirkuitBreakpoints.useNavRail(screenWidth);
    final bool largeText = MediaQuery.textScalerOf(context).scale(1) > 1.35;

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      bottomNavigationBar: isCompact
          ? VbatBottomNav(
              activeLogicalIndex: 2,
              tokens: tokens,
              onSelectLogicalIndex: (index) {
                SessionManager.currentTabIndex.value = index;
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  context.go('/main');
                }
              },
            )
          : null,
      body: Column(
        children: [
          _buildHeader(context, tokens),
          Expanded(
            child: SirkuitAdaptiveBody(
              maxWidth: 960,
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  isCompact ? 16 : 24,
                  14,
                  isCompact ? 16 : 24,
                  28,
                ),
                children: _buildResults(tokens, largeText),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, SirkuitColors tokens) {
    final bool isFocused = _searchFocusNode.hasFocus;
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: Border(bottom: BorderSide(color: tokens.borderDefault)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Kembali',
                    child: InkWell(
                      onTap: () {
                        if (Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        } else {
                          context.go('/main');
                        }
                      },
                      borderRadius: BorderRadius.circular(22),
                      child: SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 22,
                          color: tokens.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      'Cari materi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleLg(tokens.textPrimary)
                          .copyWith(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.3,
                          ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Container(
                constraints: const BoxConstraints(minHeight: 46),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                  border: Border.all(
                    color: isFocused
                        ? tokens.actionPrimary
                        : tokens.borderInput,
                    width: isFocused ? 2 : 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    const SirkuitIcon(SirkuitIconName.search, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        focusNode: _searchFocusNode,
                        autofocus: widget.initialQuery.isEmpty,
                        textInputAction: TextInputAction.search,
                        onChanged: _onChanged,
                        inputFormatters: [
                          // The server accepts no longer search text.
                          LengthLimitingTextInputFormatter(100),
                        ],
                        style: SirkuitTypography.bodyMd(
                          tokens.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w600),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 11,
                          ),
                          hintText: 'Cari materi di semua kelas',
                          hintStyle: SirkuitTypography.bodyMd(
                            tokens.textTertiary,
                          ),
                        ),
                      ),
                    ),
                    if (_searchController.text.isNotEmpty)
                      Semantics(
                        button: true,
                        label: 'Hapus pencarian',
                        child: InkWell(
                          onTap: () => _applyQuery(''),
                          borderRadius: BorderRadius.circular(16),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: tokens.textSecondary,
                            ),
                          ),
                        ),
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

  Widget _buildQuickSuggestions(SirkuitColors tokens) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Pencarian populer',
          style: SirkuitTypography.labelSm(tokens.textSecondary),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _popularQueries.map((keyword) {
            return InkWell(
              onTap: () => _applyQuery(keyword),
              borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.rFull),
                  border: Border.all(color: tokens.borderDefault),
                ),
                child: Text(
                  keyword,
                  style: SirkuitTypography.labelSm(
                    tokens.textSecondary,
                  ).copyWith(fontWeight: FontWeight.w600),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildFilterRow(SirkuitColors tokens, Set<String> categories) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        spacing: 8,
        children: [
          for (final category in [null, ...categories])
            _buildFilterChip(
              label:
                  '${category ?? 'Semua'} ${_items.where((i) => category == null || i.category == category).length}',
              active: _category == category,
              tokens: tokens,
              onTap: () => setState(() => _category = category),
            ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool active,
    required SirkuitColors tokens,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? tokens.bgBrandSubtle : tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
          border: active
              ? Border.all(color: tokens.actionPrimary.withValues(alpha: 0.25))
              : Border.all(color: tokens.borderDefault),
        ),
        child: Text(
          label,
          style: SirkuitTypography.labelSm(
            active ? tokens.textBrand : tokens.textSecondary,
          ).copyWith(fontWeight: active ? FontWeight.w700 : FontWeight.w600),
        ),
      ),
    );
  }

  Widget _buildGroupSection({
    required String title,
    required List<_LearningSearchItem> items,
    required SirkuitColors tokens,
    required bool largeText,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: SirkuitTypography.titleSm(
                  tokens.textPrimary,
                ).copyWith(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              '${items.length} hasil',
              style: SirkuitTypography.bodySm(tokens.textTertiary),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: tokens.borderDefault),
          ),
          child: Column(
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0) Divider(height: 1, color: tokens.borderDefault),
                _buildResultRow(
                  item: items[i],
                  tokens: tokens,
                  largeText: largeText,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResultRow({
    required _LearningSearchItem item,
    required SirkuitColors tokens,
    required bool largeText,
  }) {
    return InkWell(
      onTap: () => context.push(item.route),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
              child: SizedBox(
                width: 64,
                height: 40,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CourseThumbnail(url: item.image),
                    if (item.isLocked)
                      Container(
                        color: const Color(0x8C050812),
                        alignment: Alignment.center,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: Color(0xFFFFFFFF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.lock_rounded,
                            size: 13,
                            color: Color(0xFF0F1729),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: largeText ? 3 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: SirkuitTypography.titleSm(
                      tokens.textPrimary,
                    ).copyWith(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (item.isLocked)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0F1729),
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r4,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.lock_rounded,
                                size: 11,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Terkunci',
                                style: SirkuitTypography.labelSm(Colors.white)
                                    .copyWith(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                            ],
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tokens.bgBrandSubtle,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r4,
                            ),
                          ),
                          child: Text(
                            item.category,
                            style:
                                SirkuitTypography.labelSm(
                                  tokens.textBrand,
                                ).copyWith(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      Text(
                        item.meta,
                        style: SirkuitTypography.bodySm(
                          tokens.textTertiary,
                        ).copyWith(fontSize: 11),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right_rounded,
              size: 18,
              color: tokens.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
