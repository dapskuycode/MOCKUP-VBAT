import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Sumber ikon tier dari server.
///
/// Server mengirim `icon_url` dan `badge_color` pada endpoint
/// `/api/v1/sponsors/tiers`. Admin dapat mengganti ikon kapan saja tanpa
/// memperbarui aplikasi.
class TierIconSource {
  /// URL gambar/SVG ikon di server. Null berarti pakai ikon bawaan.
  final String? url;

  /// Warna tier dari server (`badge_color`, format `#RRGGBB`).
  final Color? color;

  /// Isi berkas SVG ikon yang sudah diunduh dari server. Dipakai supaya ikon
  /// tidak perlu diunduh berulang kali, dan supaya kegagalan unduh dapat
  /// ditangani tanpa menghentikan tampilan.
  final String? svgText;

  const TierIconSource({this.url, this.color, this.svgText});

  /// Salinan dengan isi SVG diisi.
  TierIconSource withSvgText(String text) {
    return TierIconSource(url: url, color: color, svgText: text);
  }

  /// Bentuk dari data server. Menerima `badge_color` sebagai `Color` atau
  /// `String` hex, dan `icon_url` sebagai `String`.
  factory TierIconSource.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const TierIconSource();

    final rawColor = json['badge_color'] ?? json['tier_color'];
    return TierIconSource(
      url: (json['icon_url'] ?? json['tier_icon'] ?? '').toString().isEmpty
          ? null
          : (json['icon_url'] ?? json['tier_icon']).toString(),
      color: rawColor is Color
          ? rawColor
          : (rawColor is String ? tierColorFromHex(rawColor) : null),
    );
  }

  /// Bentuk data dari API sponsor: field-nya berada di dalam objek `tier`.
  factory TierIconSource.fromSponsorJson(Map<String, dynamic>? json) {
    if (json == null) return const TierIconSource();
    final nested = json['tier_info'] ?? json['sponsor_tier'] ?? json['tier'];
    final Map<String, dynamic>? tierJson =
        nested is Map ? Map<String, dynamic>.from(nested) : null;
    return TierIconSource(
      url: (tierJson?['icon_url'] ?? json['tier_icon_url'])?.toString(),
      color: _colorFrom(tierJson?['badge_color'] ??
          tierJson?['color'] ??
          json['tier_color']),
    );
  }

  static Color? _colorFrom(dynamic raw) {
    if (raw is Color) return raw;
    if (raw is String) return tierColorFromHex(raw);
    return null;
  }

  bool get isEmpty => url == null && color == null;
}

/// Ubah teks warna dari server (`#RRGGBB`, `RRGGBB`, atau `#AARRGGBB`) menjadi
/// [Color]. Mengembalikan null bila tidak dikenal.
Color? tierColorFromHex(String? raw) {
  if (raw == null) return null;
  String hex = raw.trim().replaceAll('#', '');
  if (hex.isEmpty) return null;
  if (hex.length == 3) {
    hex = hex.split('').map((c) => '$c$c').join();
  }
  if (hex.length == 6) hex = 'FF$hex';
  if (hex.length != 8) return null;
  final value = int.tryParse(hex, radix: 16);
  return value == null ? null : Color(value);
}

/// Ukuran standar Figma `TierBadge` (`26:81`):
/// - [TierBadgeSize.s]: ikon saja (`18×18`, radius `5`, glyph `12`).
/// - [TierBadgeSize.m]: kartu toko/produk (`22×22`, radius `6`, glyph `14`, teks `11` ExtraBold).
/// - [TierBadgeSize.l]: header toko (`28×28`, radius `7`, glyph `18`, teks `13` ExtraBold).
enum TierBadgeSize { s, m, l }

