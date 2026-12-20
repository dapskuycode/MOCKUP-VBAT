import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';

class ForumPage extends StatefulWidget {
  final InfoRepository? repository;

  const ForumPage({super.key, this.repository});

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  String _selectedCategory = 'Semua';
  int _selectedPostIndex = 0;
  List<Map<String, dynamic>> _remotePosts = const [];

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    AppConfigStore.ensureLoaded();
    _loadRemotePosts();
  }

  Future<void> _loadRemotePosts() async {
    try {
      final repo = widget.repository ?? InfoRepository();
      final items = await repo.listPublished();
      if (!mounted) return;
      setState(() {
        _remotePosts = items.map((e) => e.toForumPostMap()).toList(growable: false);
      });
    } catch (_) {
      // Keep fallback sample posts when offline / in tests.
    }
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  Future<void> _handleVipConsultation(BuildContext context, bool isMember) async {
    if (isMember) {
      final text = Uri.encodeComponent(
        'Halo Tim Support VBAT Official, saya member KTA ${SessionManager.membershipNumber} (${SessionManager.userName}) ingin berkonsultasi mengenai materi pembelajaran & teknis ponsel.',
      );
      final Uri waUri = Uri.parse(
        'https://wa.me/${AppConfigStore.vipWhatsapp}?text=$text',
      );
      if (!await launchUrl(waUri, mode: LaunchMode.externalApplication)) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gagal membuka WhatsApp')),
          );
        }
      }
    } else {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: _tokens.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          ),
          title: Row(
            children: [
              const SirkuitIcon(SirkuitIconName.crown, size: 22),
              const SizedBox(width: SirkuitSpacing.s8),
              Expanded(
                child: Text(
                  'Konsultasi WhatsApp VIP',
                  style: SirkuitTypography.titleSm(_tokens.textPrimary),
                ),
              ),
            ],
          ),
          content: Text(
            'Layanan pendampingan WhatsApp VIP dan Ruang Konsultasi teknisi hanya tersedia bagi member yang membeli Kelas Android, iPhone, atau Bundling.',
            style: SirkuitTypography.bodyMd(_tokens.textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Nanti Saja'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(ctx);
                context.push('/pricelist');
              },
              style: FilledButton.styleFrom(
                backgroundColor: _tokens.actionPrimary,
                foregroundColor: _tokens.actionOnPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                ),
              ),
              child: const Text('Lihat Paket Belajar'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _openCaseDiscussionGroup(BuildContext context) async {
    final Uri waUri = Uri.parse('https://wa.me/${AppConfigStore.communityWhatsapp}');
    if (!await launchUrl(waUri, mode: LaunchMode.externalApplication)) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuka WhatsApp')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final bool canPop = Navigator.of(context).canPop();
    const categories = [
      'Semua',
      'Ruang Konsultasi',
      'Lowongan',
      'Magang',
      'Kelas Offline',
      'Alumni',
      'LPK Quantum',
      'Berita',
    ];

    final bool isWideTablet =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax;
    final posts = _getFilteredPosts();
    final int activeIndex = posts.isEmpty
        ? 0
        : _selectedPostIndex.clamp(0, posts.length - 1);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        floatingActionButton: ValueListenableBuilder<String>(
          valueListenable: SessionManager.userRoleNotifier,
          builder: (context, role, _) {
            if (role != 'super_admin') return const SizedBox.shrink();
            return FloatingActionButton.extended(
              onPressed: () async {
                final published = await context.push<bool>('/create-thread');
                if (published == true && mounted) {
                  await _loadRemotePosts();
                }
              },
              backgroundColor: tokens.actionPrimary,
              foregroundColor: tokens.actionOnPrimary,
              icon: const Icon(Icons.campaign_rounded),
              label: const Text('Buat Informasi'),
            );
          },
        ),
        body: SafeArea(
          child: SirkuitAdaptiveBody(
            maxWidth: isWideTablet ? 1200 : 960,
            padding: EdgeInsets.zero,
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                // --- 1. Header Surface + Filter Chips (Figma I1 Pusat Informasi 17:1240) ---
                SliverToBoxAdapter(
                  child: Container(
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      border: Border(
                        bottom: BorderSide(color: tokens.borderDefault),
                      ),
                    ),
                    padding: const EdgeInsets.only(
                      top: SirkuitSpacing.s12,
                      bottom: SirkuitSpacing.s12,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: SirkuitSpacing.s16,
                          ),
                          child: Row(
                            children: [
                              if (canPop) ...[
                                IconButton(
                                  onPressed: () => context.pop(),
                                  constraints: const BoxConstraints(
                                    minWidth: SirkuitSpacing.minTouchTarget,
                                    minHeight: SirkuitSpacing.minTouchTarget,
                                  ),
                                  icon: Icon(
                                    Icons.arrow_back_rounded,
                                    color: tokens.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: SirkuitSpacing.s4),
                              ],
                              Expanded(
                                child: Text(
                                  'Pusat Informasi',
                                  style: SirkuitTypography.titleLg(
                                    tokens.textPrimary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: SirkuitSpacing.s12),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.symmetric(
                              horizontal: SirkuitSpacing.s16,
                            ),
                            physics: const BouncingScrollPhysics(),
                            itemCount: categories.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: SirkuitSpacing.s8),
                            itemBuilder: (context, index) {
                              final cat = categories[index];
                              return SirkuitChip(
                                label: cat,
                                selected: _selectedCategory == cat,
                                onTap: () => setState(() {
                                  _selectedCategory = cat;
                                  _selectedPostIndex = 0;
                                }),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // --- 2 & 3. Konten Utama: Master-Detail (TB19 >= 840 dp) atau Kolom Tunggal ---
                if (isWideTablet)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      SirkuitSpacing.s24,
                      SirkuitSpacing.s16,
                      SirkuitSpacing.s24,
                      SirkuitSpacing.s32,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 4,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ..._buildQuickActionCards(context, tokens, isDark),
                                const SizedBox(height: 14),
                                for (int i = 0; i < posts.length; i++)
                                  _buildCompactMasterCard(
                                    posts[i],
                                    selected: i == activeIndex,
                                    onTap: () =>
                                        setState(() => _selectedPostIndex = i),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: SirkuitSpacing.s20),
                          Expanded(
                            flex: 6,
                            child: posts.isEmpty
                                ? const SizedBox.shrink()
                                : _buildTabletDetailPanel(
                                    posts[activeIndex],
                                    tokens,
                                    isDark,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      SirkuitSpacing.s16,
                      SirkuitSpacing.s16,
                      SirkuitSpacing.s16,
                      0,
                    ),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        children: _buildQuickActionCards(
                          context,
                          tokens,
                          isDark,
                        ),
                      ),
                    ),
                  ),

                  // --- 3. Daftar Kartu Informasi ---
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(
                      SirkuitSpacing.s16,
                      0,
                      SirkuitSpacing.s16,
                      SirkuitSpacing.s32,
                    ),
                    sliver: SliverList(
                      delegate: SliverChildListDelegate(
                        posts.map(_buildInfoCard).toList(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildQuickActionCards(
    BuildContext context,
    SirkuitColors tokens,
    bool isDark,
  ) {
    return [
      ValueListenableBuilder<Set<String>>(
        valueListenable: SessionManager.activeEntitlements,
        builder: (context, entitlements, _) {
          final bool isMember =
              SessionManager.hasPermanentMembership ||
              SessionManager.isPremium.value;
          return Material(
            color: tokens.bgBrand,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
            child: InkWell(
              onTap: () => _handleVipConsultation(context, isMember),
              borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    const SirkuitIcon(SirkuitIconName.headset, size: 28),
                    const SizedBox(width: SirkuitSpacing.s12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Konsultasi WhatsApp VIP',
                            style: SirkuitTypography.titleSm(
                              tokens.textOnBrand,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isMember
                                ? 'Langsung ke Pak Tomi · aktif untuk member'
                                : 'Langsung ke Pak Tomi · khusus premium',
                            style: SirkuitTypography.bodySm(tokens.textOnBrand),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 22,
                      color: tokens.textOnBrand,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
      const SizedBox(height: 14),
      Material(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        child: InkWell(
          onTap: () => _openCaseDiscussionGroup(context),
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
              border: Border.all(color: tokens.borderDefault),
              boxShadow: SirkuitShadows.card(isDark),
            ),
            child: Row(
              children: [
                const SirkuitIcon(SirkuitIconName.headset, size: 28),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gabung grup Bedah Kasus',
                        style: SirkuitTypography.titleSm(tokens.textPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Diskusi kasus servis bersama alumni · WhatsApp',
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: tokens.textBrand,
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
      Material(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        child: InkWell(
          onTap: () => context.push('/alumni-directory'),
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: SirkuitSpacing.s16,
              vertical: 14,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
              border: Border.all(color: tokens.borderDefault),
              boxShadow: SirkuitShadows.card(isDark),
            ),
            child: Row(
              children: [
                const SirkuitIconTile(
                  icon: SirkuitIconName.pin,
                  hue: SirkuitIconHue.blue,
                  size: SirkuitIconTileSize.s40,
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Direktori konter alumni',
                        style: SirkuitTypography.labelLg(
                          tokens.textPrimary,
                        ).copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Cari teknisi & konter alumni VBAT terdekat',
                        style: SirkuitTypography.bodySm(tokens.textSecondary),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: tokens.textTertiary,
                ),
              ],
            ),
          ),
        ),
      ),
      const SizedBox(height: 14),
    ];
  }

  Widget _buildCompactMasterCard(
    Map<String, dynamic> data, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    final tokens = _tokens;
    final String? imageAsset = data['imageAsset'] as String?;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: selected ? tokens.bgBrandSubtle : tokens.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: selected ? tokens.actionPrimary : tokens.borderDefault,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              if (imageAsset != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.asset(
                    imageAsset,
                    width: 64,
                    height: 48,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      width: 64,
                      height: 48,
                      color: tokens.bgMuted,
                      alignment: Alignment.center,
                      child: const SirkuitIcon(
                        SirkuitIconName.megaphone,
                        size: 22,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['title'] as String,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleSm(
                        tokens.textPrimary,
                      ).copyWith(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${data['category']} · ${data['date']}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.bodySm(
                        tokens.textSecondary,
                      ).copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabletDetailPanel(
    Map<String, dynamic> data,
    SirkuitColors tokens,
    bool isDark,
  ) {
    final String? imageAsset = data['imageAsset'] as String?;
    final String ctaLabel = (data['ctaLabel'] as String?) ?? 'Buka detail';
    final String? schedule = data['schedule'] as String?;
    final String? location = data['location'] as String?;
    final String? benefit = data['benefit'] as String?;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: Border.all(color: tokens.borderDefault),
        boxShadow: SirkuitShadows.card(isDark),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageAsset != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              child: Image.asset(
                imageAsset,
                height: 220,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 180,
                  color: tokens.bgBrandSubtle,
                  alignment: Alignment.center,
                  child: const SirkuitIcon(SirkuitIconName.megaphone, size: 48),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: tokens.bgBrandSubtle,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  data['category'] as String,
                  style: SirkuitTypography.labelSm(tokens.textBrand),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                data['date'] as String,
                style: SirkuitTypography.bodySm(tokens.textTertiary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            data['title'] as String,
            style: SirkuitTypography.titleLg(tokens.textPrimary),
          ),
          const SizedBox(height: 10),
          Text(
            (data['content'] as String?) ?? '',
            style: SirkuitTypography.bodyMd(tokens.textSecondary),
          ),
          if (schedule != null || location != null || benefit != null) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: tokens.bgCanvas,
                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (schedule != null)
                    Text(
                      'Jadwal: $schedule',
                      style: SirkuitTypography.bodySm(tokens.textPrimary),
                    ),
                  if (location != null) ...[
                    if (schedule != null) const SizedBox(height: 4),
                    Text(
                      'Lokasi: $location',
                      style: SirkuitTypography.bodySm(tokens.textPrimary),
                    ),
                  ],
                  if (benefit != null) ...[
                    if (schedule != null || location != null)
                      const SizedBox(height: 4),
                    Text(
                      'Benefit: $benefit',
                      style: SirkuitTypography.bodySm(tokens.textSuccess),
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              SirkuitButton(
                label: ctaLabel.replaceAll('→', '').trim(),
                expand: false,
                onPressed: () => context.push('/forum-detail', extra: data),
              ),
              SirkuitButton(
                label: 'Bagikan',
                variant: SirkuitButtonVariant.secondary,
                expand: false,
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(
                    ClipboardData(text: data['title'] as String),
                  );
                  if (!mounted) return;
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Info disalin ke clipboard.'),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(Map<String, dynamic> data) {
    final tokens = _tokens;
    final String? imageAsset = data['imageAsset'] as String?;
    final String? imageUrl = data['imageUrl'] as String?;
    final String ctaLabel = (data['ctaLabel'] as String?) ?? 'Buka detail →';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: Border.all(color: tokens.borderDefault),
        boxShadow: SirkuitShadows.card(_isDark),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/forum-detail', extra: data),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (imageAsset != null)
              Image.asset(
                imageAsset,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 120,
                  width: double.infinity,
                  color: tokens.bgBrandSubtle,
                  alignment: Alignment.center,
                  child: const SirkuitIcon(
                    SirkuitIconName.megaphone,
                    size: 44,
                  ),
                ),
              )
            else if (imageUrl != null)
              Image.network(
                imageUrl,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 120,
                  width: double.infinity,
                  color: tokens.bgBrandSubtle,
                  alignment: Alignment.center,
                  child: const SirkuitIcon(
                    SirkuitIconName.megaphone,
                    size: 44,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: SirkuitSpacing.s8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.bgBrandSubtle,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          data['category'] as String,
                          style: SirkuitTypography.labelSm(tokens.textBrand),
                        ),
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      Expanded(
                        child: Text(
                          data['date'] as String,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.bodySm(tokens.textTertiary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    data['title'] as String,
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Lihat selengkapnya',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.labelMd(tokens.textSecondary),
                        ),
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      Flexible(
                        child: Text(
                          ctaLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.right,
                          style: SirkuitTypography.labelMd(tokens.textBrand),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Map<String, dynamic>> _getFilteredPosts() {
    if (_selectedCategory == 'Semua') {
      return _remotePosts;
    }
    return _remotePosts
        .where((post) => post['category'] == _selectedCategory)
        .toList();
  }
}
