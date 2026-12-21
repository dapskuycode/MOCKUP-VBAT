import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';

/// Halaman Buat Postingan Pusat Informasi satu arah (khusus Super Admin).
class CreateThreadPage extends StatefulWidget {
  final InfoRepository? repository;

  const CreateThreadPage({super.key, this.repository});

  @override
  State<CreateThreadPage> createState() => _CreateThreadPageState();
}

class _CreateThreadPageState extends State<CreateThreadPage> {
  late final InfoRepository _repository;
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _bodyController = TextEditingController();
  final _ctaLabelController = TextEditingController();
  final _externalUrlController = TextEditingController();
  final _whatsappController = TextEditingController();

  String _selectedCategory = InfoRepository.categories.first;
  bool _isFeaturedPopup = false;
  bool _submitting = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? InfoRepository();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _ctaLabelController.dispose();
    _externalUrlController.dispose();
    _whatsappController.dispose();
    super.dispose();
  }

  Future<void> _publish() async {
    setState(() => _serverError = null);
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      await _repository.createInfo(
        title: _titleController.text,
        category: _selectedCategory,
        body: _bodyController.text,
        ctaLabel: _ctaLabelController.text,
        externalUrl: _externalUrlController.text,
        whatsappNumber: _whatsappController.text,
        isFeaturedPopup: _isFeaturedPopup,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Informasi berhasil dipublikasikan.')),
      );
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go('/main');
      }
    } on DioException catch (e) {
      if (!mounted) return;
      final dynamic raw = e.response?.data;
      String msg = 'Gagal mempublikasikan informasi.';
      if (raw is Map && raw['message'] is String) {
        msg = raw['message'] as String;
      } else if (e.response?.statusCode == 403) {
        msg = 'Akses ditolak. Hanya Super Admin yang dapat mempublikasikan informasi.';
      }
      setState(() {
        _serverError = msg;
        _submitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _serverError = 'Terjadi kesalahan jaringan. Coba lagi.';
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final isDark = ThemeManager.isDark(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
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
            icon: Icon(Icons.close_rounded, color: tokens.textPrimary),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Text(
            'Buat Postingan Informasi',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            TextButton(
              onPressed: _submitting ? null : _publish,
              child: Text(
                _submitting ? 'Mengirim...' : 'Publikasikan',
                style: SirkuitTypography.labelLg(tokens.textBrand),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Container(height: 1, color: tokens.borderDefault),
          ),
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SirkuitSpacing.s16),
            child: SirkuitAdaptiveBody(
              maxWidth: 720,
              padding: EdgeInsets.zero,
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_serverError != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: tokens.statusDanger.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          _serverError!,
                          style: SirkuitTypography.bodySm(tokens.statusDanger),
                        ),
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                    ],
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                        border: Border.all(color: tokens.borderDefault),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kategori Informasi',
                            style: SirkuitTypography.labelMd(
                              tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: InfoRepository.categories
                                .map(
                                  (cat) => SirkuitChip(
                                    label: cat,
                                    selected: _selectedCategory == cat,
                                    onTap: () => setState(
                                      () => _selectedCategory = cat,
                                    ),
                                  ),
                                )
                                .toList(growable: false),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _titleController,
                            decoration: const InputDecoration(
                              labelText: 'Judul informasi',
                              hintText:
                                  'Contoh: Live Bedah Skema iPhone di YouTube',
                            ),
                            validator: (v) {
                              if (v == null || v.trim().length < 4) {
                                return 'Judul minimal 4 karakter.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _bodyController,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              labelText: 'Isi informasi',
                              hintText:
                                  'Tulis detail pengumuman, jadwal, atau arahan untuk pengguna...',
                              alignLabelWithHint: true,
                            ),
                            validator: (v) {
                              if (v == null || v.trim().length < 10) {
                                return 'Isi informasi minimal 10 karakter.';
                              }
                              return null;
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                        border: Border.all(color: tokens.borderDefault),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tautan Eksternal (Opsional)',
                            style: SirkuitTypography.titleSm(
                              tokens.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Arahkan pengguna ke Facebook, YouTube, formulir, atau situs resmi (wajib https://).',
                            style: SirkuitTypography.bodySm(
                              tokens.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _externalUrlController,
                            keyboardType: TextInputType.url,
                            decoration: const InputDecoration(
                              labelText: 'URL Tautan (https://...)',
                              hintText: 'https://youtube.com/...',
                            ),
                            validator: (v) {
                              final raw = v?.trim() ?? '';
                              if (raw.isEmpty) return null;
                              final uri = Uri.tryParse(raw);
                              if (uri == null ||
                                  uri.scheme != 'https' ||
                                  uri.host.isEmpty) {
                                return 'Tautan wajib menggunakan URL https:// yang valid.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _ctaLabelController,
                            decoration: const InputDecoration(
                              labelText: 'Label tombol tautan (opsional)',
                              hintText: 'Contoh: Tonton di YouTube',
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _whatsappController,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: 'Nomor WhatsApp CTA (opsional)',
                              hintText: AppConfigStore.communityWhatsapp,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Material(
                            type: MaterialType.transparency,
                            child: SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              value: _isFeaturedPopup,
                              onChanged: (v) =>
                                  setState(() => _isFeaturedPopup = v),
                              title: Text(
                                'Tampilkan di Pop-up Info Beranda',
                                style: SirkuitTypography.bodyMd(
                                  tokens.textPrimary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SirkuitButton(
                      label: _submitting
                          ? 'Mempublikasikan...'
                          : 'Publikasikan Informasi',
                      onPressed: _submitting ? null : _publish,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
