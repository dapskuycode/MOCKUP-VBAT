import 'package:flutter/material.dart';
import 'slide_satu.dart';

class SlideTiga extends StatelessWidget {
  const SlideTiga({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingSlideView(
      imagePath: 'assets/images/onboarding3.png',
      fallbackIcon: Icons.forum_rounded,
      title: 'Gabung komunitas teknisi VBAT',
      subtitle:
          'Diskusi kasus kerusakan, berbagi tips, dan bangun jaringan profesional di forum teknisi terbesar.',
    );
  }
}
