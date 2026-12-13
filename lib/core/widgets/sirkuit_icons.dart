import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';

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

/// Memetakan warna Duotone Sirkuit Light ke token Dark resmi Figma (`7:949` / `45:4103`).
class _DarkSirkuitColorMapper extends ColorMapper {
  const _DarkSirkuitColorMapper();

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) {
    return switch (color.toARGB32()) {
      0xFF2A66B8 => const Color(0xFF4A84D4), // icon/blue/main
      0xFF1D4E8F => const Color(0xFF2F6FC4), // icon/blue/line
      0xFFFD761A => const Color(0xFFFF9A52), // icon/orange/main
      0xFFB5500E => const Color(0xFFD2621A), // icon/orange/line
      0xFF10B981 => const Color(0xFF34D399), // icon/green/main
      0xFF0A7A55 => const Color(0xFF0F9A6C), // icon/green/line
      0xFF9A6A00 => const Color(0xFFC08A12), // icon/amber/line
      0xFF0B6F9E => const Color(0xFF1590C8), // icon/sky/line
      _ => color,
    };
  }

  @override
  bool operator ==(Object other) => other is _DarkSirkuitColorMapper;

  @override
  int get hashCode => runtimeType.hashCode;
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
    final bool isDark = ThemeManager.isDark(context);
    return SvgPicture.asset(
      icon.assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      colorMapper: isDark ? const _DarkSirkuitColorMapper() : null,
      semanticsLabel: semanticsLabel,
    );
  }
}
