import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';

class FilterBottomSheet extends StatefulWidget {
  final bool isSideSheet;

  const FilterBottomSheet({super.key, this.isSideSheet = false});

  /// Menampilkan filter sebagai bottom sheet pada Phone (`P7`)
  /// dan sebagai side sheet pada Tablet (`TB10b`).
  static void show(BuildContext context) {
    final bool isTablet =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.compactMax;

    if (isTablet) {
      showGeneralDialog(
        context: context,
        barrierDismissible: true,
        barrierLabel: 'Filter',
        barrierColor: Colors.black54,
        transitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (ctx, animation, secondaryAnimation) {
          return Align(
            alignment: Alignment.centerRight,
            child: Material(
              color: Colors.transparent,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: const FilterBottomSheet(isSideSheet: true),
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
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const FilterBottomSheet(),
    );
  }

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  String _selectedCategory = 'Baterai';
  String _selectedRating = 'Semua';
  String _selectedTier = 'Diamond';
  RangeValues _priceRange = const RangeValues(50000, 500000);

  final Map<String, bool> _brands = {
    'Samsung': false,
    'Xiaomi': true,
    'Oppo': false,
    'Vivo': false,
    'iPhone': false,
  };

  void _resetFilters() {
    setState(() {
      _selectedCategory = 'Semua';
      _selectedRating = 'Semua';
      _selectedTier = '';
      _priceRange = const RangeValues(50000, 5000000);
      _brands.updateAll((_, _) => false);
    });
  }

  String _formatRp(double val) {
    final str = val.round().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final double maxHeight = widget.isSideSheet
        ? MediaQuery.sizeOf(context).height
        : MediaQuery.sizeOf(context).height * 0.86;

    return Container(
      height: maxHeight,
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: widget.isSideSheet
            ? const BorderRadius.horizontal(
                left: Radius.circular(SirkuitSpacing.r24),
              )
            : const BorderRadius.vertical(
                top: Radius.circular(SirkuitSpacing.r24),
              ),
      ),
      child: Column(
        children: [
          if (!widget.isSideSheet)
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(
                top: SirkuitSpacing.s12,
                bottom: SirkuitSpacing.s8,
              ),
              decoration: BoxDecoration(
                color: tokens.borderStrong,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SirkuitSpacing.s16,
              SirkuitSpacing.s12,
              SirkuitSpacing.s16,
              SirkuitSpacing.s12,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Filter',
                  style: SirkuitTypography.titleMd(tokens.textPrimary),
                ),
                Row(
                  children: [
                    TextButton(
                      onPressed: _resetFilters,
                      child: Text(
                        'Reset',
                        style: SirkuitTypography.labelMd(tokens.textBrand),
                      ),
                    ),
                    if (widget.isSideSheet)
                      IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          color: tokens.textSecondary,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                  ],
                ),
              ],
            ),
          ),
          Divider(height: 1, color: tokens.borderDefault),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
              children: [
                Text(
                  'Kategori',
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Wrap(
                  spacing: SirkuitSpacing.s8,
                  runSpacing: SirkuitSpacing.s8,
                  children: [
                    for (final cat in const [
                      'Semua',
                      'LCD',
                      'Baterai',
                      'Alat Servis',
                      'Sparepart',
                    ])
                      SirkuitChip(
                        label: cat,
                        selected: _selectedCategory == cat,
                        onTap: () => setState(() => _selectedCategory = cat),
                      ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Text(
                  'Rentang harga',
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Row(
                  children: [
                    Expanded(
                      child: _buildPriceBox(
                        tokens,
                        _formatRp(_priceRange.start),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SirkuitSpacing.s8,
                      ),
                      child: Text(
                        '-',
                        style: SirkuitTypography.labelLg(tokens.textSecondary),
                      ),
                    ),
                    Expanded(
                      child: _buildPriceBox(tokens, _formatRp(_priceRange.end)),
                    ),
                  ],
                ),
                RangeSlider(
                  values: _priceRange,
                  min: 0,
                  max: 10000000,
                  activeColor: tokens.actionPrimary,
                  inactiveColor: tokens.progressTrack,
                  onChanged: (values) => setState(() => _priceRange = values),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                Text(
                  'Rating',
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Wrap(
                  spacing: SirkuitSpacing.s8,
                  runSpacing: SirkuitSpacing.s8,
                  children: [
                    for (final r in const [
                      'Semua',
                      '★ 4 ke atas',
                      '★ 4,5 ke atas',
                    ])
                      SirkuitChip(
                        label: r,
                        selected: _selectedRating == r,
                        onTap: () => setState(() => _selectedRating = r),
                      ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Text(
                  'Tier toko',
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Wrap(
                  spacing: SirkuitSpacing.s8,
                  runSpacing: SirkuitSpacing.s8,
                  children: [
                    for (final tier in const [
                      'Diamond',
                      'Platinum',
                      'Gold',
                      'Silver',
                    ])
                      GestureDetector(
                        onTap: () => setState(
                          () => _selectedTier =
                              _selectedTier == tier ? '' : tier,
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r8,
                            ),
                            border: Border.all(
                              color: _selectedTier == tier
                                  ? tokens.actionPrimary
                                  : Colors.transparent,
                              width: 1.5,
                            ),
                          ),
                          child: SponsorTierBadge(
                            rawTier: tier,
                            tierLabelOverride: tier,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Text(
                  'Brand',
                  style: SirkuitTypography.titleSm(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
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
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(
              SirkuitSpacing.s16,
              SirkuitSpacing.s12,
              SirkuitSpacing.s16,
              MediaQuery.of(context).padding.bottom + SirkuitSpacing.s16,
            ),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              border: Border(top: BorderSide(color: tokens.borderDefault)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: SirkuitButton(
                    label: 'Reset',
                    variant: SirkuitButtonVariant.secondary,
                    onPressed: _resetFilters,
                  ),
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  flex: 3,
                  child: SirkuitButton(
                    label: 'Terapkan Filter',
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceBox(SirkuitColors tokens, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SirkuitSpacing.s12,
        vertical: SirkuitSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: tokens.bgCanvas,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Text(
        value,
        style: SirkuitTypography.labelMd(tokens.textPrimary),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
