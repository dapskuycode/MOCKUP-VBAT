import 'package:flutter/material.dart';
import 'slide_satu.dart';

class SlideDua extends StatelessWidget {
  const SlideDua({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingSlideView(
      imagePath: 'assets/images/onboarding2.png',
      fallbackIcon: Icons.shopping_bag_rounded,
      title: 'Belanja alat & sparepart dari mitra resmi',
      subtitle:
          'Cari komponen original dan tools teknisi berkualitas dengan garansi resmi BraderParts.',
    );
  }
}
