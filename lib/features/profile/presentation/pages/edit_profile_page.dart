import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/user_photo.dart';

class EditProfilePage extends StatefulWidget {
  final ApiClient? apiClient;
  final Future<({String name, Uint8List bytes})?> Function()? pickPhoto;
  const EditProfilePage({super.key, this.apiClient, this.pickPhoto});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  bool get _isDark => ThemeManager.isDark(context);
  SirkuitColors get _tokens => ThemeManager.tokens(context);

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late final TextEditingController _waController;
  late final TextEditingController _addressController;
  late final TextEditingController _igController;
  late final TextEditingController _fbController;
  late final TextEditingController _tiktokController;
  late final TextEditingController _ytController;

  DateTime? _selectedBirthDate;
  String? _selectedGender;
  String? _selectedProvinsi;
  String? _selectedKota;
  bool _isSaving = false;
  bool _photoBusy = false;


  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _nameController = TextEditingController(text: SessionManager.userName);
    _emailController = TextEditingController(text: SessionManager.userEmail);
    _phoneController = TextEditingController(text: SessionManager.phone ?? '');
    _waController = TextEditingController(text: SessionManager.whatsapp ?? '');
    _addressController = TextEditingController(
      text: SessionManager.address ?? '',
    );
    _igController = TextEditingController(text: SessionManager.instagram ?? '');
    _fbController = TextEditingController(text: SessionManager.facebook ?? '');
    _tiktokController = TextEditingController(
      text: SessionManager.tiktok ?? '',
    );
    _ytController = TextEditingController(text: SessionManager.youtube ?? '');

