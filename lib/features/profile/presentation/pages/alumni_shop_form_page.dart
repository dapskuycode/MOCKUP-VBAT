import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';

/// Lets an alumnus register or change their shop for the alumni directory.
class AlumniShopFormPage extends StatefulWidget {
  final ApiClient? apiClient;
  const AlumniShopFormPage({super.key, this.apiClient});

  @override
  State<AlumniShopFormPage> createState() => _AlumniShopFormPageState();
}

class _AlumniShopFormPageState extends State<AlumniShopFormPage> {
  late final ApiClient _api = widget.apiClient ?? ApiClient(dio: Dio());
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _city = TextEditingController();
  final _whatsapp = TextEditingController();
  final _specialties = TextEditingController();
  bool _public = false;
  Map<String, dynamic>? _shop;
  bool _loading = true;
  bool _failed = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [_name, _address, _city, _whatsapp, _specialties]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    try {
      final res = await _api.get('/user/alumni-shop');
      final data = (res.data as Map)['data'];
      if (!mounted) return;
      if (data != null) _show(Map<String, dynamic>.from(data as Map));
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  void _show(Map<String, dynamic> shop) {
    _shop = shop;
    _name.text = _saved('shop_name');
    _address.text = _saved('address');
    _city.text = _saved('city_name');
    _whatsapp.text = _saved('whatsapp_number');
    _specialties.text = (shop['specialties'] as List? ?? const []).join(', ');
    _public = shop['is_public_opt_in'] == true;
  }

  String _saved(String key) => (_shop?[key] ?? '').toString();

  List<String> get _specialtyList => _specialties.text
      .split(',')
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();

  /// The server sends the shop back to review when one of these changes.
  bool get _needsReview =>
      _name.text.trim() != _saved('shop_name') ||
      _address.text.trim() != _saved('address') ||
      _whatsapp.text.trim() != _saved('whatsapp_number');

  Future<bool> _confirmReview() async {
    final tokens = ThemeManager.tokens(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        title: Text(
          'Konter akan ditinjau ulang',
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
        content: Text(
          'Nama, alamat, atau nomor WhatsApp berubah. Konter tidak tampil di direktori sampai admin menyetujuinya lagi.',
          style: SirkuitTypography.bodyMd(tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Tetap simpan'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    if (_saved('verification_status') == 'approved' &&
        _needsReview &&
        !await _confirmReview()) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving = true);
    final city = _city.text.trim();
    final whatsapp = _whatsapp.text.trim();
    String? error;
    try {
      final res = await _api.put(
        '/user/alumni-shop',
        data: {
          'shop_name': _name.text.trim(),
          'address': _address.text.trim(),
          'city_name': city.isEmpty ? null : city,
          // The server clears the region when it is left out.
          if (city == _saved('city_name')) ...{
            'province_id': _shop?['province_id'],
            'city_id': _shop?['city_id'],
          },
          'whatsapp_number': whatsapp.isEmpty ? null : whatsapp,
          'specialties': _specialtyList,
          'is_public_opt_in': _public,
        },
      );
      final saved = Map<String, dynamic>.from((res.data as Map)['data'] as Map);
      if (!mounted) return;
      _show(saved);
    } on DioException catch (e) {
      error = _validationMessage(e.response?.data);
    } catch (_) {
      error = 'Konter belum tersimpan. Coba lagi.';
    }
    if (!mounted) return;
    setState(() => _saving = false);
    error == null
        ? SirkuitStatePresets.showSuccessSnackBar(context, 'Konter disimpan')
        : SirkuitStatePresets.showErrorSnackBar(context, error);
  }

  static String _validationMessage(Object? body) {
    if (body case {'errors': Map errors} when errors.isNotEmpty) {
      final first = errors.values.first;
      return '${first is List && first.isNotEmpty ? first.first : first}';
    }
    return 'Konter belum tersimpan. Periksa koneksi lalu coba lagi.';
  }

  static String? _length(String? value, int min, int max, String label) {
    final length = (value ?? '').trim().length;
    return length < min || length > max
        ? '$label harus $min–$max karakter'
        : null;
  }

  Widget _buildStatus(SirkuitColors tokens) {
    final rejection = _saved('rejection_reason').trim();
    final (title, note, color) = switch (_saved('verification_status')) {
      '' => (
        'Belum terdaftar',
        'Admin memeriksa konter sebelum tampil di direktori alumni.',
        tokens.textBrand,
      ),
      'approved' => (
        'Terverifikasi',
        'Mengubah nama, alamat, atau nomor WhatsApp membuat konter ditinjau ulang.',
        tokens.textSuccess,
      ),
      'rejected' => (
        'Ditolak admin',
        '${rejection.isEmpty ? '' : 'Alasan: $rejection\n'}Perbaiki nama, alamat, atau nomor WhatsApp, lalu simpan untuk mengajukan lagi.',
        tokens.textDanger,
      ),
      _ => (
        'Menunggu verifikasi admin',
        'Konter tampil di direktori setelah disetujui.',
        tokens.textWarning,
      ),
    };
    return Container(
      padding: const EdgeInsets.all(SirkuitSpacing.s12),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: SirkuitTypography.titleSm(color)),
          const SizedBox(height: 4),
          Text(note, style: SirkuitTypography.bodySm(tokens.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildForm(SirkuitColors tokens) {
    const gap = SizedBox(height: SirkuitSpacing.s16);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(SirkuitSpacing.s16),
      child: SirkuitAdaptiveBody(
        maxWidth: 640,
        padding: EdgeInsets.zero,
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildStatus(tokens),
              gap,
              SirkuitTextField(
                label: 'Nama konter',
                controller: _name,
                validator: (v) => _length(v, 3, 160, 'Nama konter'),
              ),
              gap,
              SirkuitTextField(
                label: 'Alamat',
                controller: _address,
                maxLines: 3,
                validator: (v) => _length(v, 5, 500, 'Alamat'),
              ),
              gap,
              SirkuitTextField(
                label: 'Kota / kabupaten (opsional)',
                controller: _city,
                validator: (v) => _length(v, 0, 120, 'Kota'),
              ),
              gap,
              SirkuitTextField(
                label: 'Nomor WhatsApp (opsional)',
                hintText: '+62 812-3456-7890',
                controller: _whatsapp,
                keyboardType: TextInputType.phone,
                validator: (v) =>
                    RegExp(r'^[0-9+\-\s]{0,30}$').hasMatch((v ?? '').trim())
                    ? null
                    : 'Isi dengan angka, maksimal 30 karakter',
              ),
              gap,
              SirkuitTextField(
                label: 'Keahlian (opsional)',
                hintText: 'iPhone, Ganti LCD, Mati total',
                helperText: 'Pisahkan dengan koma, maksimal 8',
                controller: _specialties,
                validator: (_) => _specialtyList.length > 8
                    ? 'Maksimal 8 keahlian'
                    : _specialtyList.any((s) => s.length > 40)
                    ? 'Setiap keahlian maksimal 40 karakter'
                    : null,
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _public,
                onChanged: (value) => setState(() => _public = value),
                title: Text(
                  'Tampilkan di direktori alumni',
                  style: SirkuitTypography.labelLg(tokens.textPrimary),
                ),
                subtitle: Text(
                  'Nama, alamat, dan nomor WhatsApp konter dapat dilihat semua orang.',
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
              ),
              gap,
              SirkuitButton(
                label: 'Simpan konter',
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        toolbarHeight: 56,
        title: Text(
          'Konter alumni saya',
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _failed
            ? SirkuitStatePresets.serverError(onRetry: _load)
            : _buildForm(tokens),
      ),
    );
  }
}
