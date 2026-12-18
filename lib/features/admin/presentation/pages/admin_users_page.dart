import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/features/admin/data/repositories/admin_user_repository.dart';

class AdminUsersPage extends StatefulWidget {
  final AdminUserRepository? repository;

  const AdminUsersPage({super.key, this.repository});

  @override
  State<AdminUsersPage> createState() => _AdminUsersPageState();
}

class _AdminUsersPageState extends State<AdminUsersPage> {
  late final AdminUserRepository _repository;
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  String _selectedRole = '';
  bool _isLoading = true;
  String? _errorMessage;
  List<AdminUserRecord> _users = const [];
  int _total = 0;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? AdminUserRepository();
    _loadUsers();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final result = await _repository.listUsers(
        search: _searchController.text,
        role: _selectedRole,
      );
      if (!mounted) return;
      setState(() {
        _users = result.items;
        _total = result.total;
        _isLoading = false;
      });
    } on AdminUserApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat daftar pengguna.';
        _isLoading = false;
      });
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), _loadUsers);
  }

  Future<void> _openUserForm({AdminUserRecord? existing}) async {
    final bool? saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AdminUserFormSheet(
        repository: _repository,
        existing: existing,
      ),
    );
    if (saved == true && mounted) {
      await _loadUsers();
    }
  }

  Future<void> _openGrantMembership(AdminUserRecord user) async {
    final bool? granted = await showDialog<bool>(
      context: context,
      builder: (_) => _GrantMembershipDialog(
        repository: _repository,
        user: user,
      ),
    );
    if (granted == true && mounted) {
      await _loadUsers();
    }
  }

  Future<void> _confirmDelete(AdminUserRecord user) async {
    if (user.id == SessionManager.userId) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Super Admin tidak dapat menghapus akunnya sendiri.'),
        ),
      );
      return;
    }

    final tokens = ThemeManager.tokens(context);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
          side: BorderSide(color: tokens.borderDefault),
        ),
        title: Text(
          'Hapus pengguna?',
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
        content: Text(
          'Akun ${user.name} (${user.email}) akan dihapus permanen beserta sesi aktifnya.',
          style: SirkuitTypography.bodyMd(tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: tokens.statusDanger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _repository.deleteUser(user.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Pengguna ${user.name} berhasil dihapus.')),
      );
      await _loadUsers();
    } on AdminUserApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message)),
      );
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
          titleSpacing: 4,
          title: Text(
            'Manajemen Pengguna',
            style: SirkuitTypography.titleSm(tokens.textPrimary),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: SirkuitSpacing.s12),
              child: TextButton.icon(
                onPressed: () => _openUserForm(),
                icon: Icon(
                  Icons.person_add_alt_1_rounded,
                  size: 18,
                  color: tokens.textBrand,
                ),
                label: Text(
                  'Tambah User',
                  style: SirkuitTypography.labelMd(tokens.textBrand),
                ),
              ),
            ),
          ],
          bottom: isDark
              ? PreferredSize(
                  preferredSize: const Size.fromHeight(1),
                  child: Container(height: 1, color: tokens.borderDefault),
                )
              : null,
        ),
        body: SafeArea(
          top: false,
          child: SirkuitAdaptiveBody(
            maxWidth: 920,
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 44,
                        decoration: BoxDecoration(
                          color: tokens.bgSurface,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r12,
                          ),
                          border: Border.all(color: tokens.borderInput),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: 20,
                              color: tokens.textTertiary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: _onSearchChanged,
                                style: SirkuitTypography.bodyMd(
                                  tokens.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  isDense: true,
                                  border: InputBorder.none,
                                  hintText: 'Cari nama, email, atau nomor HP',
                                  hintStyle: SirkuitTypography.bodyMd(
                                    tokens.textTertiary,
                                  ),
                                ),
                              ),
                            ),
                            if (_searchController.text.isNotEmpty)
                              GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  _loadUsers();
                                },
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: tokens.textTertiary,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            SirkuitChip(
                              label: 'Semua ($_total)',
                              selected: _selectedRole.isEmpty,
                              onTap: () {
                                setState(() => _selectedRole = '');
                                _loadUsers();
                              },
                            ),
                            for (final role in AdminUserRecord.allowedRoles) ...[
                              const SizedBox(width: 8),
                              SirkuitChip(
                                label: AdminUserRecord.roleLabel(role),
                                selected: _selectedRole == role,
                                onTap: () {
                                  setState(() => _selectedRole = role);
                                  _loadUsers();
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: _isLoading
                      ? const Center(child: CircularProgressIndicator())
                      : _errorMessage != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _errorMessage!,
                                  textAlign: TextAlign.center,
                                  style: SirkuitTypography.bodyMd(
                                    tokens.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                SirkuitButton(
                                  label: 'Coba lagi',
                                  expand: false,
                                  onPressed: _loadUsers,
                                ),
                              ],
                            ),
                          ),
                        )
                      : _users.isEmpty
                      ? Center(
                          child: Text(
                            'Belum ada pengguna yang sesuai filter.',
                            style: SirkuitTypography.bodyMd(
                              tokens.textSecondary,
                            ),
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadUsers,
                          child: ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                            itemCount: _users.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (_, index) =>
                                _buildUserCard(_users[index], tokens, isDark),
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

  Widget _buildUserCard(
    AdminUserRecord user,
    SirkuitColors tokens,
    bool isDark,
  ) {
    final bool isSelf = user.id == SessionManager.userId;
    final bool hasActiveKta = user.membershipStatus == 'active';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: tokens.bgBrandSubtle,
                child: Text(
                  user.name.isNotEmpty ? user.name[0].toUpperCase() : 'U',
                  style: SirkuitTypography.titleSm(tokens.textBrand),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.titleSm(tokens.textPrimary),
                    ),
                    Text(
                      user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: user.role == 'super_admin'
                      ? tokens.statusDanger.withValues(alpha: 0.14)
                      : tokens.bgBrandSubtle,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  AdminUserRecord.roleLabel(user.role),
                  style: SirkuitTypography.labelSm(
                    user.role == 'super_admin'
                        ? tokens.statusDanger
                        : tokens.textBrand,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (user.phone != null && user.phone!.isNotEmpty)
                Text(
                  user.phone!,
                  style: SirkuitTypography.bodySm(tokens.textTertiary),
                ),
              if (hasActiveKta)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.statusSuccess.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'KTA Aktif${user.membershipNumber != null ? ' · ${user.membershipNumber}' : ''}',
                    style: SirkuitTypography.labelSm(tokens.textSuccess),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(height: 1, color: tokens.borderDefault),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: () => _openUserForm(existing: user),
                icon: Icon(Icons.edit_rounded, size: 16, color: tokens.textBrand),
                label: Text(
                  'Edit',
                  style: SirkuitTypography.labelMd(tokens.textBrand),
                ),
              ),
              TextButton.icon(
                onPressed: () => _openGrantMembership(user),
                icon: const SirkuitIcon(SirkuitIconName.crown, size: 16),
                label: Text(
                  'Aktifkan Membership',
                  style: SirkuitTypography.labelMd(tokens.textPrimary),
                ),
              ),
              if (!isSelf)
                TextButton.icon(
                  onPressed: () => _confirmDelete(user),
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 16,
                    color: tokens.statusDanger,
                  ),
                  label: Text(
                    'Hapus',
                    style: SirkuitTypography.labelMd(tokens.statusDanger),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AdminUserFormSheet extends StatefulWidget {
  final AdminUserRepository repository;
  final AdminUserRecord? existing;

  const _AdminUserFormSheet({required this.repository, this.existing});

  @override
  State<_AdminUserFormSheet> createState() => _AdminUserFormSheetState();
}

class _AdminUserFormSheetState extends State<_AdminUserFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController =
      TextEditingController();

  late String _role;
  bool _submitting = false;
  String? _serverError;
  Map<String, String> _fieldErrors = const {};

  bool get _isEdit => widget.existing != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.existing?.name ?? '');
    _emailController = TextEditingController(
      text: widget.existing?.email ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.existing?.phone ?? '',
    );
    _role = widget.existing?.role ?? 'student';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _serverError = null;
      _fieldErrors = const {};
    });
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    try {
      if (_isEdit) {
        await widget.repository.updateUser(
          widget.existing!.id,
          name: _nameController.text,
          email: _emailController.text,
          role: _role,
          phone: _phoneController.text,
          password: _passwordController.text,
          passwordConfirmation: _confirmPasswordController.text,
        );
      } else {
        await widget.repository.createUser(
          name: _nameController.text,
          email: _emailController.text,
          password: _passwordController.text,
          passwordConfirmation: _confirmPasswordController.text,
          role: _role,
          phone: _phoneController.text,
        );
      }
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AdminUserApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _serverError = e.message;
        _fieldErrors = e.fieldErrors;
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

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(SirkuitSpacing.r24),
          ),
          border: isDark
              ? Border(top: BorderSide(color: tokens.borderDefault))
              : null,
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _isEdit ? 'Edit Pengguna' : 'Tambah Pengguna Baru',
                          style: SirkuitTypography.titleMd(tokens.textPrimary),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: Icon(
                          Icons.close_rounded,
                          color: tokens.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (_serverError != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: tokens.statusDanger.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _serverError!,
                        style: SirkuitTypography.bodySm(tokens.statusDanger),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Nama lengkap',
                      errorText: _fieldErrors['name'],
                    ),
                    validator: (v) {
                      if (v == null || v.trim().length < 2) {
                        return 'Nama minimal 2 karakter.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      errorText: _fieldErrors['email'],
                    ),
                    validator: (v) {
                      final email = v?.trim() ?? '';
                      if (email.isEmpty ||
                          !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                              .hasMatch(email)) {
                        return 'Masukkan alamat email yang valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _role,
                    decoration: InputDecoration(
                      labelText: 'Role pengguna',
                      errorText: _fieldErrors['role'],
                    ),
                    items: AdminUserRecord.allowedRoles
                        .map(
                          (role) => DropdownMenuItem(
                            value: role,
                            child: Text(AdminUserRecord.roleLabel(role)),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (val) {
                      if (val != null) setState(() => _role = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Nomor HP (opsional)',
                      errorText: _fieldErrors['phone'],
                    ),
                    validator: (v) {
                      final phone = v?.trim() ?? '';
                      if (phone.isNotEmpty &&
                          !RegExp(r'^[0-9+\-\s()]{8,30}$').hasMatch(phone)) {
                        return 'Format nomor HP tidak valid.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: _isEdit
                          ? 'Kata sandi baru (opsional)'
                          : 'Kata sandi',
                      errorText: _fieldErrors['password'],
                    ),
                    validator: (v) {
                      final pass = v ?? '';
                      if (!_isEdit && pass.isEmpty) {
                        return 'Kata sandi wajib diisi.';
                      }
                      if (pass.isNotEmpty &&
                          (pass.length < 8 ||
                              !RegExp(r'[A-Za-z]').hasMatch(pass) ||
                              !RegExp(r'[0-9]').hasMatch(pass))) {
                        return 'Minimal 8 karakter dengan kombinasi huruf & angka.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Konfirmasi kata sandi',
                    ),
                    validator: (v) {
                      if (_passwordController.text.isNotEmpty &&
                          v != _passwordController.text) {
                        return 'Konfirmasi kata sandi tidak cocok.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SirkuitButton(
                    label: _submitting
                        ? 'Menyimpan...'
                        : (_isEdit ? 'Simpan Perubahan' : 'Tambahkan User'),
                    onPressed: _submitting ? null : _submit,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GrantMembershipDialog extends StatefulWidget {
  final AdminUserRepository repository;
  final AdminUserRecord user;

  const _GrantMembershipDialog({required this.repository, required this.user});

  @override
  State<_GrantMembershipDialog> createState() => _GrantMembershipDialogState();
}

class _GrantMembershipDialogState extends State<_GrantMembershipDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  String _purchaseType = 'manual_alumni';
  int? _durationMonths = 12;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await widget.repository.grantMembership(
        widget.user.id,
        purchaseType: _purchaseType,
        durationMonths: _durationMonths,
        reason: _reasonController.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on AdminUserApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    return AlertDialog(
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        side: BorderSide(color: tokens.borderDefault),
      ),
      title: Text(
        'Aktivasi Membership Manual',
        style: SirkuitTypography.titleSm(tokens.textPrimary),
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pengguna: ${widget.user.name}',
                style: SirkuitTypography.bodySm(tokens.textSecondary),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: SirkuitTypography.bodySm(tokens.statusDanger),
                ),
              ],
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _purchaseType,
                decoration: const InputDecoration(labelText: 'Jenis paket'),
                items: const [
                  DropdownMenuItem(
                    value: 'manual_alumni',
                    child: Text('Alumni Offline (Manual)'),
                  ),
                  DropdownMenuItem(value: 'android', child: Text('Kelas Android')),
                  DropdownMenuItem(value: 'iphone', child: Text('Kelas iPhone')),
                  DropdownMenuItem(
                    value: 'bundling',
                    child: Text('Paket Bundling'),
                  ),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _purchaseType = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int?>(
                initialValue: _durationMonths,
                decoration: const InputDecoration(labelText: 'Masa aktif'),
                items: const [
                  DropdownMenuItem(value: 6, child: Text('6 Bulan')),
                  DropdownMenuItem(value: 12, child: Text('12 Bulan')),
                  DropdownMenuItem(value: 24, child: Text('24 Bulan')),
                  DropdownMenuItem(value: null, child: Text('Seumur Hidup')),
                ],
                onChanged: (v) => setState(() => _durationMonths = v),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _reasonController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Alasan aktivasi (wajib untuk audit)',
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 5) {
                    return 'Masukkan alasan minimal 5 karakter.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: Text(_submitting ? 'Memproses...' : 'Aktifkan'),
        ),
      ],
    );
  }
}