    _selectedBirthDate = SessionManager.birthDate;
    // The server stores male/female; older rows may still hold the Indonesian word.
    _selectedGender = switch (SessionManager.gender?.trim().toLowerCase()) {
      'male' || 'laki-laki' => 'male',
      'female' || 'perempuan' => 'female',
      _ => null,
    };
    _selectedProvinsi = SessionManager.province;
    _selectedKota = SessionManager.city;
  }

  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _waController.dispose();
    _addressController.dispose();
    _igController.dispose();
    _fbController.dispose();
    _tiktokController.dispose();
    _ytController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  String _initialsFrom(String name) {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'VB';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts.first[0] + parts[1][0]).toUpperCase();
  }

  String _formatBirthDate(DateTime date) {
    final month = _monthNames[date.month - 1];
    return '${date.day} $month ${date.year}';
  }

  String get _cityRegionSummary {
    final city = (_selectedKota ?? '').trim();
    final province = (_selectedProvinsi ?? '').trim();
    if (city.isNotEmpty && province.isNotEmpty) return '$city, $province';
    if (city.isNotEmpty) return city;
    if (province.isNotEmpty) return province;
    return 'Pilih kota / kabupaten & provinsi';
  }

  Future<void> _pickBirthDate() async {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime(1996, 5, 12),
      firstDate: DateTime(1950),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDark
                ? ColorScheme.dark(
                    primary: tokens.actionPrimary,
                    onPrimary: tokens.actionOnPrimary,
                    surface: tokens.bgSurface,
                    onSurface: tokens.textPrimary,
                  )
                : ColorScheme.light(
                    primary: tokens.actionPrimary,
                    onPrimary: tokens.actionOnPrimary,
                    surface: tokens.bgSurface,
                    onSurface: tokens.textPrimary,
                  ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() => _selectedBirthDate = picked);
    }
  }

  Future<void> _showRegionPickerSheet() async {
    final picked = await showModalBottomSheet<({String? province, String? city})>(
      context: context,
      isScrollControlled: true,
      barrierColor: const Color(0x8C0F141C),
      backgroundColor: Colors.transparent,
      builder: (_) => _RegionPickerSheet(
        api: widget.apiClient ?? ApiClient(dio: Dio()),
        province: _selectedProvinsi,
        city: _selectedKota,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedProvinsi = picked.province;
      _selectedKota = picked.city;
    });
  }

  Future<void> _showDeleteAccountDialog() async {
    final tokens = _tokens;
    final passwordController = TextEditingController();
    // An account made with Google has no password; it confirms with Google.
    final withGoogle = !SessionManager.hasPassword;
    String? errorText;
    bool deleting = false;

    final bool? deleted = await showDialog<bool>(
      context: context,
      barrierDismissible: !deleting,
      builder: (ctx) => _DisposesController(
        controller: passwordController,
        child: StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: tokens.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
            side: BorderSide(color: tokens.borderDefault),
          ),
          title: Text(
            'Hapus akun secara permanen?',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                withGoogle
                    ? 'Seluruh sesi aktif dan lisensi offline akan dicabut. Untuk konfirmasi, pilih lagi akun Google yang terhubung.'
                    : 'Seluruh sesi aktif dan lisensi offline akan dicabut. Masukkan kata sandi saat ini untuk konfirmasi.',
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
              const SizedBox(height: 12),
              if (!withGoogle)
                TextField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Kata sandi saat ini',
                    errorText: errorText,
                  ),
                )
              else if (errorText != null)
                Text(
                  errorText!,
                  style: SirkuitTypography.bodySm(tokens.statusDanger),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: deleting ? null : () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: tokens.statusDanger,
                foregroundColor: Colors.white,
              ),
              onPressed: deleting
                  ? null
                  : () async {
                      final pass = passwordController.text;
                      if (!withGoogle && pass.isEmpty) {
                        setDialogState(
                          () => errorText = 'Masukkan kata sandi saat ini.',
                        );
                        return;
                      }
                      setDialogState(() {
                        deleting = true;
                        errorText = null;
                      });
                      final res = withGoogle
                          ? await SessionManager.deleteAccountWithGoogle()
                          : await SessionManager.deleteAccountWithApi(
                              currentPassword: pass,
                            );
                      if (!ctx.mounted) return;
                      if (res['success'] == true) {
                        Navigator.of(ctx).pop(true);
                      } else {
                        setDialogState(() {
                          deleting = false;
                          errorText = res['cancelled'] == true
                              ? null
                              : (res['message'] as String?) ??
                                    'Gagal menghapus akun.';
                        });
                      }
                    },
              child: Text(deleting ? 'Menghapus...' : 'Hapus Akun'),
            ),
          ],
        ),
      ),
      ),
    );

    if (deleted == true && mounted) {
      context.go('/login');
    }
  }

  static Future<({String name, Uint8List bytes})?> _pickFromGallery() async {
    final files = await FilePicker.pickFiles(type: FileType.image);
    if (files.isEmpty) return null;
    return (name: files.first.name, bytes: await files.first.readAsBytes());
  }

  void _showMessage(String message) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(message)));

  Future<void> _uploadPhoto() async {
    final ({String name, Uint8List bytes})? photo;
    try {
      photo = await (widget.pickPhoto ?? _pickFromGallery)();
    } catch (_) {
      if (mounted) _showMessage('Foto tidak dapat dibaca. Pilih foto lain.');
      return;
    }
    if (photo == null || !mounted) return;
    final extension = photo.name.split('.').last.toLowerCase();
    if (!const ['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
      _showMessage('Gunakan foto JPG, PNG, atau WEBP.');
      return;
    }
    if (photo.bytes.length > 2 * 1024 * 1024) {
      _showMessage('Ukuran foto maksimal 2 MB.');
      return;
    }
    final form = FormData.fromMap({
      'avatar': MultipartFile.fromBytes(photo.bytes, filename: photo.name),
    });
    await _changePhoto('Foto profil diperbarui.', (dio) async {
      final res = await dio.post<dynamic>(
        '/user/avatar',
        data: form,
        // A photo takes longer than the usual request on a slow connection.
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      return res.data['data']['avatar_url'] as String;
    });
  }

  Future<void> _deletePhoto() =>
      _changePhoto('Foto profil dihapus.', (dio) async {
        await dio.delete<dynamic>('/user/avatar');
        return '';
      });

  /// Keeps the old photo until the server has confirmed the new state.
  Future<void> _changePhoto(
    String success,
    Future<String> Function(Dio dio) request,
  ) async {
    if (_photoBusy) return;
    setState(() => _photoBusy = true);
    final version = SessionManager.sessionVersion;
    var message = success;
    try {
      final url = await request((widget.apiClient ?? ApiClient(dio: Dio())).dio);
      if (version != SessionManager.sessionVersion) return;
      SessionManager.avatarUrlNotifier.value = url;
    } catch (e) {
      final response = e is DioException ? e.response : null;
      final body = response?.data;
      final errors = body is Map ? body['errors'] : null;
      message = switch (response?.statusCode) {
        404 => 'Foto profil belum tersedia di server.',
        413 => 'Ukuran foto maksimal 2 MB.',
        422 when errors is Map && errors['avatar'] is List =>
          '${(errors['avatar'] as List).firstOrNull}',
        _ => 'Foto belum dapat disimpan. Periksa koneksi dan coba lagi.',
      };
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
    if (mounted) _showMessage(message);
  }

  /// Sheet pilih foto profil (`P9` Figma `89:5607`).
  void _showPhotoPickerSheet() {
    final tokens = _tokens;
    final options = [
      (SirkuitIconName.box, SirkuitIconHue.sky, 'Galeri', _uploadPhoto),
      if (SessionManager.avatarUrlNotifier.value.isNotEmpty)
        (
          SirkuitIconName.logout,
          SirkuitIconHue.orange,
          'Hapus foto',
          _deletePhoto,
        ),
    ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      barrierColor: const Color(0x8C0F141C),
      backgroundColor: Colors.transparent,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (ctx) {
        final bool isDark = ThemeManager.isDark(ctx);
        final double bottomPad =
            (MediaQuery.paddingOf(ctx).bottom + 16).clamp(34.0, 64.0);
        return Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            border: isDark
                ? Border(top: BorderSide(color: tokens.borderDefault))
                : null,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(SirkuitSpacing.r24),
            ),
          ),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.fromLTRB(20, 10, 20, bottomPad),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                Text(
                  'Ganti foto profil',
                  style: SirkuitTypography.titleMd(
                    tokens.textPrimary,
                  ).copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < options.length; i++) ...[
                        if (i > 0) const SizedBox(width: SirkuitSpacing.s12),
                        Expanded(
                          child: _buildPhotoOptionCard(
                            tokens,
                            icon: options[i].$1,
                            hue: options[i].$2,
                            label: options[i].$3,
                            onTap: () {
                              Navigator.of(ctx).pop();
                              options[i].$4();
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                Text(
                  'Foto tampil di Akun dan KTA. Gunakan JPG, PNG, atau WEBP maksimal 2 MB.',
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildPhotoOptionCard(
    SirkuitColors tokens, {
    required SirkuitIconName icon,
    required SirkuitIconHue hue,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: tokens.bgMuted,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        side: _isDark
            ? BorderSide(color: tokens.borderDefault)
            : BorderSide.none,
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SirkuitIconTile(
                icon: icon,
                hue: hue,
                size: SirkuitIconTileSize.s48,
              ),
              const SizedBox(height: SirkuitSpacing.s8),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.labelLg(
                  tokens.textPrimary,
                ).copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveProfile() async {
    if (_isSaving) return;
    final updatedName = _nameController.text.trim();
    if (updatedName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Nama Lengkap wajib diisi'),
          backgroundColor: _tokens.statusDanger,
        ),
      );
      return;
    }

    final phone = _phoneController.text.trim();
    final wa = _waController.text.trim();
    final address = _addressController.text.trim();
    final ig = _igController.text.trim();
    final fb = _fbController.text.trim();
    final tiktok = _tiktokController.text.trim();
    final yt = _ytController.text.trim();

    setState(() => _isSaving = true);

    final synced = await SessionManager.syncProfileToBackend(
      name: updatedName,
      birthDate: _selectedBirthDate,
      gender: _selectedGender,
      phone: phone.isNotEmpty ? phone : null,
      whatsapp: wa.isNotEmpty ? wa : null,
      address: address.isNotEmpty ? address : null,
      province: _selectedProvinsi,
      city: _selectedKota,
      instagram: ig.isNotEmpty ? ig : null,
      facebook: fb.isNotEmpty ? fb : null,
      tiktok: tiktok.isNotEmpty ? tiktok : null,
      youtube: yt.isNotEmpty ? yt : null,
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!synced) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Profil belum dapat dikonfirmasi tersimpan. Periksa koneksi dan coba kembali.',
          ),
        ),
      );
      return;
    }

    if (SessionManager.isProfileComplete) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('✓ Profil lengkap berhasil disimpan!'),
          backgroundColor: _tokens.statusSuccess,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Perubahan disimpan. Lengkapi semua kolom bertanda * agar profil lengkap!',
          ),
          backgroundColor: _tokens.statusWarning,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = _tokens;
    final bool isDark = _isDark;
    final String initials = _initialsFrom(_nameController.text);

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
            'Edit Profil',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: TextButton(
                onPressed: _isSaving ? null : _saveProfile,
                child: Text(
                  'Simpan',
                  style: SirkuitTypography.labelLg(tokens.textBrand),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            border: Border(
              top: BorderSide(color: tokens.borderDefault, width: 1),
            ),
          ),
          padding: EdgeInsets.fromLTRB(
            SirkuitSpacing.s16,
            SirkuitSpacing.s16,
            SirkuitSpacing.s16,
            SirkuitSpacing.s16 + MediaQuery.of(context).viewPadding.bottom,
          ),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SirkuitButton(
                label: 'Simpan perubahan',
                isLoading: _isSaving,
                onPressed: _saveProfile,
              ),
            ),
          ),
        ),
        body: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: SirkuitAdaptiveBody(
            maxWidth: 640,
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- 1. Foto Profil (`90:5435`) ---
                InkWell(
                  onTap: _photoBusy ? null : _showPhotoPickerSheet,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: tokens.textBrand,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          clipBehavior: Clip.antiAlias,
                          child: _photoBusy
                              ? CircularProgressIndicator(color: tokens.bgSurface)
                              : UserPhoto(
                                  initials: Text(
                                    initials,
                                    style: SirkuitTypography.titleLg(
                                      tokens.bgSurface,
                                    ).copyWith(fontWeight: FontWeight.w700),
                                  ),
                                ),
                        ),
                        const SizedBox(width: 14),
                        Text(
                          'Ganti foto',
                          style: SirkuitTypography.labelLg(
                            tokens.textBrand,
                          ).copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // --- 2. Peringatan Sertifikat (`12:1168`) ---
                Container(
                  padding: const EdgeInsets.all(SirkuitSpacing.s12),
                  decoration: BoxDecoration(
                    color: tokens.bgPromoSubtle,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                    border: isDark
                        ? Border.all(
                            color: tokens.statusWarning.withValues(alpha: 0.3),
                          )
                        : null,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 22,
                        color: tokens.textWarning,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Pastikan data benar. Nama dan tanggal lahir dicetak permanen di sertifikat dan KTA, dan tidak bisa diubah setelah sertifikat terbit.',
                          style: SirkuitTypography.bodySm(tokens.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // --- 3. DATA PRIBADI (`12:1171`) ---
                Text(
                  'DATA PRIBADI',
                  style: SirkuitTypography.labelMd(tokens.textSecondary),
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  label: 'Nama lengkap (untuk sertifikat)',
                  controller: _nameController,
                  helper: 'Sesuai KTP',
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 14),
                _buildTappableField(
                  label: 'Tanggal lahir',
                  value: _selectedBirthDate != null
                      ? _formatBirthDate(_selectedBirthDate!)
                      : 'Pilih tanggal lahir',
                  isPlaceholder: _selectedBirthDate == null,
                  onTap: _pickBirthDate,
                ),
                const SizedBox(height: 14),
                _DropdownField(
                  label: 'Jenis kelamin',
                  hint: 'Pilih jenis kelamin',
                  items: const ['male', 'female'],
                  labels: const {'male': 'Laki-laki', 'female': 'Perempuan'},
                  selected: _selectedGender,
                  onChanged: (val) => setState(() => _selectedGender = val),
                ),
                const SizedBox(height: 14),
                _buildTappableField(
                  label: 'Kota / kabupaten',
                  value: _cityRegionSummary,
                  isPlaceholder:
                      (_selectedKota ?? '').isEmpty &&
                      (_selectedProvinsi ?? '').isEmpty,
                  onTap: _showRegionPickerSheet,
                ),
                const SizedBox(height: 14),

                // --- 4. INFORMASI KONTAK (`12:1192`) ---
                Text(
                  'INFORMASI KONTAK',
                  style: SirkuitTypography.labelMd(tokens.textSecondary),
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  label: 'Nomor WhatsApp',
                  controller: _waController,
                  hint: '+62 812-3456-7890',
                  helper: 'Gunakan kode negara 62',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  label: 'Email',
                  controller: _emailController,
                  readOnly: true,
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  label: 'Nomor telepon',
                  controller: _phoneController,
                  hint: '+62 812-3456-7890',
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 14),
                _buildTextField(
                  label: 'Alamat lengkap',
                  controller: _addressController,
                  hint: 'Masukkan alamat lengkap',
                  maxLines: 3,
                ),
                const SizedBox(height: 14),

                // --- 5. MEDIA SOSIAL ---
                Text(
                  'MEDIA SOSIAL',
                  style: SirkuitTypography.labelMd(tokens.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'Instagram',
                        controller: _igController,
                        hint: '@namapengguna',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTextField(
                        label: 'Facebook',
                        controller: _fbController,
                        hint: 'URL profil',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: _buildTextField(
                        label: 'TikTok',
                        controller: _tiktokController,
                        hint: '@namapengguna',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildTextField(
                        label: 'YouTube',
                        controller: _ytController,
                        hint: 'URL channel',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                _buildTappableField(
                  label: 'Konter alumni',
                  value: 'Atur konter dan direktori alumni',
                  isPlaceholder: false,
                  onTap: () => context.push('/alumni-shop-form'),
                ),
                const SizedBox(height: 18),

                // --- 6. Hapus akun saya (`12:1203`) ---
                InkWell(
                  onTap: _showDeleteAccountDialog,
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.delete_forever_rounded,
                          size: 20,
                          color: tokens.textDanger,
                        ),
                        const SizedBox(width: SirkuitSpacing.s8),
                        Text(
                          'Hapus akun saya',
                          style: SirkuitTypography.labelLg(tokens.textDanger),
                        ),
                      ],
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

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    String? hint,
    String? helper,
    bool readOnly = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    ValueChanged<String>? onChanged,
  }) {
    final tokens = _tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SirkuitTypography.labelMd(tokens.textSecondary)),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          readOnly: readOnly,
          maxLines: maxLines,
          keyboardType: keyboardType,
          onChanged: onChanged,
          style: SirkuitTypography.bodyMd(
            readOnly ? tokens.textSecondary : tokens.textPrimary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: SirkuitTypography.bodyMd(tokens.textTertiary),
            filled: true,
            fillColor: readOnly ? tokens.bgMuted : tokens.bgSurface,
            contentPadding: EdgeInsets.symmetric(
              horizontal: 14,
              vertical: maxLines > 1 ? 12 : 13,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.borderInput),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.borderInput),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              borderSide: BorderSide(color: tokens.actionPrimary, width: 1.5),
            ),
          ),
        ),
        if (helper != null && helper.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(helper, style: SirkuitTypography.bodySm(tokens.textTertiary)),
        ],
      ],
    );
  }

  Widget _buildTappableField({
    required String label,
    required String value,
    required bool isPlaceholder,
    required VoidCallback onTap,
  }) {
    final tokens = _tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SirkuitTypography.labelMd(tokens.textSecondary)),
        const SizedBox(height: 6),
        Material(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
                border: Border.all(color: tokens.borderInput),
              ),
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SirkuitTypography.bodyMd(
                  isPlaceholder ? tokens.textTertiary : tokens.textPrimary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String label;
  final String hint;
  final List<String> items;
  final String? selected;
  final ValueChanged<String?> onChanged;

  /// Shown instead of the value itself, when given.
  final Map<String, String> labels;

  const _DropdownField({
    required this.label,
    required this.hint,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.labels = const {},
  });

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final selected = this.selected;
    final effectiveItems = List<String>.from(items);
    if (selected != null &&
        selected.isNotEmpty &&
        !effectiveItems.contains(selected)) {
      effectiveItems.insert(0, selected);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SirkuitTypography.labelMd(tokens.textSecondary)),
        const SizedBox(height: 6),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: Border.all(color: tokens.borderInput),
          ),
          alignment: Alignment.center,
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              dropdownColor: tokens.bgSurface,
              isExpanded: true,
              value: (selected != null && effectiveItems.contains(selected))
                  ? selected
                  : null,
              hint: Text(
                hint,
                style: SirkuitTypography.bodyMd(tokens.textTertiary),
              ),
              icon: Icon(
                Icons.keyboard_arrow_down_rounded,
                color: tokens.textTertiary,
              ),
              items: effectiveItems
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item,
                      child: Text(
                        labels[item] ?? item,
                        style: SirkuitTypography.bodyMd(tokens.textPrimary),
                      ),
                    ),
                  )
                  .toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}

/// Province and city from the server; it offers nothing the server did not send.
class _RegionPickerSheet extends StatefulWidget {
  final ApiClient api;
  final String? province;
  final String? city;

  const _RegionPickerSheet({required this.api, this.province, this.city});

  @override
  State<_RegionPickerSheet> createState() => _RegionPickerSheetState();
}

class _RegionPickerSheetState extends State<_RegionPickerSheet> {
  late String? _province = widget.province;
  late String? _city = widget.city;
  Map<String, int> _provinces = const {};
  List<String> _cities = const [];
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<Map<String, int>> _fetch(String path) async {
    final res = await widget.api.get(path);
    return {
      for (final row in (res.data['data'] as List).cast<Map>())
        row['name'].toString().trim(): (row['id'] as num).toInt(),
    };
  }

  /// Loads the provinces once and the cities of the chosen province.
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _failed = false;
    });
    final province = _province;
    var cities = const <String>[];
    var failed = false;
    try {
      if (_provinces.isEmpty) _provinces = await _fetch('/regions/provinces');
      final id = _provinces[province];
      if (id != null) {
        cities = (await _fetch('/regions/cities/$id')).keys.toList();
      }
      failed = _provinces.isEmpty;
    } catch (_) {
      failed = true;
    }
    // Another province was chosen meanwhile.
    if (!mounted || province != _province) return;
    setState(() {
      _cities = cities;
      _failed = failed;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        border: ThemeManager.isDark(context)
            ? Border(top: BorderSide(color: tokens.borderDefault))
            : null,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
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
            Text(
              'Kota / kabupaten & provinsi',
              style: SirkuitTypography.titleMd(tokens.textPrimary),
            ),
            const SizedBox(height: SirkuitSpacing.s16),
            if (_failed) ...[
              Text(
                'Daftar wilayah belum dapat dimuat. Periksa koneksi lalu coba lagi.',
                style: SirkuitTypography.bodyMd(tokens.textSecondary),
              ),
              const SizedBox(height: SirkuitSpacing.s20),
              SirkuitButton(label: 'Coba lagi', onPressed: _load),
            ] else ...[
              _DropdownField(
                label: 'Provinsi',
                hint: _provinces.isEmpty ? 'Memuat…' : 'Pilih provinsi',
                items: _provinces.keys.toList(),
                selected: _province,
                onChanged: (value) {
                  _province = value;
                  _city = null;
                  _cities = const [];
                  _load();
                },
              ),
              const SizedBox(height: SirkuitSpacing.s12),
              _DropdownField(
                label: 'Kota / kabupaten',
                hint: _loading ? 'Memuat…' : 'Pilih kota / kabupaten',
                items: _cities,
                selected: _city,
                onChanged: (value) => setState(() => _city = value),
              ),
              const SizedBox(height: SirkuitSpacing.s20),
              SirkuitButton(
                label: 'Terapkan wilayah',
                onPressed: () => Navigator.of(
                  context,
                ).pop((province: _province, city: _city)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Disposes the dialog's controller only when the dialog is gone, after its
/// closing animation; disposing it when showDialog returns broke that animation.
class _DisposesController extends StatefulWidget {
  final TextEditingController controller;
  final Widget child;
  const _DisposesController({required this.controller, required this.child});

  @override
  State<_DisposesController> createState() => _DisposesControllerState();
}

class _DisposesControllerState extends State<_DisposesController> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
