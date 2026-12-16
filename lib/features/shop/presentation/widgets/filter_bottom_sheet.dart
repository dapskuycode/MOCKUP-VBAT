import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';

/// Hasil filter produk yang dipilih dari `FilterBottomSheet` (`P7` / `TB10b`).
class ProductFilterResult {
  final String category;
  final int minPrice;
  final int maxPrice;
  final String rating;
  final String tier;
  final Set<String> brands;

  const ProductFilterResult({
    this.category = 'Baterai',
    this.minPrice = 50000,
    this.maxPrice = 500000,
    this.rating = 'Semua',
    this.tier = '',
    this.brands = const {'Xiaomi'},
  });

  static const ProductFilterResult cleared = ProductFilterResult(
    category: 'Semua',
    minPrice: 0,
    maxPrice: 5000000,
    rating: 'Semua',
    tier: '',
    brands: {},
  );
}

class FilterBottomSheet extends StatefulWidget {
  final bool isSideSheet;
  final ProductFilterResult? initialFilter;
  final int Function(ProductFilterResult filter)? matchingCountBuilder;

  const FilterBottomSheet({
    super.key,
    this.isSideSheet = false,
    this.initialFilter,
    this.matchingCountBuilder,
  });

  /// Scrim resmi overlay P7 (`#0F141C` 55%, Figma `89:5462`).
  static const Color scrimColor = Color(0x8C0F141C);

