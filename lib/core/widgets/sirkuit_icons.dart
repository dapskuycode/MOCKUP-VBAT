import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Kumpulan 43 ikon Duotone Sirkuit resmi dari Figma (`25:15 Icons · Duotone Sirkuit`).
enum SirkuitIconName {
  home('home'),
  lcd('lcd'),
  battery('battery'),
  connector('connector'),
  tools('tools'),
  accessories('accessories'),
  course('course'),
  certificate('certificate'),
  shop('shop'),
  bestdeal('bestdeal'),
  partner('partner'),
  chip('chip'),
  megaphone('megaphone'),
  briefcase('briefcase'),
  gradcap('gradcap'),
  chat('chat'),
  rocket('rocket'),
  heart('heart'),
  receipt('receipt'),
  crown('crown'),
  headset('headset'),
  gear('gear'),
  ebook('ebook'),
  download('download'),
  dashboard('dashboard'),
  kta('kta'),
  star('star'),
  box('box'),
  pin('pin'),
  bell('bell'),
  clock('clock'),
  info('info'),
  logout('logout'),
  seal('seal'),
  diamond('diamond'),
  flame('flame'),
  qr('qr'),
  search('search'),
  phone('phone'),
  truck('truck'),
  refund('refund'),
  globe('globe'),
  users('users');

  final String fileBase;
  const SirkuitIconName(this.fileBase);

  String get assetPath => 'assets/icons/sirkuit/$fileBase.svg';
}

/// Widget SVG untuk merender ikon Duotone Sirkuit secara konsisten.
class SirkuitIcon extends StatelessWidget {
  final SirkuitIconName icon;
  final double size;
  final String? semanticsLabel;

  const SirkuitIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.semanticsLabel,
  });

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      icon.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticsLabel: semanticsLabel,
    );
  }
}
