import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';

/// Halaman I3 Direktori konter alumni (`99:5893`).
class AlumniDirectoryPage extends StatefulWidget {
  final ApiClient? apiClient;

  const AlumniDirectoryPage({super.key, this.apiClient});

  @override
  State<AlumniDirectoryPage> createState() => _AlumniDirectoryPageState();
}

class _AlumniDirectoryPageState extends State<AlumniDirectoryPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Semua';

  List<String> get _filters {
    final cities = {
      for (final shop in _remoteShops)
        if (shop.region.isNotEmpty) shop.region,
    }.toList()..sort();
    return [
      'Semua',
      if (cities.length > 1) ...cities,
      if (_remoteShops.any((s) => s.isIphoneSpecialist)) 'Spesialis iPhone',
    ];
  }

  List<_AlumniShop> _remoteShops = const [];
  bool _isLoading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      if (mounted) setState(() {});
    });
    _loadRemoteShops();
  }

  Future<void> _loadRemoteShops() async {
    setState(() {
      _isLoading = true;
      _failed = false;
    });
    try {
      final client = widget.apiClient ?? ApiClient(dio: Dio());
      final res = await client.get('/alumni/shops');
      final raw = (res.data as Map)['data'] as List;
      final loaded = raw.whereType<Map>().map((e) {
        final specs = e['specialties'] is List
            ? (e['specialties'] as List).map((s) => s.toString()).toList()
            : const <String>[];
        final owner = e['owner_name']?.toString() ?? 'Alumni VBAT';
        final city = e['city']?.toString() ?? '';
        return _AlumniShop(
          name: e['name']?.toString() ?? '',
          meta: '$owner · alumni terverifikasi',
          address: e['address']?.toString() ?? '',
          distance: city.isNotEmpty ? city : '—',
          region: city,
          isIphoneSpecialist: specs.any(
            (s) => s.toLowerCase().contains('iphone'),
          ),
        );
      }).where((s) => s.name.isNotEmpty).toList(growable: false);
      if (!mounted) return;
      setState(() {
        _remoteShops = loaded;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _failed = true;
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_AlumniShop> get _filteredShops {
    final query = _searchController.text.trim().toLowerCase();
    return _remoteShops.where((shop) {
      final matchesFilter = switch (_selectedFilter) {
        'Semua' => true,
        'Spesialis iPhone' => shop.isIphoneSpecialist,
        final city => shop.region == city,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return shop.name.toLowerCase().contains(query) ||
          shop.meta.toLowerCase().contains(query) ||
          shop.region.toLowerCase().contains(query) ||
          shop.address.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _openMaps(_AlumniShop shop) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent('${shop.name} ${shop.address}')}',
    );
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Lokasi: ${shop.address}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeManager.themeModeNotifier,
      builder: (context, themeMode, child) {
        final tokens = ThemeManager.tokens(context);
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final shops = _filteredShops;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: isDark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: tokens.bgCanvas,
            appBar: AppBar(
              backgroundColor: tokens.bgSurface,
              foregroundColor: tokens.textPrimary,
              surfaceTintColor: Colors.transparent,
              elevation: 0,
              scrolledUnderElevation: 0,
              toolbarHeight: 56,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_rounded,
                  color: tokens.textPrimary,
                ),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/main');
                  }
                },
              ),
              titleSpacing: 4,
              title: Text(
                'Konter alumni',
                style: SirkuitTypography.titleSm(tokens.textPrimary),
              ),
              bottom: isDark
                  ? PreferredSize(
                      preferredSize: const Size.fromHeight(1),
                      child: Container(height: 1, color: tokens.borderDefault),
                    )
                  : null,
            ),
            body: SafeArea(
              top: false,
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(SirkuitSpacing.s16),
                child: SirkuitAdaptiveBody(
                  maxWidth: 720,
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r12,
                          ),
                          border: isDark
                              ? Border.all(color: tokens.borderDefault)
                              : null,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 4,
                        ),
                        child: TextField(
                          controller: _searchController,
                          style: SirkuitTypography.bodyMd(tokens.textPrimary),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 10,
                            ),
                            icon: Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: tokens.textTertiary,
                            ),
                            hintText: 'Cari kota atau nama konter',
                            hintStyle: SirkuitTypography.bodyMd(
                              tokens.textTertiary,
                            ),
                            suffixIcon: _searchController.text.isNotEmpty
                                ? IconButton(
                                    icon: Icon(
                                      Icons.close_rounded,
                                      size: 18,
                                      color: tokens.textTertiary,
                                    ),
                                    onPressed: _searchController.clear,
                                  )
                                : null,
                          ),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      if (_filters.length > 1) SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        child: Row(
                          children: [
                            for (int i = 0; i < _filters.length; i++) ...[
                              if (i > 0) const SizedBox(width: SirkuitSpacing.s8),
                              _buildFilterChip(tokens, _filters[i]),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 40),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_failed)
                        SirkuitStatePresets.serverError(
                          onRetry: _loadRemoteShops,
                        )
                      else if (_remoteShops.isEmpty)
                        const SirkuitStateView(
                          icon: SirkuitIconName.shop,
                          title: 'Belum ada konter alumni',
                          description:
                              'Konter yang sudah disetujui admin akan muncul di sini.',
                        )
                      else if (shops.isEmpty)
                        SirkuitStatePresets.emptySearch(
                          _searchController.text.trim(),
                          onReset: () {
                            _searchController.clear();
                            setState(() => _selectedFilter = 'Semua');
                          },
                        )
                      else
                        Container(
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              for (int i = 0; i < shops.length; i++) ...[
                                if (i > 0)
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: tokens.borderDefault,
                                  ),
                                _buildShopRow(tokens, shops[i]),
                              ],
                            ],
                          ),
                        ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      Text(
                        'Hanya konter alumni yang setuju ditampilkan dan sudah diverifikasi admin.',
                        style: SirkuitTypography.bodySm(tokens.textTertiary),
                      ),
                      const SizedBox(height: SirkuitSpacing.s12),
                      SirkuitButton(
                        label: 'Atur konter saya',
                        variant: SirkuitButtonVariant.secondary,
                        onPressed: () => context.push('/alumni-shop-form'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(SirkuitColors tokens, String label) {
    final bool selected = _selectedFilter == label;
    return Material(
      color: selected ? tokens.bgBrandSubtle : tokens.bgSurface,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
      child: InkWell(
        onTap: () => setState(() => _selectedFilter = label),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SirkuitSpacing.s12,
            vertical: 6,
          ),
          child: Text(
            label,
            style: SirkuitTypography.labelMd(
              selected ? tokens.textBrand : tokens.textSecondary,
            ).copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShopRow(SirkuitColors tokens, _AlumniShop shop) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SirkuitSpacing.s16,
        vertical: 14,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  shop.name,
                  style: SirkuitTypography.labelLg(tokens.textPrimary).copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  shop.meta,
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
                const SizedBox(height: 3),
                Text(
                  shop.address,
                  style: SirkuitTypography.bodySm(tokens.textTertiary),
                ),
              ],
            ),
          ),
          const SizedBox(width: SirkuitSpacing.s12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                shop.distance,
                style: SirkuitTypography.labelMd(tokens.textSecondary),
              ),
              const SizedBox(height: 6),
              InkWell(
                onTap: () => _openMaps(shop),
                borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SirkuitSpacing.s12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.bgMuted,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.near_me_rounded,
                        size: 14,
                        color: tokens.textBrand,
                      ),
                      const SizedBox(width: SirkuitSpacing.s4),
                      Text(
                        'Arah',
                        style: SirkuitTypography.labelMd(tokens.textBrand)
                            .copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlumniShop {
  final String name;
  final String meta;
  final String address;
  final String distance;
  final String region;
  final bool isIphoneSpecialist;

  const _AlumniShop({
    required this.name,
    required this.meta,
    required this.address,
    required this.distance,
    required this.region,
    required this.isIphoneSpecialist,
  });
}