  /// Menampilkan filter sebagai bottom sheet pada Phone (`P7` `89:5461`)
  /// dan sebagai side sheet pada Tablet (`TB10b`).
  static Future<ProductFilterResult?> show(
    BuildContext context, {
    ProductFilterResult? initialFilter,
    int Function(ProductFilterResult filter)? matchingCountBuilder,
  }) {
    final bool isTablet =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.compactMax;

    if (isTablet) {
      return showGeneralDialog<ProductFilterResult>(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Filter',
        barrierColor: scrimColor,
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (ctx, animation, secondaryAnimation) {
          return Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: FilterBottomSheet(
                  isSideSheet: true,
                  initialFilter: initialFilter,
                  matchingCountBuilder: matchingCountBuilder,
                ),
              ),
            ),
          );
        },
        transitionBuilder: (ctx, anim, secAnim, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
            child: child,
          );
        },
      );
    }

    return showModalBottomSheet<ProductFilterResult>(
      context: context,
      isScrollControlled: true,
      barrierColor: scrimColor,
      backgroundColor: Colors.transparent,
      builder: (context) => FilterBottomSheet(
        initialFilter: initialFilter,
        matchingCountBuilder: matchingCountBuilder,
      ),
    );
  }

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  static const List<String> _categories = [
    'Semua',
    'LCD',
    'Baterai',
    'Alat Servis',
    'Sparepart',
  ];

  static const List<String> _ratings = [
    'Semua',
    '★ 4 ke atas',
    '★ 4,5 ke atas',
  ];

  static const List<String> _tiers = [
    'Diamond',
    'Platinum',
    'Gold',
    'Silver',
  ];

  static const List<String> _brandNames = [
    'Samsung',
    'Xiaomi',
    'Oppo',
    'Vivo',
    'iPhone',
  ];

  late String _selectedCategory;
  late String _selectedRating;
  late String _selectedTier;
  late int _minPrice;
  late int _maxPrice;
  late Map<String, bool> _brands;

  late final TextEditingController _minPriceController;
  late final TextEditingController _maxPriceController;
  late final FocusNode _minPriceFocus;
  late final FocusNode _maxPriceFocus;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialFilter ?? const ProductFilterResult();
    _selectedCategory = initial.category;
    _selectedRating = initial.rating;
    _selectedTier = initial.tier;
    _minPrice = initial.minPrice;
    _maxPrice = initial.maxPrice;
    _brands = {
      for (final brand in _brandNames) brand: initial.brands.contains(brand),
    };

    _minPriceController = TextEditingController(text: _formatRp(_minPrice));
    _maxPriceController = TextEditingController(text: _formatRp(_maxPrice));
    _minPriceFocus = FocusNode()..addListener(_onMinPriceFocusChange);
    _maxPriceFocus = FocusNode()..addListener(_onMaxPriceFocusChange);
  }

  @override
  void dispose() {
    _minPriceFocus.removeListener(_onMinPriceFocusChange);
    _maxPriceFocus.removeListener(_onMaxPriceFocusChange);
    _minPriceFocus.dispose();
    _maxPriceFocus.dispose();
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  void _onMinPriceFocusChange() {
    if (_minPriceFocus.hasFocus) {
      setState(() {
        _minPriceController.text = _minPrice > 0 ? _minPrice.toString() : '';
      });
      return;
    }
    _commitPriceInputs();
  }

  void _onMaxPriceFocusChange() {
    if (_maxPriceFocus.hasFocus) {
      setState(() {
        _maxPriceController.text = _maxPrice > 0 ? _maxPrice.toString() : '';
      });
      return;
    }
    _commitPriceInputs();
  }

  void _commitPriceInputs() {
    final parsedMin = _parseDigits(_minPriceController.text) ?? _minPrice;
    final parsedMax = _parseDigits(_maxPriceController.text) ?? _maxPrice;
    setState(() {
      _minPrice = parsedMin.clamp(0, 100000000);
      _maxPrice = parsedMax.clamp(0, 100000000);
      if (_maxPrice > 0 && _minPrice > _maxPrice) {
        final swap = _minPrice;
        _minPrice = _maxPrice;
        _maxPrice = swap;
      }
      _minPriceController.text = _formatRp(_minPrice);
      _maxPriceController.text = _formatRp(_maxPrice);
    });
  }

  int? _parseDigits(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return null;
    return int.tryParse(digits);
  }

  void _resetFilters() {
    _minPriceFocus.unfocus();
    _maxPriceFocus.unfocus();
    setState(() {
      _selectedCategory = ProductFilterResult.cleared.category;
      _selectedRating = ProductFilterResult.cleared.rating;
      _selectedTier = ProductFilterResult.cleared.tier;
      _minPrice = 50000;
      _maxPrice = 5000000;
      _minPriceController.text = _formatRp(_minPrice);
      _maxPriceController.text = _formatRp(_maxPrice);
      _brands.updateAll((_, _) => false);
    });
  }

  ProductFilterResult _currentResult() {
    final activeBrands = _brands.entries
        .where((e) => e.value)
        .map((e) => e.key)
        .toSet();
    return ProductFilterResult(
      category: _selectedCategory,
      minPrice: _minPrice,
      maxPrice: _maxPrice,
      rating: _selectedRating,
      tier: _selectedTier,
      brands: activeBrands,
    );
  }

  int _estimatedResultCount(ProductFilterResult current) {
    if (widget.matchingCountBuilder != null) {
      return widget.matchingCountBuilder!(current);
    }
    int count = 12;
    if (current.category == 'Semua' &&
        current.brands.isEmpty &&
        current.tier.isEmpty &&
        current.rating == 'Semua') {
      return 48;
    }
    if (current.tier.isNotEmpty) count = (count - 3).clamp(3, 48);
    if (current.rating == '★ 4 ke atas') count = (count - 2).clamp(2, 48);
    if (current.rating == '★ 4,5 ke atas') count = (count - 4).clamp(2, 48);
    if (current.brands.length > 1) {
      count = (count + (current.brands.length - 1) * 4).clamp(2, 48);
    }
    return count;
  }

  String _formatRp(int val) {
    final str = val.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp $buffer';
  }

  TextStyle _sectionTitleStyle(SirkuitColors tokens) {
    return SirkuitTypography.labelLg(tokens.textPrimary).copyWith(
      fontWeight: FontWeight.w700,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final media = MediaQuery.of(context);
    final double bottomPad = (media.padding.bottom + 16).clamp(34.0, 64.0);
    final double maxHeight = widget.isSideSheet
        ? media.size.height
        : media.size.height * 0.88;
    final currentFilter = _currentResult();
    final int matchingCount = _estimatedResultCount(currentFilter);

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: Container(
        height: widget.isSideSheet ? media.size.height : null,
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          border: isDark
              ? (widget.isSideSheet
                    ? Border(left: BorderSide(color: tokens.borderDefault))
                    : Border(top: BorderSide(color: tokens.borderDefault)))
              : null,
          borderRadius: widget.isSideSheet
              ? const BorderRadius.horizontal(
                  left: Radius.circular(SirkuitSpacing.r24),
                )
              : const BorderRadius.vertical(
                  top: Radius.circular(SirkuitSpacing.r24),
                ),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            SirkuitSpacing.s20,
            widget.isSideSheet ? media.padding.top + SirkuitSpacing.s16 : 10,
            SirkuitSpacing.s20,
            bottomPad + media.viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!widget.isSideSheet) ...[
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.borderDefault,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
              ],
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Filter',
                    style: SirkuitTypography.titleMd(tokens.textPrimary)
                        .copyWith(fontWeight: FontWeight.w700),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: _resetFilters,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 2,
                          ),
                          child: Text(
                            'Reset',
                            style: SirkuitTypography.labelLg(tokens.textBrand),
                          ),
                        ),
                      ),
                      if (widget.isSideSheet) ...[
                        const SizedBox(width: SirkuitSpacing.s8),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            color: tokens.textSecondary,
                          ),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text('Kategori', style: _sectionTitleStyle(tokens)),
              const SizedBox(height: SirkuitSpacing.s16),
              Wrap(
                spacing: SirkuitSpacing.s8,
                runSpacing: SirkuitSpacing.s8,
                children: [
                  for (final cat in _categories)
                    SirkuitChip(
                      label: cat,
                      selected: _selectedCategory == cat,
                      onTap: () => setState(() => _selectedCategory = cat),
                    ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text('Rentang harga', style: _sectionTitleStyle(tokens)),
              const SizedBox(height: SirkuitSpacing.s16),
              Row(
                children: [
                  Expanded(
                    child: _buildPriceInputBox(
                      tokens: tokens,
                      controller: _minPriceController,
                      focusNode: _minPriceFocus,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '–',
                      style: SirkuitTypography.bodyMd(tokens.textSecondary)
                          .copyWith(fontWeight: FontWeight.w500),
                    ),
                  ),
                  Expanded(
                    child: _buildPriceInputBox(
                      tokens: tokens,
                      controller: _maxPriceController,
                      focusNode: _maxPriceFocus,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text('Rating', style: _sectionTitleStyle(tokens)),
              const SizedBox(height: SirkuitSpacing.s16),
              Wrap(
                spacing: SirkuitSpacing.s8,
                runSpacing: SirkuitSpacing.s8,
                children: [
                  for (final rating in _ratings)
                    SirkuitChip(
                      label: rating,
                      selected: _selectedRating == rating,
                      onTap: () => setState(() => _selectedRating = rating),
                    ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text('Tier toko', style: _sectionTitleStyle(tokens)),
              const SizedBox(height: SirkuitSpacing.s16),
              Wrap(
                spacing: SirkuitSpacing.s8,
                runSpacing: SirkuitSpacing.s8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final tier in _tiers) _buildTierOption(tokens, tier),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Text('Brand', style: _sectionTitleStyle(tokens)),
              const SizedBox(height: SirkuitSpacing.s16),
              Wrap(
                spacing: SirkuitSpacing.s8,
                runSpacing: SirkuitSpacing.s8,
                children: [
                  for (final entry in _brands.entries)
                    SirkuitChip(
                      label: entry.key,
                      selected: entry.value,
                      onTap: () => setState(
                        () => _brands[entry.key] = !entry.value,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: SirkuitSpacing.s16),
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: SirkuitButton(
                      label: 'Reset',
                      variant: SirkuitButtonVariant.secondary,
                      onPressed: _resetFilters,
                    ),
                  ),
                  const SizedBox(width: SirkuitSpacing.s12),
                  Expanded(
                    flex: 2,
                    child: SirkuitButton(
                      label: 'Terapkan ($matchingCount produk)',
                      onPressed: () {
                        _commitPriceInputs();
                        Navigator.pop(context, _currentResult());
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriceInputBox({
    required SirkuitColors tokens,
    required TextEditingController controller,
    required FocusNode focusNode,
  }) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(
          color: focusNode.hasFocus ? tokens.actionPrimary : tokens.borderDefault,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: TextField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: TextInputType.number,
        textInputAction: TextInputAction.done,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onSubmitted: (_) => _commitPriceInputs(),
        style: SirkuitTypography.bodyMd(tokens.textPrimary).copyWith(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          height: 1.2,
        ),
        decoration: const InputDecoration(
          isDense: true,
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }

  Widget _buildTierOption(SirkuitColors tokens, String tier) {
    final bool hasSelection = _selectedTier.isNotEmpty;
    final bool isSelected = _selectedTier == tier;

    return GestureDetector(
      onTap: () => setState(() => _selectedTier = isSelected ? '' : tier),
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 150),
        opacity: !hasSelection || isSelected ? 1.0 : 0.45,
        child: Container(
          decoration: isSelected
              ? BoxDecoration(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                  border: Border.all(color: tokens.actionPrimary, width: 1.5),
                )
              : null,
          padding: isSelected ? const EdgeInsets.all(2) : EdgeInsets.zero,
          child: SponsorTierBadge(
            rawTier: tier,
            tierLabelOverride: tier,
            iconSize: 8.8,
            fontSize: 11.0,
            padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          ),
        ),
      ),
    );
  }
}
