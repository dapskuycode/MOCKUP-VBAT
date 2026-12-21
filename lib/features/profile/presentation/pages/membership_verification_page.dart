import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/results_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_completed_page.dart'
    show formatIssuedDate;

/// Opened from the QR on a KTA (`/membership/verify/{number}`), by anyone.
/// Shows only what the public endpoint returns, with the name masked.
class MembershipVerificationPage extends StatefulWidget {
  final String number;
  final ResultsRepository? repository;

  const MembershipVerificationPage({
    super.key,
    required this.number,
    this.repository,
  });

  @override
  State<MembershipVerificationPage> createState() =>
      _MembershipVerificationPageState();
}

class _MembershipVerificationPageState
    extends State<MembershipVerificationPage> {
  late final ResultsRepository _repository =
      widget.repository ?? ResultsRepository(ApiClient(dio: Dio()));
  bool _loading = true;
  String? _error;
  MembershipCheck? _member;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    MembershipCheck? member;
    String? error;
    try {
      member = await _repository.verifyMembership(widget.number.trim());
    } on ResultsFailure catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
      _member = member;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final member = _member;
    // A link can start the app here, with nothing to go back to.
    final canPop = Navigator.of(context).canPop();

    return Scaffold(
      backgroundColor: tokens.bgCanvas,
      appBar: AppBar(
        backgroundColor: tokens.bgSurface,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: canPop,
        title: Text(
          'Verifikasi KTA',
          style: SirkuitTypography.titleSm(tokens.textPrimary),
        ),
      ),
      body: SirkuitAdaptiveBody(
        maxWidth: 640,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          children: [
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(
                  child: CircularProgressIndicator(
                    semanticsLabel: 'Memeriksa KTA',
                  ),
                ),
              )
            else if (_error != null)
              SirkuitStatePresets.serverError(message: _error, onRetry: _load)
            else if (member == null)
              const SirkuitStateView(
                icon: SirkuitIconName.search,
                hue: SirkuitIconHue.blue,
                largeIllustration: true,
                title: 'KTA tidak ditemukan',
                description:
                    'Nomor KTA ini tidak terdaftar di VBAT Ponsel. Periksa kembali nomor pada kartu.',
              )
            else ...[
              _banner(tokens, member.isActive),
              const SizedBox(height: 16),
              _details(tokens, member),
            ],
            if (!canPop && !_loading) ...[
              const SizedBox(height: 24),
              SirkuitButton(
                label: 'Buka VBAT Ponsel',
                variant: SirkuitButtonVariant.secondary,
                onPressed: () => context.go('/'),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _banner(SirkuitColors tokens, bool active) {
    final color = active ? tokens.statusSuccess : tokens.statusDanger;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            active ? Icons.verified_rounded : Icons.gpp_bad_rounded,
            size: 36,
            color: color,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  active ? 'KTA aktif dan terverifikasi' : 'KTA tidak aktif',
                  style: SirkuitTypography.titleSm(color),
                ),
                const SizedBox(height: 2),
                Text(
                  active
                      ? 'Anggota resmi jaringan teknisi VBAT Ponsel.'
                      : 'Keanggotaan sedang tidak aktif atau telah berakhir.',
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _details(SirkuitColors tokens, MembershipCheck member) {
    final expires = member.expiresAt;
    final rows = [
      ('Nama', member.maskedName),
      ('Nomor KTA', member.number),
      ('Terbit', formatIssuedDate(member.issuedAt)),
      (
        'Masa berlaku',
        expires == null
            ? 'Berlaku selamanya'
            : expires.isAfter(DateTime.now())
            ? 'Sampai ${formatIssuedDate(expires)}'
            : 'Berakhir ${formatIssuedDate(expires)}',
      ),
    ];
    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.borderDefault),
      ),
      child: Column(
        children: [
          for (final (i, (label, value)) in rows.indexed) ...[
            if (i > 0) Divider(height: 1, color: tokens.borderDefault),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      label,
                      style: SirkuitTypography.bodySm(tokens.textSecondary),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: Text(
                      value,
                      style: SirkuitTypography.labelMd(tokens.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
