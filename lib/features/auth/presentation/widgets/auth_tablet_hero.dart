import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';

/// Panel hero merek VBAT sisi kiri pada tablet Expanded/Large (`TB09` `153:8030`).
class AuthTabletHeroPanel extends StatelessWidget {
  const AuthTabletHeroPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A1F40), Color(0xFF1B4F9B)],
        ),
      ),
      padding: const EdgeInsets.all(SirkuitSpacing.s40),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  ),
                  padding: const EdgeInsets.all(6),
                  child: Image.asset(
                    'assets/images/vbat_logo.png',
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                Text(
                  'Teknisi andal mulai dari sini.',
                  style: SirkuitTypography.titleLg(Colors.white).copyWith(
                    fontSize: 28,
                    height: 36 / 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s12),
                Text(
                  'Kelas servis bersertifikat, KTA digital, dan part dari mitra sponsor terverifikasi dalam satu aplikasi.',
                  style: SirkuitTypography.bodyMd(
                    Colors.white.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s24),
                ClipRRect(
                  borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
                  child: AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Image.asset(
                      'assets/images/course_soldering.png',
                      fit: BoxFit.cover,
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
}