/// Badge tier sponsor standar Figma `TierBadge` (`26:81`).
///
/// Desain mengikuti usulan PO (gaya badge Mall): kotak ikon bergradasi warna
/// tier di lapisan depan (`z: 2`) dengan sorotan atas halus dan bayangan lembut,
/// menumpuk `4 dp` di atas pill label gelap `#15161A` di lapisan belakang (`z: 1`).
///
/// Ikon diambil dari server lebih dahulu ([TierIconSource.url]). Bila server
/// belum mengirim ikon, ikon bawaan Flutter yang dipakai. Ikon dari server
/// dirender sebagai SVG bila berekstensi `.svg`, selain itu sebagai gambar
/// biasa.
class SponsorTierBadge extends StatelessWidget {
  final String rawTier;
  final double fontSize;
  final double iconSize;
  final EdgeInsetsGeometry padding;

  /// Ukuran resmi Figma (`S`, `M`, `L`). Jika `null`, disimpulkan otomatis
  /// dari [iconOnly], [fontSize], dan [iconSize] demi kompatibilitas pemanggil lama.
  final TierBadgeSize? size;

  /// Warna dari server (`badge_color`).
  final Color? tierColor;

  /// Nama tier dari server. Dipakai saat `rawTier` berisi label mentah.
  final String? tierLabelOverride;

  /// Sumber ikon dari server (URL ikon dan warna).
  final TierIconSource? iconSource;

  /// Berkas ikon bawaan di dalam aplikasi, dipakai bila Admin belum
  /// mengunggah ikon sendiri.
  static const Map<String, String> _assetIcons = {
    'free': 'assets/icons/tiers/tier_free.svg',
    'kontribusi': 'assets/icons/tiers/tier_kontribusi.svg',
    'bronze': 'assets/icons/tiers/tier_bronze.svg',
    'silver': 'assets/icons/tiers/tier_silver.svg',
    'gold': 'assets/icons/tiers/tier_gold.svg',
    'platinum': 'assets/icons/tiers/tier_platinum.svg',
    'diamond': 'assets/icons/tiers/tier_diamond.svg',
  };

  /// Berkas ikon bawaan untuk sebuah tier. Null bila tidak tersedia.
  static String? assetIconFor(String tierName) {
    return _assetIcons[tierName.toLowerCase()];
  }

  /// Dipertahankan supaya kode lama yang masih mengirim `isSolid: true`
  /// tetap dapat dikompilasi. Tampilan badge sekarang selalu padat, jadi
  /// nilainya tidak lagi mengubah bentuk.
  final bool isSolid;

  /// Bila `true` (Figma `TierBadge Size=S`), hanya kotak ikon tier yang
  /// ditampilkan tanpa label teks di sampingnya.
  final bool iconOnly;

  const SponsorTierBadge({
    super.key,
    required this.rawTier,
    this.fontSize = 11.0,
    this.iconSize = 14.0,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    this.size,
    this.tierColor,
    this.tierLabelOverride,
    this.iconSource,
    this.isSolid = false,
    this.iconOnly = false,
  });

  /// Standardisasi nama tier ringkas (APP-02):
  /// Mengubah "Sponsor Platinum" -> "Platinum", "SPONSOR GOLD" -> "Gold", dsb.
  static String cleanTierName(String raw) {
    String clean = raw
        .replaceAll(RegExp(r'sponsor\s*', caseSensitive: false), '')
        .replaceAll(RegExp(r'•\s*', caseSensitive: false), '')
        .trim();

    if (clean.isEmpty) return 'Partner';

    final lower = clean.toLowerCase();
    if (lower == 'diamond') return 'Diamond';
    if (lower == 'platinum') return 'Platinum';
    if (lower == 'gold') return 'Gold';
    if (lower == 'silver') return 'Silver';
    if (lower == 'bronze') return 'Bronze';
    if (lower == 'kontribusi') return 'Kontribusi';
    if (lower == 'free') return 'Free';
    return clean[0].toUpperCase() + clean.substring(1).toLowerCase();
  }

