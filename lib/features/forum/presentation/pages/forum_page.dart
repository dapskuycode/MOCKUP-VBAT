import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: tokens.bgCanvas,
        body: SafeArea(
          child: SirkuitAdaptiveBody(
            maxWidth: 960,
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

                // --- 2. Kartu Aksi Utama (VIP Konsultasi, Grup Bedah Kasus, Direktori Konter Alumni) ---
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
                                  padding: const EdgeInsets.all(14),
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
                                                  ? 'Langsung ke Pak Tomi · aktif untuk member'
                                                  : 'Langsung ke Pak Tomi · khusus premium',
                                              style: SirkuitTypography.bodySm(
                                                tokens.textOnBrand,
                                              ),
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
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r16,
                          ),
                          child: InkWell(
                            onTap: () => _openCaseDiscussionGroup(context),
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.r16,
                                ),
                                border: Border.all(color: tokens.borderDefault),
                                boxShadow: SirkuitShadows.card(isDark),
                              ),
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
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r16,
                          ),
                          child: InkWell(
                            onTap: () => context.push('/alumni-directory'),
                            borderRadius: BorderRadius.circular(
                              SirkuitSpacing.r16,
                            ),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: SirkuitSpacing.s16,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.r16,
                                ),
                                border: Border.all(color: tokens.borderDefault),
                                boxShadow: SirkuitShadows.card(isDark),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: tokens.bgBrandSubtle,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    alignment: Alignment.center,
                                    child: Icon(
                                      Icons.storefront_rounded,
                                      size: 22,
                                      color: tokens.textBrand,
                                    ),
                                  ),
                                  const SizedBox(width: SirkuitSpacing.s12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Direktori konter alumni',
                                          style: SirkuitTypography.labelLg(
                                            tokens.textPrimary,
                                          ).copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '1.240 konter · cari teknisi VBAT terdekat',
                                          style: SirkuitTypography.bodySm(
                                            tokens.textSecondary,
                                          ),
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
                      Text(
                        data['date'] as String,
                        style: SirkuitTypography.bodySm(tokens.textTertiary),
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
                      Text(
                        'Lihat selengkapnya',
                        style: SirkuitTypography.labelMd(tokens.textSecondary),
                      ),
                      Text(
                        ctaLabel,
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
        'category': 'Magang',
        'title': 'Program Magang Intensif 3 Bulan (Batch 4)',
        'content':
            'Bagi alumni yang membutuhkan jam terbang dan pengalaman menghadapi pelanggan secara nyata, pendaftaran program magang Batch 4 kini resmi dibuka. Tersedia mes/tempat tinggal.',
        'date': 'Kemarin',
        'schedule': 'Batch 4 · Mulai Februari 2027',
        'location': 'Bengkel Resmi VBAT & Mitra Jawa Tengah',
        'benefit': 'Gratis biaya bimbingan + sertifikat kerja',
        'ctaLabel': 'Daftar magang →',
        'imageAsset': 'assets/images/info_magang_banner.png',
      },
      {
        'category': 'Kelas Offline',
        'title': 'Roadshow Training Teknisi Ponsel · Pontianak',
        'content':
            'Pelatihan tatap muka dua hari: diagnosa mati total, reball IC, dan praktik langsung dengan instruktur Borneo. Kuota 30 peserta.',
        'date': '3 hari lalu',
        'schedule': 'Sabtu–Minggu, 10–11 Jan 2027',
        'location': 'LPK Quantum, Jl. Gajah Mada 21, Pontianak',
        'benefit': 'Diskon 30% untuk alumni VBAT',
        'ctaLabel': 'Gabung →',
        'imageAsset': 'assets/images/info_roadshow_banner.png',
      },
      {
        'category': 'Lowongan',
        'title': 'Dicari teknisi iPhone · Konter Mitra Semarang',
        'content':
            'Kami membuka lowongan bagi lulusan VBAT Ponsel yang telah menguasai reparasi iPhone dan Android tingkat lanjut. Penempatan di cabang mitra Semarang dengan benefit menarik.',
        'date': '1 minggu lalu',
        'schedule': 'Penuh waktu · Senin–Sabtu',
        'location': 'Konter Mitra Semarang, Jl. Pandanaran',
        'benefit': 'Gaji pokok + komisi unit selesai',
        'ctaLabel': 'Lihat lowongan →',
        'imageAsset': 'assets/images/info_lowongan_banner.png',
      },
      {
        'category': 'Ruang Konsultasi',
        'title': 'Jadwal Konsultasi Live Bersama Master Teknisi Bulan Ini',
        'content':
            'Jangan lewatkan sesi live Q&A via Zoom eksklusif untuk member Premium. Siapkan kasus terberat kalian dan mari kita bahas tuntas bersama instruktur senior dari LPK Quantum Semarang.',
        'date': 'Hari ini, 10:00',
        'ctaLabel': 'Lihat jadwal →',
        'imageAsset': 'assets/images/info_magang_banner.png',
      },
      {
        'category': 'Alumni',
        'title': 'Kopdar & Gathering Alumni Teknisi VBAT Jawa Tengah',
        'content':
            'Ajang silaturahmi, berbagi studi kasus lapangan, dan kolaborasi antar pemilik konter alumni VBAT di Semarang dan sekitarnya.',
        'date': '5 hari lalu',
        'ctaLabel': 'Info alumni →',
        'imageAsset': 'assets/images/info_roadshow_banner.png',
      },
      {
        'category': 'LPK Quantum',
        'title': 'Pendaftaran Pelatihan Tatap Muka Batch Baru LPK Quantum',
        'content':
            'Program praktik langsung di bengkel pelatihan resmi LPK Quantum Semarang lengkap dengan alat ukur, mikroskop, dan pendampingan instruktur.',
        'date': '6 hari lalu',
        'ctaLabel': 'Detail kelas →',
        'imageAsset': 'assets/images/info_lowongan_banner.png',
      },
      {
        'category': 'Berita',
        'title': 'Pembaruan Modul Kurikulum Hardware & Skematik iPhone',
        'content':
            'Kini tersedia pembaruan materi pembacaan skematik board terbaru serta teknik diagnosa jalur pengisian daya untuk seluruh peserta aktif.',
        'date': '2 minggu lalu',
        'ctaLabel': 'Baca berita →',
        'imageAsset': 'assets/images/info_magang_banner.png',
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
