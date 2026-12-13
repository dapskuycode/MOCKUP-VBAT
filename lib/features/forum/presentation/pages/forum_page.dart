import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class ForumPage extends StatefulWidget {
  const ForumPage({super.key});

  @override
  State<ForumPage> createState() => _ForumPageState();
}

class _ForumPageState extends State<ForumPage> {
  String _selectedCategory = 'Semua';

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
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
      final Uri waUri = Uri.parse('https://wa.me/6281234567890?text=$text');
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
    final Uri waUri = Uri.parse('https://wa.me/6281234567890');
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
    final bool canPop = Navigator.of(context).canPop();
    final categories = const [
      'Semua',
      'Ruang Konsultasi',
      'Lowongan Pekerjaan',
      'Magang',
      'Upgrade Kelas Offline',
    ];

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      body: SafeArea(
        child: SirkuitAdaptiveBody(
          maxWidth: 960,
          padding: EdgeInsets.zero,
          child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            // --- 1. Header Putih/Surface + Filter Chips (Figma I1 Pusat Informasi) ---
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
                          ValueListenableBuilder<bool>(
                            valueListenable: SessionManager.isPremium,
                            builder: (context, isPremium, _) {
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    isPremium ? 'Premium' : 'Free',
                                    style: SirkuitTypography.labelMd(
                                      isPremium
                                          ? tokens.badgePromo
                                          : tokens.textTertiary,
                                    ),
                                  ),
                                  const SizedBox(width: SirkuitSpacing.s4),
                                  Switch.adaptive(
                                    value: isPremium,
                                    activeThumbColor: tokens.badgePromo,
                                    onChanged: (val) {
                                      SessionManager.isPremium.value = val;
                                    },
                                  ),
                                ],
                              );
                            },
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
                            onTap: () =>
                                setState(() => _selectedCategory = cat),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // --- 2. Kartu Aksi Utama (VIP Konsultasi & Grup Bedah Kasus) ---
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
                SirkuitSpacing.s16,
                0,
              ),
              sliver: SliverToBoxAdapter(
                child: Column(
                  children: [
                    ValueListenableBuilder<Set<String>>(
                      valueListenable: SessionManager.activeEntitlements,
                      builder: (context, entitlements, _) {
                        final bool isMember =
                            SessionManager.hasPermanentMembership ||
                            SessionManager.isPremium.value;
                        return Material(
                          color: tokens.bgBrand,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r16,
                          ),
                          child: InkWell(
                            onTap: () =>
                                _handleVipConsultation(context, isMember),
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(SirkuitSpacing.s16),
                              child: Row(
                                children: [
                                  const SirkuitIcon(
                                    SirkuitIconName.headset,
                                    size: 28,
                                  ),
                                  const SizedBox(width: SirkuitSpacing.s12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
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
                                              ? 'Langsung ke tim ahli · aktif untuk member'
                                              : 'Khusus member kelas & premium',
                                          style: SirkuitTypography.bodySm(
                                            tokens.textOnBrand.withValues(
                                              alpha: 0.85,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    color: tokens.textOnBrand,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: SirkuitSpacing.s12),
                    Material(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      child: InkWell(
                        onTap: () => _openCaseDiscussionGroup(context),
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                        child: Container(
                          padding: const EdgeInsets.all(SirkuitSpacing.s16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                            border: Border.all(color: tokens.borderDefault),
                            boxShadow: SirkuitShadows.card(_isDark),
                          ),
                          child: Row(
                            children: [
                              const SirkuitIconTile(
                                icon: SirkuitIconName.chat,
                                hue: SirkuitIconHue.blue,
                                size: SirkuitIconTileSize.s40,
                              ),
                              const SizedBox(width: SirkuitSpacing.s12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Gabung grup Bedah Kasus',
                                      style: SirkuitTypography.titleSm(
                                        tokens.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Diskusi kasus servis bersama alumni · WhatsApp',
                                      style: SirkuitTypography.bodySm(
                                        tokens.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: tokens.textBrand,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: SirkuitSpacing.s16),
                  ],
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
                  _getFilteredPosts().map(_buildInfoCard).toList(),
                ),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  Widget _buildInfoCard(Map<String, dynamic> data) {
    final tokens = _tokens;
    return Container(
      margin: const EdgeInsets.only(bottom: SirkuitSpacing.s16),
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
            if (data['imageUrl'] != null)
              Image.network(
                data['imageUrl'],
                height: 150,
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
              padding: const EdgeInsets.all(SirkuitSpacing.s16),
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
                          data['category'],
                          style: SirkuitTypography.labelSm(tokens.textBrand),
                        ),
                      ),
                      const SizedBox(width: SirkuitSpacing.s8),
                      Text(
                        data['date'],
                        style: SirkuitTypography.bodySm(tokens.textTertiary),
                      ),
                    ],
                  ),
                  const SizedBox(height: SirkuitSpacing.s8),
                  Text(
                    data['title'],
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s4),
                  Text(
                    data['content'],
                    style: SirkuitTypography.bodyMd(tokens.textSecondary),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Lihat selengkapnya',
                        style: SirkuitTypography.labelMd(tokens.textSecondary),
                      ),
                      Text(
                        'Buka detail →',
                        style: SirkuitTypography.labelMd(tokens.textBrand),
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
    final List<Map<String, dynamic>> allPosts = [
      {
        'category': 'Ruang Konsultasi',
        'title': 'Jadwal Konsultasi Live Bersama Master Teknisi Bulan Ini',
        'content':
            'Jangan lewatkan sesi live Q&A via Zoom eksklusif untuk member Premium. Siapkan kasus terberat kalian dan mari kita bahas tuntas bersama instruktur senior dari Quantum Semarang.',
        'date': 'Hari ini, 10:00',
        'imageUrl':
            'https://img.freepik.com/free-photo/repairman-fixing-broken-smartphone_171337-18451.jpg',
      },
      {
        'category': 'Lowongan Pekerjaan',
        'title':
            'Dibutuhkan Segera: Teknisi Senior di Quantum Telecom Pontianak',
        'content':
            'Kami membuka lowongan bagi lulusan VbatPonsel yang telah menguasai reparasi iPhone dan Android tingkat dewa (Level 3). Penempatan di cabang baru Pontianak dengan benefit menarik.',
        'date': 'Kemarin',
        'imageUrl': null,
      },
      {
        'category': 'Upgrade Kelas Offline',
        'title': 'Roadshow Training Teknisi Ponsel - Pontianak',
        'content':
            'Dibimbing langsung dari nol menjadi teknisi profesional. Segera daftarkan diri Anda pada roadshow offline terdekat di Pontianak. Kuota sangat terbatas!',
        'date': '2 hari yang lalu',
        'imageUrl':
            'https://img.freepik.com/free-vector/gradient-mobile-repair-logo-template_23-2149806497.jpg',
      },
      {
        'category': 'Magang',
        'title': 'Program Magang Intensif 3 Bulan (Batch 4)',
        'content':
            'Bagi alumni yang membutuhkan jam terbang dan pengalaman menghadapi pelanggan secara nyata, pendaftaran program magang Batch 4 kini resmi dibuka. Tersedia mes/tempat tinggal.',
        'date': '1 minggu yang lalu',
        'imageUrl': null,
      },
    ];

    if (_selectedCategory == 'Semua') {
      return allPosts;
    }
    return allPosts
        .where((post) => post['category'] == _selectedCategory)
        .toList();
  }
}