  /// Warna cadangan bila server tidak mengirim `badge_color`.
  ///
  /// Susunan warna ini sama dengan rancangan ikon tier dari PO supaya badge di
  /// aplikasi dan berkas ikon tidak berbeda warna.
  static Color getFallbackColor(String tierName) {
    final lower = tierName.toLowerCase();
    switch (lower) {
      case 'diamond':
        return const Color(0xFF00B8D9);
      case 'platinum':
        return const Color(0xFF7C5CE0);
      case 'gold':
        return const Color(0xFFE0A81B);
      case 'silver':
        return const Color(0xFF8A97A8);
      case 'bronze':
        return const Color(0xFFC2814A);
      case 'kontribusi':
        return const Color(0xFF5B8FA8);
      case 'free':
        return const Color(0xFF9CA3AF);
      default:
        return const Color(0xFF1B4F9B);
    }
  }

  /// Warna yang dipakai: server bila ada, cadangan bila tidak.
  static Color getTierColor(String tierName, {Color? fromServer}) {
    return fromServer ?? getFallbackColor(tierName);
  }

  /// Gradasi vertikal resmi Figma `TierBadge` (`26:81`) bila server tidak
  /// mengirim warna khusus. Jika [fromServer] ada, gradasi diturunkan dari
  /// warna server tersebut agar tetap berkilau seragam.
  static List<Color> getTierGradientColors(
    String tierName, {
    Color? fromServer,
  }) {
    if (fromServer != null) {
      return [
        Color.lerp(fromServer, Colors.white, 0.16) ?? fromServer,
        Color.lerp(fromServer, Colors.black, 0.08) ?? fromServer,
      ];
    }
    switch (tierName.toLowerCase()) {
      case 'diamond':
        return const [Color(0xFF38C8E1), Color(0xFF00A9C8)];
      case 'platinum':
        return const [Color(0xFF9980E7), Color(0xFF7255CE)];
      case 'gold':
        return const [Color(0xFFE7BB4D), Color(0xFFCE9B19)];
      case 'silver':
        return const [Color(0xFFA4AEBB), Color(0xFF7F8B9B)];
      case 'bronze':
        return const [Color(0xFFCF9D72), Color(0xFFB27744)];
      case 'kontribusi':
        return const [Color(0xFF7FA8BB), Color(0xFF54849B)];
      case 'free':
        return const [Color(0xFFB2B7C1), Color(0xFF9096A1)];
      default:
        final base = getFallbackColor(tierName);
        return [
          Color.lerp(base, Colors.white, 0.16) ?? base,
          Color.lerp(base, Colors.black, 0.08) ?? base,
        ];
    }
  }

  /// Resolusi ukuran resmi Figma (`S`, `M`, `L`).
  TierBadgeSize get resolvedSize {
    if (size != null) return size!;
    if (iconOnly) return TierBadgeSize.s;
    if (fontSize >= 12.5 || iconSize >= 16.0) return TierBadgeSize.l;
    return TierBadgeSize.m;
  }

