import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'slide_satu.dart';

class SlideDua extends StatelessWidget {
  const SlideDua({super.key});

  @override
  Widget build(BuildContext context) {
    return const OnboardingSlideView(
      imagePath: 'assets/images/onboarding2.png',
      fallbackIcon: SirkuitIconName.shop,
      title: 'Belanja alat & sparepart dari mitra resmi',
      subtitle:
          'Cari komponen original dan tools teknisi berkualitas dengan garansi resmi BraderParts.',
    );
  }
}
