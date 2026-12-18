import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

class HelpCenterPage extends StatefulWidget {
  final ApiClient? apiClient;

  const HelpCenterPage({super.key, this.apiClient});

  @override
  State<HelpCenterPage> createState() => _HelpCenterPageState();
}

class _FaqEntry {
  final String question;
  final String answer;

  const _FaqEntry({required this.question, required this.answer});
}

class _HelpCenterPageState extends State<HelpCenterPage> {
  static const List<_FaqEntry> _faqs = [
    _FaqEntry(
      question: 'Kenapa video tidak bisa dipercepat?',
      answer:
          'Materi pokok wajib ditonton minimal 70% sebagai syarat sertifikat, jadi tombol percepat dan lewati dimatikan.',
    ),
    _FaqEntry(
      question: 'Kapan Hardware Solution terbuka?',
      answer:
          'Panduan Hardware Solution terbuka setelah kamu menyelesaikan syarat belajar dasar di kelas terkait.',
    ),
    _FaqEntry(
      question: 'Apa yang terjadi setelah Januari 2027?',
      answer:
          'Sertifikat dan KTA digital tetap aktif seumur hidup, sementara akses materi video terbaru mengikuti status langganan aktif.',
    ),
    _FaqEntry(
      question: 'Bagaimana memverifikasi sertifikat?',
      answer:
          'Pindai QR pada sertifikat atau KTA digital untuk membuka halaman verifikasi publik resmi VBAT Ponsel.',
    ),
    _FaqEntry(
      question: 'Bagaimana cara klaim garansi baterai/LCD?',
      answer:
          'Pastikan segel distributor tidak rusak. Sertakan video unboxing dan tes nyala produk lalu hubungi tim retur mitra via marketplace terkait.',
    ),
    _FaqEntry(
      question: 'Metode pembayaran apa saja yang tersedia?',
      answer:
          'Mendukung Transfer Bank, Virtual Account, E-Wallet, dan QRIS melalui Midtrans.',
    ),
  ];