  /// Ikon cadangan bila server tidak mengirim ikon.
  static IconData getFallbackIcon(String tierName) {
    final lower = tierName.toLowerCase();
    switch (lower) {
      case 'diamond':
        return Icons.diamond_rounded;
      case 'platinum':
        return Icons.workspace_premium_rounded;
      case 'gold':
        return Icons.military_tech_rounded;
      case 'silver':
        return Icons.shield_rounded;
      case 'bronze':
        return Icons.verified_rounded;
      case 'kontribusi':
        return Icons.handshake_rounded;
      case 'free':
        return Icons.person_outline_rounded;
      default:
        return Icons.stars_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final String tierName = tierLabelOverride ?? cleanTierName(rawTier);
    final Color? serverColor = tierColor ?? iconSource?.color;
    final List<Color> gradientColors = getTierGradientColors(
      tierName,
      fromServer: serverColor,
    );
    final TierBadgeSize activeSize = resolvedSize;

    // Dimensi presisi Figma `TierBadge` (`26:81`):
    // S: 18×18, r5, glyph 12 (ikon saja)
    // M: 22×22, r6, glyph 14, overlap 4, label pl:12 pr:8 py:4 r7, text 11 w800
    // L: 28×28, r7, glyph 18, overlap 4, label pl:14 pr:10 py:6 r8, text 13 w800
    final (
      double boxSize,
      double boxRadius,
      double glyphSize,
      EdgeInsets labelPad,
      double labelRightRadius,
      double labelFontSize,
    ) = switch (activeSize) {
      TierBadgeSize.s => (
        18.0,
        5.0,
        12.0,
        EdgeInsets.zero,
        0.0,
        0.0,
      ),
      TierBadgeSize.m => (
        22.0,
        6.0,
        14.0,
        const EdgeInsets.fromLTRB(12, 4, 8, 4),
        7.0,
        11.0,
      ),
      TierBadgeSize.l => (
        28.0,
        7.0,
        18.0,
        const EdgeInsets.fromLTRB(14, 6, 10, 6),
        8.0,
        13.0,
      ),
    };

    const double overlap = 4.0;
    final Widget glyph = _buildGlyph(tierName: tierName, size: glyphSize);

    final Widget iconBox = Container(
      width: boxSize,
      height: boxSize,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(boxRadius),
        boxShadow: const [
          BoxShadow(
            color: Color(0x29000000),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(boxRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: gradientColors,
                ),
              ),
            ),
            // Sorotan atas halus (`inset 0px 1px 0px 0px #FFFFFF59` Figma)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: 1,
              child: ColoredBox(color: Color(0x59FFFFFF)),
            ),
            Center(child: glyph),
          ],
        ),
      ),
    );

    if (iconOnly || activeSize == TierBadgeSize.s) {
      return iconBox;
    }

    // Urutan Stack: label gelap (#15161A) di belakang (z: 1) masuk 4 dp di bawah
    // sisi kanan kotak ikon, dan kotak ikon di depan (z: 2) sesuai Figma `26:81`.
    return Stack(
      alignment: Alignment.centerLeft,
      clipBehavior: Clip.none,
      children: [
        Padding(
          padding: EdgeInsets.only(left: boxSize - overlap),
          child: Container(
            padding: labelPad,
            decoration: BoxDecoration(
              color: const Color(0xFF15161A),
              borderRadius: BorderRadius.only(
                topRight: Radius.circular(labelRightRadius),
                bottomRight: Radius.circular(labelRightRadius),
              ),
            ),
            child: Text(
              tierName,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: labelFontSize,
                letterSpacing: -0.2,
                height: 1.0,
              ),
            ),
          ),
        ),
        iconBox,
      ],
    );
  }

  /// Ikon dari server bila ada, ikon bawaan bila tidak.
Widget _buildGlyph({required String tierName, required double size}) {
    final String? svgText = iconSource?.svgText;
    if (svgText != null && svgText.trim().isNotEmpty) {
      return SvgPicture.string(
        svgText,
        width: size,
        height: size,
        fit: BoxFit.contain,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
        placeholderBuilder: (_) => _fallbackIcon(tierName, size),
      );
    }

    final String url = (iconSource?.url ?? '').trim();
    if (url.isEmpty) return _fallbackIcon(tierName, size);

    // Ikon dari server berbentuk gambar biasa. Bila gagal dimuat, ikon
    // bawaan aplikasi yang dipakai sehingga badge tidak pernah rusak.
    return Image.network(
      url,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) =>
          _fallbackIcon(tierName, size),
    );
  }

  /// Ikon bawaan: berkas SVG di dalam aplikasi bila tersedia, selain itu
  /// ikon bawaan Flutter.
  Widget _fallbackIcon(String tierName, double size) {
    final asset = SponsorTierBadge.assetIconFor(tierName);

    if (asset != null) {
      return SvgPicture.asset(
        asset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        colorFilter: const ColorFilter.mode(Colors.white, BlendMode.srcIn),
      );
    }

    return Icon(
      SponsorTierBadge.getFallbackIcon(tierName),
      size: size,
      color: Colors.white,
    );
  }
}