  final TextEditingController _searchController = TextEditingController();
  final Set<int> _expandedIndices = {0};
  List<_FaqEntry> _remoteFaqs = const [];
  String _supportWhatsapp = '62811268717';

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _loadRemoteHelpData();
  }

  Future<void> _loadRemoteHelpData() async {
    final client = widget.apiClient ?? ApiClient(dio: Dio());
    try {
      final faqRes = await client.get('/help/faqs');
      final body = faqRes.data is Map ? faqRes.data as Map : const {};
      final raw = body['data'] is List ? body['data'] as List : const [];
      final loaded = raw
          .whereType<Map>()
          .map(
            (e) => _FaqEntry(
              question: e['question']?.toString().trim() ?? '',
              answer: e['answer']?.toString().trim() ?? '',
            ),
          )
          .where((e) => e.question.isNotEmpty && e.answer.isNotEmpty)
          .toList(growable: false);
      if (mounted && loaded.isNotEmpty) {
        setState(() => _remoteFaqs = loaded);
      }
    } catch (_) {}

    try {
      final cfgRes = await client.get('/app-config');
      final body = cfgRes.data is Map ? cfgRes.data as Map : const {};
      final data = body['data'];
      if (data is Map && data['support_whatsapp'] is String) {
        final digits = (data['support_whatsapp'] as String).replaceAll(
          RegExp(r'[^0-9]'),
          '',
        );
        if (mounted && digits.isNotEmpty) {
          setState(() => _supportWhatsapp = digits);
        }
      }
    } catch (_) {}
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _searchController.dispose();
    super.dispose();
  }

  List<MapEntry<int, _FaqEntry>> get _filteredFaqs {
    final query = _searchController.text.trim().toLowerCase();
    final source = _remoteFaqs.isNotEmpty ? _remoteFaqs : _faqs;
    final entries = source.asMap().entries;
    if (query.isEmpty) {
      return entries.take(4).toList();
    }
    return entries
        .where(
          (e) =>
              e.value.question.toLowerCase().contains(query) ||
              e.value.answer.toLowerCase().contains(query),
        )
        .toList();
  }

  Future<void> _openWhatsAppSupport(bool isPremium) async {
    if (!isPremium) {
      context.push('/subscription');
      return;
    }
    final Uri waUri = Uri.parse('https://wa.me/$_supportWhatsapp');
    if (!await launchUrl(waUri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal membuka WhatsApp')),
        );
      }
    }
  }

  Future<void> _openSupportEmail() async {
    final Uri mailUri = Uri(
      scheme: 'mailto',
      path: 'support@vbat.id',
      queryParameters: const {'subject': 'Bantuan VBAT Ponsel'},
    );
    final launched = await launchUrl(mailUri);
    if (!launched && mounted) {
      Clipboard.setData(const ClipboardData(text: 'support@vbat.id'));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alamat email bantuan disalin: support@vbat.id'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final visibleFaqs = _filteredFaqs;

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
            onPressed: () => context.pop(),
          ),
          title: Text(
            'Pusat Bantuan',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
        ),
        body: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.all(SirkuitSpacing.s16),
          children: [
            SirkuitAdaptiveBody(
              maxWidth: 720,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // --- 1. SearchBar (`13:1196`) ---
                  Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                      border: isDark
                          ? Border.all(color: tokens.borderDefault)
                          : null,
                      boxShadow: SirkuitShadows.card(isDark),
                    ),
                    child: TextField(
                      controller: _searchController,
                      style: SirkuitTypography.bodyMd(tokens.textPrimary),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Cari topik bantuan…',
                        hintStyle: SirkuitTypography.bodyMd(
                          tokens.textTertiary,
                        ),
                        prefixIcon: Icon(
                          Icons.search_rounded,
                          color: tokens.textTertiary,
                          size: 20,
                        ),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: Icon(
                                  Icons.close_rounded,
                                  color: tokens.textTertiary,
                                  size: 18,
                                ),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // --- 2. Chat Pak Tomi (`13:1199`) & Non-premium info (`13:1206`) ---
                  ValueListenableBuilder<bool>(
                    valueListenable: SessionManager.isPremium,
                    builder: (context, isPremium, _) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Material(
                            color: tokens.bgBrand,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                SirkuitSpacing.r16,
                              ),
                              side: isDark
                                  ? BorderSide(color: tokens.borderDefault)
                                  : BorderSide.none,
                            ),
                            child: InkWell(
                              onTap: () => _openWhatsAppSupport(isPremium),
                              borderRadius: BorderRadius.circular(
                                SirkuitSpacing.r16,
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Row(
                                  children: [
                                    const SirkuitIcon(
                                      SirkuitIconName.chat,
                                      size: 28,
                                    ),
                                    const SizedBox(width: SirkuitSpacing.s12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Chat Pak Tomi (WhatsApp)',
                                            style: SirkuitTypography.titleSm(
                                              tokens.textOnBrand,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Khusus member premium/berlangganan',
                                            style: SirkuitTypography.bodySm(
                                              tokens.textOnBrand,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: SirkuitSpacing.s8),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      size: 22,
                                      color: tokens.textOnBrand,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          if (!isPremium) ...[
                            const SizedBox(height: 14),
                            Container(
                              padding: const EdgeInsets.all(SirkuitSpacing.s12),
                              decoration: BoxDecoration(
                                color: tokens.bgMuted,
                                borderRadius: BorderRadius.circular(
                                  SirkuitSpacing.r12,
                                ),
                                border: isDark
                                    ? Border.all(color: tokens.borderDefault)
                                    : null,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.lock_rounded,
                                    size: 20,
                                    color: tokens.textSecondary,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Belum berlangganan? Daftar langganan untuk chat WhatsApp; bantuan umum tetap bisa lewat email.',
                                      style: SirkuitTypography.bodySm(
                                        tokens.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 14),

                  // --- 3. Email Bantuan (`13:1209`) ---
                  Container(
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                      border: isDark
                          ? Border.all(color: tokens.borderDefault)
                          : null,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: tokens.bgSurface,
                      child: InkWell(
                        onTap: _openSupportEmail,
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 56),
                          padding: const EdgeInsets.symmetric(
                            horizontal: SirkuitSpacing.s16,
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
                                child: Text(
                                  'Email bantuan',
                                  style: SirkuitTypography.bodyMd(
                                    tokens.textPrimary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: SirkuitSpacing.s8),
                              Text(
                                'Kirim pesan umum',
                                style: SirkuitTypography.bodySm(
                                  tokens.textTertiary,
                                ),
                              ),
                              const SizedBox(width: SirkuitSpacing.s4),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: tokens.textTertiary,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),

                  // --- 4. Tanya jawab populer (`13:1216`) ---
                  Text(
                    'Tanya jawab populer',
                    style: SirkuitTypography.titleSm(tokens.textPrimary),
                  ),
                  const SizedBox(height: 14),
                  if (visibleFaqs.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: SirkuitStateView(
                        icon: SirkuitIconName.search,
                        hue: SirkuitIconHue.blue,
                        title: 'Topik tidak ditemukan',
                        description:
                            'Coba kata kunci lain atau hubungi tim bantuan melalui email.',
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                        border: isDark
                            ? Border.all(color: tokens.borderDefault)
                            : null,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          for (int i = 0; i < visibleFaqs.length; i++) ...[
                            if (i > 0)
                              Divider(
                                height: 1,
                                thickness: 1,
                                color: tokens.borderDefault,
                              ),
                            _buildFaqItem(
                              tokens,
                              index: visibleFaqs[i].key,
                              faq: visibleFaqs[i].value,
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqItem(
    SirkuitColors tokens, {
    required int index,
    required _FaqEntry faq,
  }) {
    final bool isExpanded = _expandedIndices.contains(index);
    return InkWell(
      onTap: () {
        setState(() {
          if (isExpanded) {
            _expandedIndices.remove(index);
          } else {
            _expandedIndices.add(index);
          }
        });
      },
      child: Padding(
        padding: const EdgeInsets.all(SirkuitSpacing.s16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    faq.question,
                    style: SirkuitTypography.bodyMd(tokens.textPrimary),
                  ),
                ),
                const SizedBox(width: SirkuitSpacing.s8),
                Icon(
                  isExpanded
                      ? Icons.expand_less_rounded
                      : Icons.expand_more_rounded,
                  size: 20,
                  color: tokens.textTertiary,
                ),
              ],
            ),
            if (isExpanded) ...[
              const SizedBox(height: 6),
              Text(
                faq.answer,
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
