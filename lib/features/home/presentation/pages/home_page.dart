// ignore_for_file: unused_element
import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/skeleton_loading.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/features/shop/data/repositories/feed_repository.dart';
import 'home_header_sliver.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_widget.dart';
import 'package:vbat_ponsel/core/widgets/horizontal_sponsor_slider.dart';
import 'package:vbat_ponsel/core/widgets/event_promo_carousel.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/utils/ad_link_handler.dart';

/// Physical pixels for a [logical] extent, so network images decode at display
/// size instead of full resolution (BUG-042).
int _decodePx(BuildContext context, double logical) =>
    (logical * MediaQuery.devicePixelRatioOf(context)).round();

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  SirkuitColors get _tokens => ThemeManager.tokens(context);
  Color get _primaryBlue => _tokens.textBrand;
  Color get _orangeSale => _tokens.badgePromo;

  bool get _isDark => ThemeManager.isDark(context);
  Color get _bgLight => _tokens.bgCanvas;
  Color get _cardColor => _tokens.bgSurface;
  Color get _textDark => _tokens.textPrimary;
  Color get _textGray => _tokens.textSecondary;
  Color get _borderColor => _tokens.borderDefault;
  List<Map<String, dynamic>> _activeDiscountEvents = [];

  String _formatRupiah(num value) {
    final str = value.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      if (i > 0 && (str.length - i) % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(str[i]);
    }
    return "Rp${buffer.toString()}";
  }

  // Dynamic products for Best Deal (Synced with Web Backend)
  // CW-09: daftar Best Deal hanya diisi dari API. Tidak ada produk, harga,
  // mitra, maupun tautan contoh di kode.
  List<Map<String, dynamic>> _bestDeals = [];

  final ScrollController _scrollController = ScrollController();

  // CW-09: banner promo hanya diisi dari API /banners/hero. Tidak ada banner,
  // sponsor, atau tautan contoh di kode.
  List<Map<String, dynamic>> _promoBanners = [];

  // CW-09: banner sponsor horizontal hanya diisi dari API. Tidak ada banner,
  // sponsor, atau judul uji yang dipatok di kode.
  List<Map<String, dynamic>> _horizontalSponsorBanners = [];

  // POIN 12: Konfigurasi admin - jumlah sponsor yang muncul (3-6)
  final int _adminSponsorCount = 4;
  static bool _adShown = false;

  // Mosaic blocks: setiap blok punya 'pattern' (4×2 grid of 'x'/'y') dan 'items' (8 cards)
  // x = course/banner (1:1 square), y = product (portrait 0.68)
  final List<Map<String, dynamic>> _mosaicBlocks = [];
  List<Map<String, dynamic>> _cardSliders = [];
  bool _isLoadingMore = false;

  // Template data untuk 2-kolom grid rekomendasi
  final List<Map<String, dynamic>> _productTemplates = [
    {
      "type": "product",
      "name": "LCD iPhone 11 Pro Max Original Pull",
      "price": "Rp 1.250.000",
      "rating": "",
      "sold": "120",
      "image": "assets/images/product_lcd.png",
      "isMitra": true,
      "partner": "BraderParts",
    },
    {
      "type": "product",
      "name": "Baterai Xiaomi Redmi Note 10 Pro BN53",
      "price": "Rp 145.000",
      "rating": "4.8",
      "sold": "350",
      "image": "assets/images/product_battery.png",
      "isMitra": true,
      "partner": "BraderParts",
    },
    {
      "type": "product",
      "name": "Obeng Set Presisi 24 in 1 Magnetik",
      "price": "Rp 45.000",
      "rating": "4.7",
      "sold": "500",
      "image": "assets/images/product_1.png",
      "isMitra": true,
      "partner": "TITAN Tools",
    },
    {
      "type": "product",
      "name": "Flux Amtech RMA-223 Original 100g",
      "price": "Rp 85.000",
      "rating": "",
      "sold": "210",
      "image": "assets/images/product_1.png",
      "isMitra": true,
      "partner": "BT-ACC",
    },
    {
      "type": "product",
      "name": "Kawat Jumper 0.01mm Sunshine Ultra Thin",
      "price": "Rp 15.000",
      "rating": "4.6",
      "sold": "890",
      "image": "assets/images/product_1.png",
      "isMitra": false,
      "partner": "",
    },
    {
      "type": "product",
      "name": "Timah Gulung Mechanic 0.3mm 40g 63/37",
      "price": "Rp 35.000",
      "rating": "4.8",
      "sold": "440",
      "image": "assets/images/product_1.png",
      "isMitra": false,
      "partner": "",
    },
    {
      "type": "product",
      "name": "Pinset Lengkung anti statik ESD-15",
      "price": "Rp 25.000",
      "rating": "4.7",
      "sold": "670",
      "image": "assets/images/product_1.png",
      "isMitra": true,
      "partner": "TITAN Tools",
    },
    {
      "type": "product",
      "name": "Isopropil Alkohol 99.9% 500ml Pembersih PCB",
      "price": "Rp 55.000",
      "rating": "",
      "sold": "310",
      "image": "assets/images/product_1.png",
      "isMitra": false,
      "partner": "",
    },
    {
      "type": "product",
      "name": "Lem Touchscreen T7000 Hitam 50ml",
      "price": "Rp 20.000",
      "rating": "4.8",
      "sold": "1.1K",
      "image": "assets/images/product_1.png",
      "isMitra": false,
      "partner": "",
    },
    {
      "type": "product",
      "name": "Solder Wick Goot Wick 2.5mm 1.5m",
      "price": "Rp 18.000",
      "rating": "",
      "sold": "780",
      "image": "assets/images/product_1.png",
      "isMitra": true,
      "partner": "TITAN Tools",
    },
  ];

  // Template data untuk kursus pembelajaran (otomatis disematkan link YouTube)
  final List<Map<String, dynamic>> _learningTemplates = [
    {
      "type": "learning",
      "title": "Mastering iPhone 13 Pro Max Dual-Layer Board Reballing",
      "instructor": "Mas VBat",
      "duration": "45:12",
      "views": "12.5K",
      "image": "assets/images/course_soldering.png",
      "videoUrl": "assets/videos/VIDEO-2026-07-26-21-31-11.mp4",
      "badge": "FREE",
    },
    {
      "type": "learning",
      "title": "Teknik Jumper Jalur Putus di Bawah IC CPU Snapdragon",
      "instructor": "Teknisi Senior",
      "duration": "28:40",
      "views": "8.1K",
      "image": "assets/images/course_soldering.png",
      "videoUrl": "assets/videos/VIDEO-2026-07-26-21-31-11.mp4",
      "badge": "PREMIUM",
    },
    {
      "type": "learning",
      "title": "Cara Membaca Skema & Tracking Short VCC_MAIN iPhone",
      "instructor": "Instruktur Borneo",
      "duration": "35:00",
      "views": "15.2K",
      "image": "assets/images/course_soldering.png",
      "videoUrl": "assets/videos/VIDEO-2026-07-26-21-31-11.mp4",
      "badge": "FREE",
    },
    {
      "type": "learning",
      "title": "Pengenalan Alat Servis Modern & Setup Meja Kerja",
      "instructor": "Mas VBat",
      "duration": "15:30",
      "views": "6.4K",
      "image": "assets/images/course_soldering.png",
      "videoUrl": "assets/videos/VIDEO-2026-07-26-21-31-11.mp4",
      "badge": "FREE",
    },
    {
      "type": "learning",
      "title": "Solusi No Service / Sinyal Hilang pada Android 5G",
      "instructor": "Ahli RF",
      "duration": "40:15",
      "views": "9.8K",
      "image": "assets/images/course_soldering.png",
      "videoUrl": "assets/videos/VIDEO-2026-07-26-21-31-11.mp4",
      "badge": "PREMIUM",
    },
  ];

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _fetchBestDeals();
    _fetchHeroSliders();
    _fetchActiveDiscountEvents();
    _fetchShopHorizontalBanners();
    _fetchCardSliders();
    _fetchHomeFeed();

    // Generate 3 mosaic blocks awal
    for (int i = 0; i < 3; i++) {
      _mosaicBlocks.add(_generateMosaicBlock());
    }

    // Scroll listener untuk infinite scroll
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 400) {
        _loadMore();
      }
    });

    // Tampilkan pop-up iklan saat pertama kali buka
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_adShown && mounted) {
        _adShown = true;
        _showAdDialog();
      }
    });
  }

  Future<void> _fetchActiveDiscountEvents() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/shop/events/active');
      if (res.data != null && res.data['has_active_event'] == true) {
        final List rawEvents = res.data['events'] ?? (res.data['data'] != null ? [res.data['data']] : []);
        final parsed = rawEvents.map((e) => Map<String, dynamic>.from(e)).toList();
        if (mounted) {
          setState(() {
            _activeDiscountEvents = parsed;
          });
        }
      } else if (res.data != null && res.data['has_active_event'] == false) {
        if (mounted) {
          setState(() {
            _activeDiscountEvents = [];
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchHeroSliders() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/banners/hero');
      if (res.data != null && res.data['data'] != null) {
        final List list = res.data['data'];
        if (mounted) {
          setState(() {
            if (list.isEmpty) {
              _promoBanners = [];
            } else {
              _promoBanners = list.map((item) {
                return {
                  "id": item['id'],
                  "title": item['title'] ?? '',
                  "description": item['description'] ?? '',
                  "image": item['media_path'] ?? '',
                  "thumbnail": item['thumbnail_url'] ?? '',
                  "sponsor": item['sponsor_name'] ?? item['sponsor']?['name'] ?? '',
                  "tier": (item['tier'] ?? item['sponsor']?['tier'] ?? '').toString().toUpperCase(),
                  "logo": item['sponsor']?['logo'] ?? '',
                  "target_url": item['target_url'] ?? '',
                  "link": item['target_url'] ?? '',
                  "media_type": item['media_type'] ?? 'image',
                };
              }).toList();
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchShopHorizontalBanners() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/banners/shop-horizontal');
      if (res.data != null && res.data['data'] != null) {
        final List list = res.data['data'];
        if (mounted) {
          setState(() {
            if (list.isEmpty) {
              _horizontalSponsorBanners = [];
            } else {
              _horizontalSponsorBanners = list.map((item) {
                return {
                  "id": item['id'],
                  "title": item['title'] ?? '',
                  "description": item['description'] ?? '',
                  "image": item['media_path'] ?? '',
                  "thumbnail": item['thumbnail_url'] ?? '',
                  "sponsor": item['sponsor_name'] ?? item['sponsor']?['name'] ?? '',
                  "tier": (item['tier'] ?? item['sponsor']?['tier'] ?? '').toString().toUpperCase(),
                  "logo": item['sponsor']?['logo'] ?? '',
                  "target_url": item['target_url'] ?? '',
                  "link": item['target_url'] ?? '',
                  "media_type": item['media_type'] ?? 'image',
                };
              }).toList();
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchCardSliders() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/banners/cards');
      if (res.data != null && res.data['data'] != null) {
        final List list = res.data['data'];
        if (mounted) {
          setState(() {
            if (list.isEmpty) {
              _cardSliders = [];
            } else {
              _cardSliders = list.map((item) {
                return {
                  "id": item['id'],
                  "title": item['title'] ?? '',
                  "description": item['description'] ?? '',
                  "image": item['media_path'] ?? '',
                  "media_path": item['media_path'] ?? '',
                  "media_type": (item['media_type'] ?? 'image').toString().toLowerCase(),
                  "thumbnail_url": item['thumbnail_url'] ?? item['thumbnail_path'] ?? '',
                  "sponsor": item['sponsor_name'] ?? item['sponsor']?['name'] ?? '',
                  "tier": (item['tier'] ?? item['sponsor']?['tier'] ?? 'PARTNER').toString().toUpperCase(),
                  "target_url": item['target_url'] ?? '',
                  "link": item['target_url'] ?? '',
                };
              }).toList();
            }
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _fetchBestDeals() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final dealsRes = await dio.get('/shop/best-deals');
      if (dealsRes.data != null && dealsRes.data['data'] != null) {
        final List list = dealsRes.data['data'];
        if (list.isNotEmpty && mounted) {
          setState(() {
            _bestDeals = list.map((item) => Map<String, dynamic>.from(item)).toList();
          });
        }
      }
    } catch (_) {}
  }

  Future<void> _showAdDialog() async {
    List<Map<String, dynamic>> popupList = [];
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/banners/popup');
      if (res.data != null && res.data['data'] != null) {
        final List list = res.data['data'];
        if (list.isNotEmpty) {
          popupList = list
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
      }
    } catch (_) {}

    if (popupList.isEmpty || !mounted) return;

    int activeIndex = 0;
    final PageController pageController = PageController();

    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Iklan',
      barrierColor: Colors.black.withValues(alpha: 0.72),
      transitionDuration: const Duration(milliseconds: 300),
      transitionBuilder: (ctx, anim, secondAnim, child) {
        return FadeTransition(
          opacity: anim,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(
              CurvedAnimation(parent: anim, curve: Curves.easeOut),
            ),
            child: child,
          ),
        );
      },
      pageBuilder: (ctx, anim, secondAnim) {
        final Size screen = MediaQuery.of(ctx).size;
        // Lebar kartu 88% layar, dibatasi supaya tetap rapi di layar lebar.
        final double cardWidth = (screen.width * 0.88).clamp(260.0, 420.0);
        final double maxImageHeight = screen.height * 0.58;

        return StatefulBuilder(
          builder: (context, setModalState) {
            final bool hasMultiple = popupList.length > 1;

            void closeAd() => Navigator.of(ctx).pop();

            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Kartu iklan: hanya gambar, seperti pop up aplikasi
                    // marketplace. Seluruh kartu dapat diklik, dan bila ada
                    // lebih dari satu iklan dapat digeser ke samping.
                    SizedBox(
                      width: cardWidth,
                      height: (cardWidth * 4 / 3)
                          .clamp(200.0, maxImageHeight),
                      child: PageView.builder(
                        controller: pageController,
                        itemCount: popupList.length,
                        onPageChanged: (idx) =>
                            setModalState(() => activeIndex = idx),
                        itemBuilder: (pageContext, index) {
                          final Map<String, dynamic> item =
                              popupList[index];
                          final String itemMediaType =
                              (item['media_type'] ?? 'image')
                                  .toString()
                                  .toLowerCase();
                          final String itemMediaPath =
                              (item['media_path'] ?? '')
                                  .toString()
                                  .trim();
                          final String itemThumb =
                              (item['thumbnail_url'] ??
                                      item['thumbnail_path'] ??
                                      '')
                                  .toString()
                                  .trim();
                          final String itemTarget =
                              (item['target_url'] ?? '')
                                  .toString()
                                  .trim();

                          Future<void> openThis() async {
                            if (itemTarget.isEmpty) return;
                            try {
                              Dio(
                                BaseOptions(
                                  baseUrl: SessionManager.apiBaseUrl,
                                ),
                              ).post('/track', data: {
                                'campaign_id': item['id'],
                                'event_type': 'click',
                              });
                            } catch (_) {}
                            await AdLinkHandler.open(ctx, itemTarget);
                          }

                          return GestureDetector(
                            onTap: openThis,
                            child: Material(
                              color: Colors.transparent,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.35,
                                      ),
                                      blurRadius: 24,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: AspectRatio(
                                  // Ukuran seragam untuk semua iklan supaya
                                  // poster berbeda bentuk tetap tampil rapi.
                                  aspectRatio: 3 / 4,
                                  child: itemMediaType == 'video' &&
                                          itemMediaPath.isNotEmpty
                                      ? VideoPreviewWidget(
                                          videoUrl: itemMediaPath,
                                          fallbackImage: itemThumb,
                                        )
                                      : _buildAdImage(
                                          itemMediaPath.isNotEmpty
                                              ? itemMediaPath
                                              : itemThumb,
                                        ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Satu-satunya tombol: X untuk menutup.
                    _buildAdCloseButton(closeAd),
                    if (hasMultiple) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          popupList.length,
                          (dotIdx) => AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(
                              horizontal: 3,
                            ),
                            width: dotIdx == activeIndex ? 16 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: dotIdx == activeIndex
                                  ? Colors.white
                                  : Colors.white38,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  /// Gambar iklan pop up. Mendukung tautan `http` dan aset lokal.
  Widget _buildAdImage(String path) {
    if (path.isEmpty) return _adImagePlaceholder();

    if (path.startsWith('http')) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        width: double.infinity,
        cacheWidth: _decodePx(context, MediaQuery.sizeOf(context).width),
        errorBuilder: (context, error, stackTrace) =>
            _adImagePlaceholder(),
      );
    }

    return Image.asset(
      path,
      fit: BoxFit.cover,
      width: double.infinity,
      errorBuilder: (context, error, stackTrace) => _adImagePlaceholder(),
    );
  }

  Widget _adImagePlaceholder() {
    return Container(
      color: const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_not_supported_outlined,
        color: Color(0xFF94A3B8),
        size: 36,
      ),
    );
  }

  /// Tombol X putih pada lingkaran gelap, di bawah kartu iklan.
  Widget _buildAdCloseButton(VoidCallback onClose) {
    return GestureDetector(
      onTap: onClose,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.55),
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white24, width: 1),
        ),
        child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
      ),
    );
  }
  @override
  void dispose() {
    ThemeManager.themeModeNotifier.removeListener(_onThemeChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _onThemeChanged() {
    if (mounted) setState(() {});
  }

  // Pola layout mosaic: 4 baris × 2 kolom
  // x = portrait (produk + banner), y = kursus (image 1:1 + info di bawah)
  // SEMUA card selalu tinggi portrait, sehingga tidak ada gap
  // [0][0] selalu 'x' agar banner sponsor di pojok kiri atas
  static const List<List<List<String>>> _mosaicPatterns = [
    [
      ['x', 'y'],
      ['y', 'x'],
      ['x', 'y'],
      ['y', 'x'],
    ], // A: checkerboard
    [
      ['x', 'x'],
      ['y', 'x'],
      ['x', 'y'],
      ['y', 'y'],
    ], // B: blocks
    [
      ['x', 'y'],
      ['x', 'x'],
      ['y', 'y'],
      ['y', 'x'],
    ], // C: diagonal
    [
      ['x', 'y'],
      ['y', 'y'],
      ['x', 'x'],
      ['y', 'x'],
    ], // D: cross
    [
      ['x', 'x'],
      ['y', 'y'],
      ['x', 'y'],
      ['y', 'x'],
    ], // E: symmetric
    [
      ['x', 'y'],
      ['y', 'x'],
      ['y', 'x'],
      ['x', 'y'],
    ], // F: zigzag
  ];

  // Generate satu mosaic block berdasarkan pola layout
  Map<String, dynamic> _generateMosaicBlock() {
    final random = Random();
    final pattern = _mosaicPatterns[random.nextInt(_mosaicPatterns.length)];
    final items = <Map<String, dynamic>>[];
    bool bannerPlaced = false;

    for (final row in pattern) {
      for (final type in row) {
        if (!bannerPlaced && type == 'x') {
          // Slot 'x' pertama = banner sponsor
          items.add({'type': 'banner_sponsor'});
          bannerPlaced = true;
        } else if (type == 'x') {
          // Slot 'x' berikutnya = product card (portrait, sama ukuran dengan banner)
          items.add(
            Map<String, dynamic>.from(
              _productTemplates[random.nextInt(_productTemplates.length)],
            ),
          );
        } else {
          // Slot 'y' = course card (1:1 square)
          items.add(
            Map<String, dynamic>.from(
              _learningTemplates[random.nextInt(_learningTemplates.length)],
            ),
          );
        }
      }
    }

    return {'pattern': pattern, 'items': items};
  }

  void _loadMore() {
    if (_isLoadingMore) return;
    setState(() {
      _isLoadingMore = true;
    });

    Future.delayed(const Duration(milliseconds: 800), () {
      if (!mounted) return;
      setState(() {
        _mosaicBlocks.add(_generateMosaicBlock());
        _isLoadingMore = false;
      });
    });
  }

  Future<void> _fetchHomeFeed() async {
    try {
      final feed = await FeedRepository.getHomeFeed(perPage: 15);
      if (mounted && feed.items.isNotEmpty) {
        setState(() {
          for (final item in feed.items) {
            final type = item['content_type'];
            if (type == 'material') {
              final title = item['title'] ?? '';
              if (!_learningTemplates.any((t) => t['title'] == title)) {
                _learningTemplates.insert(0, {
                  "type": "learning",
                  "title": title,
                  "instructor": "Master Trainer VBAT",
                  "duration": "${((item['duration_seconds'] ?? 600) / 60).toInt()}:00",
                  "views": "2.4K",
                  "image": "assets/images/course_soldering.png",
                  "videoUrl": item['youtube_url'] ?? "https://www.youtube.com/watch?v=drcMv73jEGE",
                  "badge": "FREE",
                });
              }
            } else if (type == 'product') {
              final name = item['name'] ?? '';
              if (!_productTemplates.any((p) => p['name'] == name)) {
                _productTemplates.insert(0, {
                  "id": item['id'],
                  "type": "product",
                  "name": name,
                  "price": _formatRupiah(item['price'] ?? 0),
                  "rating": "",
                  "sold": "",
                  "image": item['image'] ?? "",
                  "isMitra": true,
                  "partner": item['sponsor']?['name'] ?? "",
                  "link": item['shopee_url'] ?? "https://shopee.co.id/brader_parts",
                });
              }
            }
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _refreshAll() async {
    await Future.wait([
      _fetchHeroSliders(),
      _fetchShopHorizontalBanners(),
      _fetchBestDeals(),
      _fetchCardSliders(),
      _fetchHomeFeed(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgLight,
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        color: _primaryBlue,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
          slivers: _buildSlivers(context),
        ),
      ),
    );
  }

  // --- Dynamic Slivers Generator (Alternating Grid & Full Width Blocks) ---
  List<Widget> _buildSlivers(BuildContext context) {
    List<Widget> slivers = [];

    // 1. Header Sliver
    slivers.add(const HomeHeaderSliver());

    // 2. Quick Actions Container (Sirkuit IconTile)
    slivers.add(
      SliverToBoxAdapter(
        child: Container(
          color: _cardColor,
          padding: const EdgeInsets.symmetric(vertical: SirkuitSpacing.s12),
          child: SizedBox(
            height: 58,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: SirkuitSpacing.s16),
              physics: const BouncingScrollPhysics(),
              children: [
                _buildQuickAction(
                  SirkuitIconName.certificate,
                  SirkuitIconHue.green,
                  'Sertifikat Saya',
                  'Lihat pencapaian',
                  onTap: () => context.push('/certificate'),
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                _buildQuickAction(
                  SirkuitIconName.flame,
                  SirkuitIconHue.orange,
                  'Streak Belajar',
                  '3 hari beruntun!',
                  onTap: () => _showStreakDialog(),
                ),
                const SizedBox(width: SirkuitSpacing.s12),
                _buildQuickAction(
                  SirkuitIconName.kta,
                  SirkuitIconHue.blue,
                  'Member VBat',
                  'Akses Alumni',
                  onTap: () => context.push('/subscription'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // 3. Grid Menu Ikon Utama (5 Icons Duotone Sirkuit) + Banner Promo
    slivers.add(
      SliverToBoxAdapter(
        child: Container(
          color: _cardColor,
          margin: const EdgeInsets.only(bottom: SirkuitSpacing.s4),
          padding: const EdgeInsets.fromLTRB(
            SirkuitSpacing.s16,
            SirkuitSpacing.s4,
            SirkuitSpacing.s16,
            0,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildIconMenu(
                    SirkuitIconName.course,
                    SirkuitIconHue.blue,
                    'Kelas Saya',
                    badge: '',
                    onTap: () {
                      SessionManager.currentTabIndex.value = 2; // Belajar Tab
                    },
                  ),
                  _buildIconMenu(
                    SirkuitIconName.tools,
                    SirkuitIconHue.orange,
                    'Alat Servis',
                    badge: 'PROMO',
                    badgeColor: _tokens.badgePromo,
                    badgeTextColor: _tokens.badgeOnPromo,
                    onTap: () {
                      SessionManager.currentTabIndex.value = 1; // Shop Tab
                    },
                  ),
                  _buildIconMenu(
                    SirkuitIconName.crown,
                    SirkuitIconHue.amber,
                    'VBat Premium',
                    badge: 'VIP',
                    badgeColor: SirkuitColors.tierGold,
                    badgeTextColor: _tokens.badgeOnPromo,
                    onTap: () => context.push('/pricelist'),
                  ),
                  _buildIconMenu(
                    SirkuitIconName.megaphone,
                    SirkuitIconHue.blue,
                    'Pusat Informasi',
                    badge: '',
                    onTap: () {
                      SessionManager.currentTabIndex.value = 3; // Informasi Tab
                    },
                  ),
                  _buildIconMenu(
                    SirkuitIconName.partner,
                    SirkuitIconHue.sky,
                    'Mitra',
                    badge: '',
                    onTap: () {
                      SessionManager.currentTabIndex.value = 1;
                    },
                  ),
                ],
              ),
              // Banner Promo Ala Tokopedia (menggantikan Kategori)
              _buildPromoBannerSlider(),
              // Event Promo Carousel (EVENT-02)
              if (_activeDiscountEvents.isNotEmpty)
                EventPromoCarousel(
                  events: _activeDiscountEvents,
                  margin: const EdgeInsets.only(top: 8, bottom: 4),
                ),
            ],
          ),
        ),
      ),
    );

    // POIN 8: Best Deal - produk dari mitra sponsor
    slivers.add(
      SliverToBoxAdapter(
        child: Container(
          color: _cardColor,
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GestureDetector(
                    onTap: () {
                      context.push('/best-deals');
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [_orangeSale, const Color(0xFFFF9800)],
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        boxShadow: [
                          BoxShadow(
                            color: _orangeSale.withValues(alpha: 0.3),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        children: const [
                          Icon(
                            Icons.workspace_premium_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          SizedBox(width: 4),
                          Text(
                            "BEST DEAL",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 12,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  // POIN 8: label mitra
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: _isDark ? const Color(0xFF3B2B15) : const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFFFFB300).withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      children: const [
                        Icon(
                          Icons.verified_rounded,
                          color: Color(0xFFFFB300),
                          size: 10,
                        ),
                        SizedBox(width: 3),
                        Text(
                          "Produk Mitra",
                          style: TextStyle(
                            color: Color(0xFFE65100),
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  // APP-01: Navigasi tombol Best Deal di Beranda langsung ke Best Deals Page
                  GestureDetector(
                    onTap: () {
                      context.push('/best-deals');
                    },
                    child: Row(
                      children: [
                        Text(
                          "Lihat Semua",
                          style: TextStyle(
                            color: _primaryBlue,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: _primaryBlue,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 170,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: _bestDeals.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final item = _bestDeals[idx];
                    final origPrice = _formatRupiah(item['price'] ?? 0);
                    final discPrice = _formatRupiah(item['discount_price'] ?? item['price'] ?? 0);
                    final discPercent = "${item['discount_percentage'] ?? 15}%";
                    final partnerName = item['sponsor'] != null && item['sponsor']['name'] != null
                        ? item['sponsor']['name'].toString()
                        : (item['partner'] ?? 'BraderParts');
                    return _buildBestDealCard(
                      item['name'] ?? '',
                      discPrice,
                      origPrice,
                      discPercent,
                      item['image'] ?? 'assets/images/product_battery.png',
                      partner: partnerName,
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // POIN 5: Banner Sponsor antara Flash Sale dan Rekomendasi diganti dengan gambar statis
    slivers.add(SliverToBoxAdapter(child: _buildStaticSeparatorBanner()));

    // 5. Header Rekomendasi
    slivers.add(
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: [
              Text(
                "Rekomendasi Untukmu",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _textDark,
                ),
              ),
              const Spacer(),
              const Icon(
                Icons.star_outline_rounded,
                color: Colors.grey,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );

    // 6. Mosaic blocks — setiap blok = 4 baris × 2 kolom (8 card), lalu jeda banner statis
    for (int blockIdx = 0; blockIdx < _mosaicBlocks.length; blockIdx++) {
      slivers.add(
        SliverToBoxAdapter(
          child: _buildMosaicBlock(context, _mosaicBlocks[blockIdx]),
        ),
      );
      // Separator setelah setiap blok 8 card: Gambar PHOTO-2026-07-22-20-20-24 statis tanpa slider
      slivers.add(SliverToBoxAdapter(child: _buildStaticSeparatorBanner()));
    }

    // 7. Loading skeleton
    if (_isLoadingMore) {
      slivers.add(
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                Expanded(child: ProductCardSkeleton()),
                SizedBox(width: 12),
                Expanded(child: ProductCardSkeleton()),
              ],
            ),
          ),
        ),
      );
    }

    // POIN 14: Hardware Solution Section
    slivers.add(SliverToBoxAdapter(child: _buildHardwareSolutionSection()));

    // 8. Safe area padding
    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 100)));

    return slivers;
  }

  // ---- MOSAIC BLOCK BUILDER ----
  // Layout Masonry (2 kolom independen):
  // x = produk / banner (rasio portrait 0.68), y = kursus (rasio kotak 1:1 mutlak).
  // Karena setiap pola di _mosaicPatterns memiliki tepat 2 'x' dan 2 'y' di tiap kolomnya,
  // maka total tinggi kolom kiri dan kanan selalu persis sama (tidak ada gap di akhir block!).
  Widget _buildMosaicBlock(BuildContext context, Map<String, dynamic> block) {
    final pattern = (block['pattern'] as List)
        .map((r) => (r as List).cast<String>())
        .toList();
    final items = (block['items'] as List).cast<Map<String, dynamic>>();

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: LayoutBuilder(
        builder: (_, constraints) {
          final int cols = SirkuitBreakpoints.productColumns(
            constraints.maxWidth,
          );
          if (cols > 2) {
            final flatCells = <({String type, Map<String, dynamic> item})>[];
            for (int row = 0; row < 4; row++) {
              flatCells.add((type: pattern[row][0], item: items[row * 2]));
              flatCells.add((type: pattern[row][1], item: items[row * 2 + 1]));
            }
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 0.72,
              ),
              itemCount: flatCells.length,
              itemBuilder: (ctx, idx) =>
                  _buildMosaicCell(ctx, flatCells[idx].type, flatCells[idx].item),
            );
          }

          final cw = (constraints.maxWidth - 6) / 2; // lebar tiap kolom / card

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Kolom Kiri (indeks item genap: 0, 2, 4, 6)
              Expanded(
                child: Column(
                  children: List.generate(4, (row) {
                    final type = pattern[row][0];
                    final item = items[row * 2];
                    final h = type == 'x' ? cw / 0.68 : cw;

                    return Padding(
                      padding: EdgeInsets.only(bottom: row < 3 ? 6 : 0),
                      child: SizedBox(
                        width: cw,
                        height: h,
                        child: _buildMosaicCell(context, type, item),
                      ),
                    );
                  }),
                ),
              ),
              const SizedBox(width: 6),
              // Kolom Kanan (indeks item ganjil: 1, 3, 5, 7)
              Expanded(
                child: Column(
                  children: List.generate(4, (row) {
                    final type = pattern[row][1];
                    final item = items[row * 2 + 1];
                    final h = type == 'x' ? cw / 0.68 : cw;

                    return Padding(
                      padding: EdgeInsets.only(bottom: row < 3 ? 6 : 0),
                      child: SizedBox(
                        width: cw,
                        height: h,
                        child: _buildMosaicCell(context, type, item),
                      ),
                    );
                  }),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // Pilih widget berdasarkan type cell
  Widget _buildMosaicCell(
    BuildContext context,
    String type,
    Map<String, dynamic> item,
  ) {
    if (item['type'] == 'banner_sponsor') {
      return SponsorSliderCard(banners: _cardSliders);
    }
    // x = product (portrait), y = course (1:1 square)
    return type == 'x'
        ? _buildZStackProductCard(context, item)
        : _buildZStackCourseCard(context, item);
  }

  Widget _buildZStackProductCard(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final bool isMitra = item['isMitra'] == true;
    final String? partner = item['partner'] as String?;

    return GestureDetector(
      onTap: () => context.push('/product-detail', extra: item),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Gambar produk (full cover)
            Image.asset(
              item['image'] ?? '',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFFE8EAF6),
                child: Icon(
                  Icons.inventory_2_rounded,
                  color: _primaryBlue.withValues(alpha: 0.4),
                  size: 36,
                ),
              ),
            ),
            // Gradient overlay gelap 70% dari bawah
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0xB3000000)],
                  stops: [0.35, 1.0],
                ),
              ),
            ),
            // Badge "PRODUK" pojok kiri atas
            Positioned(
              top: 7,
              left: 7,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: _primaryBlue,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'PRODUK',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 7,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
            // Badge "MITRA" pojok kanan atas (jika ada)
            if (isMitra)
              Positioned(
                top: 7,
                right: 7,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB300),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      Icon(
                        Icons.verified_rounded,
                        color: Colors.white,
                        size: 8,
                      ),
                      SizedBox(width: 2),
                      Text(
                        'MITRA',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 7,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            // Info overlay di bawah (nama, rating, harga)
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isMitra && partner != null) ...[
                    Row(
                      children: [
                        const Icon(
                          Icons.store_rounded,
                          size: 9,
                          color: Color(0xFFFFD54F),
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            partner,
                            style: const TextStyle(
                              color: Color(0xFFFFD54F),
                              fontSize: 9,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                  ],
                  Text(
                    item['name'] ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        color: Colors.amber,
                        size: 10,
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        child: Text(
                          '${item['rating'] ?? ''} • ${item['sold'] ?? ''} terjual',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item['price'] ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- COURSE CARD: 1:1 square mutlak ----
  Widget _buildZStackCourseCard(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final String badge = item['badge'] ?? 'FREE';
    final bool isPremium = badge == 'PREMIUM';

    return GestureDetector(
      onTap: () {
        // Memutar video langsung di dalam aplikasi (In-App Video Player)
        context.push('/video-player', extra: {...item, 'isPreview': true});
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: const Color(0xFF0D0D1A)),
            VideoPreviewWidget(
              videoUrl:
                  item['videoUrl'] ??
                  'assets/videos/VIDEO-2026-07-26-21-31-11.mp4',
              fallbackImage: item['image'] ?? '',
            ),
            // Gradient gelap dari bawah agar teks terbaca jelas
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x33000000), Color(0xD9000000)],
                  stops: [0.3, 1.0],
                ),
              ),
            ),
            // Tombol play di tengah
            Center(
              child: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.55),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 24,
                ),
              ),
            ),
            // Badge KURSUS di pojok kiri atas
            Positioned(
              top: 7,
              left: 7,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.red.shade600,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'KURSUS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 7,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ),
            // Badge FREE / PREMIUM di pojok kanan atas
            Positioned(
              top: 7,
              right: 7,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: isPremium
                      ? const Color(0xFF7B1FA2)
                      : Colors.green.shade600,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  badge,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 7,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            // Info teks di pojok kiri bawah (overlay di atas foto)
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    item['title'] ?? '',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      height: 1.2,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_rounded,
                        color: Color(0xFF90CAF9),
                        size: 10,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          item['instructor'] ?? '',
                          style: const TextStyle(
                            color: Color(0xFF90CAF9),
                            fontSize: 9,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (item['duration'] != null) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        const Icon(
                          Icons.access_time_rounded,
                          color: Colors.white70,
                          size: 9,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          item['duration'],
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 8,
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(
                          Icons.visibility_rounded,
                          color: Colors.white70,
                          size: 9,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          item['views'] ?? '',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 8,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- BANNER PROMO SLIDER (GAYA TOKOPEDIA - HERO SLIDER) ----
  Widget _buildPromoBannerSlider() {
    return HorizontalSponsorSlider(
      key: const ValueKey('home_top_hero_slider'),
      banners: _promoBanners,
      margin: const EdgeInsets.only(top: 14, bottom: 12),
      aspectRatio: 2.7,
      borderRadius: 12,
    );
  }

  void _showSponsorDetailDialog(BuildContext context, Map<String, dynamic> promo) {
    final String title = promo["title"] ?? "Promo Spesial";
    final String description = promo["description"] ?? "";
    final String sponsor = promo["sponsor"] ?? "Official Sponsor";
    final String tier = promo["tier"] ?? "PARTNER";
    final String targetUrl = promo["target_url"] ?? "https://shopee.co.id";
    final String image = promo["image"] ?? "";

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // APP-02: Standardisasi tampilan nama & ikon tier
                  SponsorTierBadge(
                    rawTier: tier,
                    fontSize: 11,
                    iconSize: 14,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    iconSource: SponsorTierStore.iconFor(tier),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (image.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: AspectRatio(
                    aspectRatio: 2.2,
                    child: Image.asset(
                      image,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        color: const Color(0xFFF1F3FF),
                        child: const Icon(Icons.local_offer, size: 40, color: Color(0xFF1B4F9B)),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              Text(
                sponsor,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF737782),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF001944),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 13,
                  color: Color(0xFF4A5568),
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await SafeLink.open(context, targetUrl);
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text(
                    "Kunjungi Sponsor",
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF1B4F9B),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- SEPARATOR BANNER (HORIZONTAL SLIDER SPONSOR - SAMA PERSIS DENGAN SHOP) ----
  Widget _buildStaticSeparatorBanner() {
    return HorizontalSponsorSlider(
      key: const ValueKey('home_bottom_horizontal_separator_slider'),
      banners: _horizontalSponsorBanners,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      aspectRatio: 2.7,
      borderRadius: 12,
    );
  }

  // POIN 14: Hardware Solution Section
  Widget _buildHardwareSolutionSection() {
    final List<Map<String, dynamic>> solutions = [
      {
        "brand": "iPhone",
        "model": "iPhone 11–14 Series",
        "icon": Icons.phone_iphone_rounded,
        "color": const Color(0xFF1B4F9B),
        "topics": ["LCD Replacement", "IC Power", "TrueTone", "Face ID"],
        "count": "24 Materi",
      },
      {
        "brand": "Samsung",
        "model": "Galaxy A & S Series",
        "icon": Icons.phone_android_rounded,
        "color": const Color(0xFF1428A0),
        "topics": ["Charging Port", "Kamera", "Touchscreen", "Boot Loop"],
        "count": "18 Materi",
      },
      {
        "brand": "Xiaomi",
        "model": "Redmi & POCO Series",
        "icon": Icons.smartphone_rounded,
        "color": const Color(0xFFFF6900),
        "topics": ["Baterai", "Layar", "Mikrofon", "Speaker"],
        "count": "15 Materi",
      },
      {
        "brand": "OPPO",
        "model": "Reno & A Series",
        "icon": Icons.phone_rounded,
        "color": const Color(0xFF1D7348),
        "topics": ["Charger IC", "LCD", "Sensor", "Software"],
        "count": "12 Materi",
      },
      {
        "brand": "Vivo",
        "model": "Y & V Series",
        "icon": Icons.phone_callback_rounded,
        "color": const Color(0xFF4154AF),
        "topics": ["Back Cover", "LCD", "Kamera", "Signal"],
        "count": "10 Materi",
      },
    ];

    return Container(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _orangeSale.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.memory_rounded, color: _orangeSale, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        "HARDWARE SOLUTION",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: _orangeSale,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () => context.push('/hardware-solution'),
                  child: Row(
                    children: [
                      Text(
                        "Lihat Semua",
                        style: TextStyle(
                          fontSize: 11,
                          color: _primaryBlue,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: _primaryBlue,
                        size: 14,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, bottom: 8),
            child: Text(
              "Panduan perbaikan per tipe & merek HP",
              style: TextStyle(fontSize: 11, color: _textGray),
            ),
          ),
          SizedBox(
            height: 148,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              itemCount: solutions.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final sol = solutions[index];
                final color = sol["color"] as Color;
                final topics = sol["topics"] as List<String>;
                return GestureDetector(
                  onTap: () => context.push('/hardware-solution'),
                  child: Container(
                    width: 160,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color.withValues(alpha: 0.2)),
                    ),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    sol["icon"] as IconData,
                                    color: color,
                                    size: 18,
                                  ),
                                ),
                                Positioned(
                                  right: 0,
                                  bottom: 0,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade300,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.lock_rounded,
                                      color: Colors.grey.shade700,
                                      size: 10,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sol["brand"] as String,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: color,
                                    ),
                                  ),
                                  Text(
                                    sol["count"] as String,
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: color.withValues(alpha: 0.7),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          sol["model"] as String,
                          style: TextStyle(fontSize: 10, color: _textGray),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 4,
                          runSpacing: 4,
                          children: topics
                              .take(3)
                              .map(
                                (t) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    t,
                                    style: TextStyle(
                                      fontSize: 8,
                                      color: color,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // POIN 13: Horizontal Promo Card - muncul di setiap selingan
  Widget _buildHorizontalPromoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color1,
    required Color color2,
    required String badge,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap ?? () => SessionManager.currentTabIndex.value = 1,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        height: 72,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color1, color2],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: color1.withValues(alpha: 0.25),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        height: 1.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: Colors.white,
                    size: 12,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // POIN 12 & 5: Banner sponsor horizontal strip - jumlah sesuai admin config
  Widget _buildSponsorBannerStrip({int? maxCount}) {
    final List<Map<String, dynamic>> sponsors = [
      {
        "name": "BraderParts",
        "tagline": "Sparepart Original Bergaransi",
        "color1": const Color(0xFF1B4F9B),
        "color2": const Color(0xFF3B7ED9),
        "badge": "OFFICIAL PARTNER",
        "icon": Icons.verified_rounded,
      },
      {
        "name": "TITAN Tools",
        "tagline": "Peralatan Servis Presisi Tinggi",
        "color1": const Color(0xFF2D2D2D),
        "color2": const Color(0xFF555555),
        "badge": "TOOLS PARTNER",
        "icon": Icons.build_circle_rounded,
      },
      {
        "name": "BT-ACC Battery",
        "tagline": "Baterai Original & Tahan Lama",
        "color1": const Color(0xFFB8860B),
        "color2": const Color(0xFFFFD700),
        "badge": "BATTERY PARTNER",
        "icon": Icons.battery_charging_full_rounded,
      },
    ];

    // POIN 12: Batasi jumlah sponsor sesuai konfigurasi admin (3-6)
    final displayedSponsors = sponsors
        .take(maxCount ?? _adminSponsorCount)
        .toList();

    return Container(
      margin: const EdgeInsets.fromLTRB(0, 0, 0, 4),
      color: _bgLight,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: Row(
              children: [
                Container(
                  width: 3,
                  height: 14,
                  decoration: BoxDecoration(
                    color: _primaryBlue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  "Sponsor & Mitra VBat",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                const Spacer(),
                Text(
                  "Lihat Semua",
                  style: TextStyle(
                    fontSize: 11,
                    color: _primaryBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: _primaryBlue,
                  size: 14,
                ),
              ],
            ),
          ),
          // POIN 12: info jumlah sponsor aktif
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Text(
              "${displayedSponsors.length} sponsor aktif",
              style: TextStyle(fontSize: 9, color: _textGray),
            ),
          ),
          SizedBox(
            height: 76,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              itemCount: displayedSponsors.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final s = displayedSponsors[index];
                return GestureDetector(
                  onTap: () => SessionManager.currentTabIndex.value = 1,
                  child: Container(
                    width: 220,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [s["color1"] as Color, s["color2"] as Color],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: (s["color1"] as Color).withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            s["icon"] as IconData,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.25),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  s["badge"] as String,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 7,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s["name"] as String,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Text(
                                s["tagline"] as String,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.85),
                                  fontSize: 9,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_ios_rounded,
                          color: Colors.white,
                          size: 12,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }

  // --- Aksi Cepat Item (Sirkuit IconTile) ---
  Widget _buildQuickAction(
    SirkuitIconName icon,
    SirkuitIconHue hue,
    String title,
    String subtitle, {
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: SirkuitSpacing.s12,
          vertical: SirkuitSpacing.s8,
        ),
        decoration: BoxDecoration(
          color: _isDark ? _tokens.bgSurfaceRaised : _tokens.bgMuted,
          border: Border.all(color: _borderColor),
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        ),
        child: Row(
          children: [
            SirkuitIconTile(
              icon: icon,
              hue: hue,
              size: SirkuitIconTileSize.s40,
            ),
            const SizedBox(width: SirkuitSpacing.s8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: SirkuitTypography.labelMd(_textDark),
                ),
                Text(
                  subtitle,
                  style: SirkuitTypography.bodySm(_textGray).copyWith(fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- Menu Utama Ikon (Sirkuit IconTile 48dp) ---
  Widget _buildIconMenu(
    SirkuitIconName icon,
    SirkuitIconHue hue,
    String label, {
    required String badge,
    Color badgeColor = Colors.transparent,
    Color badgeTextColor = Colors.white,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                SirkuitIconTile(
                  icon: icon,
                  hue: hue,
                  size: SirkuitIconTileSize.s48,
                ),
                if (badge.isNotEmpty)
                  Positioned(
                    top: -6,
                    right: -6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(SirkuitSpacing.r8),
                        border: Border.all(color: _cardColor, width: 1.5),
                      ),
                      child: Text(
                        badge,
                        style: SirkuitTypography.labelSm(badgeTextColor).copyWith(
                          fontSize: 8,
                          height: 1.1,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: SirkuitSpacing.s8),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: SirkuitTypography.bodySm(_textDark).copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                height: 1.25,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // POIN 6 & 8 & APP-01: Best Deal Card navigasi langsung ke Best Deals Page
  Widget _buildBestDealCard(
    String name,
    String price,
    String originalPrice,
    String discount,
    String assetImage, {
    required String partner,
  }) {
    return GestureDetector(
      onTap: () {
        context.push('/best-deals');
      },
      child: Container(
        width: 136,
        decoration: BoxDecoration(
          color: _tokens.bgSurface,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          border: Border.all(color: _borderColor),
          boxShadow: SirkuitShadows.card(_isDark),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    color: _tokens.bgMuted,
                    child: assetImage.startsWith('http')
                        ? Image.network(
                            assetImage,
                            fit: BoxFit.cover,
                            cacheWidth: _decodePx(context, 136),
                            errorBuilder: (context, error, stackTrace) => Center(
                              child: Icon(
                                Icons.phone_android_rounded,
                                color: _tokens.textTertiary,
                                size: 36,
                              ),
                            ),
                          )
                        : Image.asset(
                            assetImage,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Center(
                              child: Icon(
                                Icons.phone_android_rounded,
                                color: _tokens.textTertiary,
                                size: 36,
                              ),
                            ),
                          ),
                  ),
                  if (discount != '0%' && discount != '0')
                    Positioned(
                      top: 6,
                      left: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: _tokens.badgePromo,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '-$discount'.replaceAll('--', '-'),
                          style: SirkuitTypography.labelSm(
                            _tokens.badgeOnPromo,
                          ).copyWith(fontSize: 10, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: SirkuitColors.tierGold,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            color: Color(0xFF1A0B00),
                            size: 8,
                          ),
                          SizedBox(width: 2),
                          Text(
                            'MITRA',
                            style: TextStyle(
                              color: Color(0xFF1A0B00),
                              fontSize: 7,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(SirkuitSpacing.s8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.store_rounded,
                        size: 10,
                        color: _tokens.textWarning,
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          partner,
                          style: SirkuitTypography.labelSm(_tokens.textWarning)
                              .copyWith(fontSize: 9),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SirkuitTypography.labelMd(_textDark),
                  ),
                  if (discount != '0%' && discount != '0') ...[
                    const SizedBox(height: 2),
                    Text(
                      originalPrice,
                      style: SirkuitTypography.bodySm(_tokens.textTertiary)
                          .copyWith(
                            fontSize: 10,
                            decoration: TextDecoration.lineThrough,
                          ),
                    ),
                  ],
                  Text(
                    price,
                    style: SirkuitTypography.priceMd(_tokens.textPrice).copyWith(
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Grid Card Builder (Shopee E-commerce Style) ---
  Widget _buildGridCard(BuildContext context, Map<String, dynamic> item) {
    final bool isProduct = item["type"] == "product";
    // POIN 10: cek apakah produk mitra
    final bool isMitra = item["isMitra"] == true;
    final String? partnerName = item["partner"] as String?;
    // Random location & shipping tags
    final List<String> locations = [
      "Jakarta Selatan",
      "Bandung",
      "Surabaya",
      "Tangerang",
      "Bekasi",
    ];
    final String locationKey = isProduct
        ? item["name"].toString()
        : (item["title"] ?? "").toString();
    final String location = locations[locationKey.length % locations.length];
    final bool hasFreeShipping = (locationKey.length % 3 == 0);

    return GestureDetector(
      onTap: () {
        if (isProduct) {
          context.push('/product-detail', extra: item);
        } else {
          context.push('/course-detail');
        }
      },
      child: Container(
        decoration: BoxDecoration(
          color: _isDark ? const Color(0xFF243042) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          // POIN 9: border berbeda: produk abu, video merah tipis
          border: Border.all(
            color: isProduct
                ? (isMitra
                      ? const Color(0xFFFFB300).withValues(alpha: 0.4)
                      : _borderColor)
                : Colors.red.withValues(alpha: 0.15),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // POIN 9: Produk pakai rasio portrait (0.85), video tetap kotak (1.0)
            AspectRatio(
              aspectRatio: isProduct ? 0.85 : 1.0,
              child: Stack(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: isProduct 
                          ? (_isDark ? const Color(0xFF1E2430) : Colors.grey.shade50) 
                          : Colors.black,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(8),
                      ),
                      child: !isProduct
                          ? VideoPreviewWidget(
                              videoUrl:
                                  item["videoUrl"] ??
                                  "assets/videos/VIDEO-2026-07-26-21-31-11.mp4",
                              fallbackImage: item["image"] ?? "",
                            )
                          : (item["image"] != null && item["image"].toString().startsWith('http'))
                              ? LayoutBuilder(
                                  builder: (context, box) => Image.network(
                                    item["image"].toString(),
                                    fit: BoxFit.cover,
                                    width: double.infinity,
                                    height: double.infinity,
                                    // Portrait box: bound the height so cover never upscales.
                                    cacheHeight: _decodePx(context, box.maxHeight),
                                    errorBuilder: (context, error, stackTrace) =>
                                        Center(
                                          child: Icon(
                                            Icons.handyman_rounded,
                                            color: _primaryBlue,
                                            size: 36,
                                          ),
                                        ),
                                  ),
                                )
                              : Image.asset(
                                  (item["image"] != null && item["image"].toString().isNotEmpty)
                                      ? item["image"].toString()
                                      : 'assets/images/product_1.png',
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  height: double.infinity,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Center(
                                        child: Icon(
                                          Icons.handyman_rounded,
                                          color: _primaryBlue,
                                          size: 36,
                                        ),
                                      ),
                                ),
                    ),
                  ),
                  // POIN 1: Overlay play button preview untuk card kursus
                  if (!isProduct)
                    Positioned.fill(
                      child: Center(
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2),
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 22,
                          ),
                        ),
                      ),
                    ),
                  // POIN 1: Label durasi untuk card kursus (pojok kanan bawah)
                  if (!isProduct && item["duration"] != null)
                    Positioned(
                      bottom: 6,
                      right: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item["duration"] as String,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  // Badge tag (PRODUK / KURSUS)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isProduct ? _primaryBlue : Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isProduct ? "PRODUK" : "KURSUS",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                  // POIN 10: Badge Mitra khusus untuk produk dari sponsor
                  if (isProduct && isMitra && partnerName != null)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [Color(0xFFFFB300), Color(0xFFFF8F00)],
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.verified_rounded,
                              color: Colors.white,
                              size: 9,
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                partnerName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 8,
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  // Free shipping badge (hanya untuk non-mitra)
                  else if (isProduct && hasFreeShipping && !isMitra)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(color: Colors.green.shade600),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_shipping_outlined,
                              color: Colors.white,
                              size: 10,
                            ),
                            SizedBox(width: 3),
                            Text(
                              "Gratis Ongkir",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Info Area
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 6, 8, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nama produk/kursus - max 2 baris
                    Text(
                      isProduct ? item["name"] : item["title"],
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: _textDark,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    // Rating & sold / instructor
                    if (isProduct)
                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color: Colors.amber,
                            size: 12,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            "${item['rating']}",
                            style: TextStyle(fontSize: 10, color: _textGray),
                          ),
                          Text(
                            " • ${item['sold']} terjual",
                            style: TextStyle(fontSize: 10, color: _textGray),
                          ),
                        ],
                      )
                    else
                      Row(
                        children: [
                          const Icon(
                            Icons.person_rounded,
                            color: Colors.grey,
                            size: 12,
                          ),
                          const SizedBox(width: 2),
                          Expanded(
                            child: Text(
                              item["instructor"],
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 10, color: _textGray),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                    // Harga - paling menonjol
                    Text(
                      isProduct ? item["price"] : (item["badge"] ?? "GRATIS"),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isProduct ? _primaryBlue : _primaryBlue,
                        fontSize: 14,
                      ),
                    ),
                    // Lokasi
                    if (isProduct)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 10,
                              color: _textGray,
                            ),
                            const SizedBox(width: 2),
                            Expanded(
                              child: Text(
                                location,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 9, color: _textGray),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Partner Banner ---
  Widget _buildPartnerBannerWidget() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      height: 110,
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.asset(
          'assets/images/banner_braderparts.png',
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [_primaryBlue, Colors.blue.shade900],
              ),
            ),
            child: const Center(
              child: Text(
                // CW-09: nama mitra tidak lagi dipatok di kode.
                "MITRA RESMI VBAT",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showStreakDialog() {
    final tokens = _tokens;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        ),
        title: Row(
          children: [
            const SirkuitIconTile(
              icon: SirkuitIconName.flame,
              hue: SirkuitIconHue.orange,
              size: SirkuitIconTileSize.s40,
            ),
            const SizedBox(width: SirkuitSpacing.s12),
            Expanded(
              child: Text(
                'Streak Belajar',
                style: SirkuitTypography.titleMd(tokens.textPrimary),
              ),
            ),
          ],
        ),
        content: Text(
          'Hebat! Anda telah belajar 3 hari berturut-turut. Pertahankan streak Anda untuk mendapatkan bonus poin!',
          style: SirkuitTypography.bodyMd(tokens.textSecondary),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: tokens.actionPrimary,
              foregroundColor: tokens.actionOnPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              ),
            ),
            child: const Text('Mantap'),
          ),
        ],
      ),
    );
  }

  void _showMemberDialog() {
    final tokens = _tokens;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(SirkuitSpacing.r16),
        ),
        title: Row(
          children: [
            const SirkuitIconTile(
              icon: SirkuitIconName.kta,
              hue: SirkuitIconHue.blue,
              size: SirkuitIconTileSize.s40,
            ),
            const SizedBox(width: SirkuitSpacing.s12),
            Expanded(
              child: Text(
                'Member VBat',
                style: SirkuitTypography.titleMd(tokens.textPrimary),
              ),
            ),
          ],
        ),
        content: Text(
          'Sebagai Member VBat, Anda berhak mendapatkan diskon 10% untuk semua pembelian suku cadang di BraderParts resmi.',
          style: SirkuitTypography.bodyMd(tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

// --- Sliding Banner Card Widget (Auto Sliding Carousel) ---
class SlidingBannerCardWidget extends StatefulWidget {
  const SlidingBannerCardWidget({super.key});

  @override
  State<SlidingBannerCardWidget> createState() =>
      _SlidingBannerCardWidgetState();
}

class _SlidingBannerCardWidgetState extends State<SlidingBannerCardWidget> {
  late final PageController _pageController;
  Timer? _sliderTimer;
  int _currentPage = 0;

  final List<Map<String, dynamic>> _promoBanners = [
    {
      "title": "Diskon Alat & Suku Cadang",
      "desc": "Hemat s.d 30% khusus hari ini",
      "color1": const Color(0xFFFD761A),
      "color2": const Color(0xFFFF9800),
      "image": "assets/images/banner_promo_diskon.png",
      "badge": "PROMO KILAT",
    },
    {
      "title": "Mitra Resmi BraderParts",
      "desc": "Modul eksklusif & parts original",
      "color1": const Color(0xFF1B4F9B),
      "color2": const Color(0xFF3B7ED9),
      "image": "assets/images/banner_braderparts.png",
      "badge": "OFFICIAL PARTNER",
    },
    {
      "title": "Gratis Ongkir Spesial",
      "desc": "Min. belanja 50rb se-Indonesia",
      "color1": const Color(0xFF03AC0E),
      "color2": const Color(0xFF2ECC71),
      "image": null,
      "badge": "FREE SHIPPING",
    },
  ];

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    _sliderTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!mounted || !_pageController.hasClients) return;
      final nextPage = (_currentPage + 1) % _promoBanners.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: _promoBanners.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                final promo = _promoBanners[index];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    if (promo["image"] != null)
                      Image.asset(
                        promo["image"]!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [promo["color1"]!, promo["color2"]!],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [promo["color1"]!, promo["color2"]!],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                      ),
                    // Semi-transparent gradient overlay for better text readability
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.black.withValues(alpha: 0.15),
                            Colors.black.withValues(alpha: 0.65),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              promo["badge"]!,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            promo["title"]!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            promo["desc"]!,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
            Positioned(
              bottom: 8,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _promoBanners.length,
                  (index) => Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: _currentPage == index ? 12 : 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(
                        alpha: _currentPage == index ? 0.9 : 0.4,
                      ),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Partner Logo Card Widget (1-cell Grid Card) ---
class PartnerLogoCardWidget extends StatelessWidget {
  final Map<String, dynamic> partner;
  const PartnerLogoCardWidget({super.key, required this.partner});

  void _showPartnerDetailDialog(BuildContext context, String partnerName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.verified_rounded, color: Colors.blue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                partnerName,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF001944),
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Mitra Distribusi Resmi & Terverifikasi VBat Ponsel.",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Color(0xFF001944),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "Menyediakan suku cadang smartphone asli bergaransi, tools perbaikan presisi, serta dukungan pasokan reguler untuk seluruh alumni dan teknisi VBat.",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    color: Colors.blue,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Jaminan 100% Produk Original",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue.shade900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Tutup"),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              SessionManager.currentTabIndex.value = 1;
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1B4F9B),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text("Lihat Produk"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showPartnerDetailDialog(context, partner["name"]),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.01),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: partner["color"] ?? Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: partner["image"] != null
                      ? ClipOval(
                          child: Image.asset(
                            partner["image"],
                            fit: BoxFit.cover,
                          ),
                        )
                      : Icon(
                          partner["icon"] ?? Icons.star,
                          color: partner["color"] == Colors.white
                              ? const Color(0xFF1B4F9B)
                              : Colors.white,
                          size: 26,
                        ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: partner["badge"] ?? Colors.blue,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: const Icon(
                      Icons.check,
                      color: Colors.white,
                      size: 8,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              partner["name"],
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Color(0xFF001944),
              ),
            ),
            const SizedBox(height: 4),
            // CW-05: klaim "Mitra Terverifikasi" dihapus karena tidak
            // berasal dari data.
            const Text(
              "Mitra Resmi VBAT",
              style: TextStyle(fontSize: 9, color: Colors.grey),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xFF1B4F9B).withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                "Lihat Detail",
                style: TextStyle(
                  color: Color(0xFF1B4F9B),
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Sponsor Card (banner profil mitra di pojok kiri grid mozaik Beranda) ---
class SponsorSliderCard extends StatefulWidget {
  final List<Map<String, dynamic>> banners;
  const SponsorSliderCard({super.key, this.banners = const []});

  @override
  State<SponsorSliderCard> createState() => _SponsorSliderCardState();
}

class _SponsorSliderCardState extends State<SponsorSliderCard> {
  late PageController _pageController;
  int _currentIndex = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant SponsorSliderCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.banners.length != widget.banners.length) {
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    if (widget.banners.length > 1) {
      _timer = Timer.periodic(const Duration(seconds: 4), (_) {
        if (!mounted || !_pageController.hasClients) return;
        final next = (_currentIndex + 1) % widget.banners.length;
        _pageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.banners.isEmpty) {
      return GestureDetector(
        onTap: () {
          WishlistHelper.showMarketplaceSheet(
            context,
            "Mitra Resmi VBAT",
            "https://shopee.co.id",
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.asset(
            'assets/images/banner_sponsor_1.jpg',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Container(
              color: const Color(0xFF1B4F9B),
              child: const Center(
                child: Icon(
                  Icons.image_rounded,
                  color: Colors.white54,
                  size: 40,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: PageView.builder(
        controller: _pageController,
        itemCount: widget.banners.length,
        onPageChanged: (idx) => setState(() => _currentIndex = idx),
        itemBuilder: (context, index) {
          final banner = widget.banners[index];
          final String imgPath = (banner['image'] ?? banner['media_path'] ?? '').toString();
          final String mediaType = (banner['media_type'] ?? 'image').toString().toLowerCase();
          final String thumbUrl = (banner['thumbnail_url'] ?? banner['thumbnail'] ?? '').toString();
          final String fallback = thumbUrl.isNotEmpty ? thumbUrl : 'assets/images/banner_sponsor_1.jpg';
          final String sponsorName = (banner['sponsor'] ?? 'Sponsor Vbat').toString();
          final String targetUrl = (banner['target_url'] ?? banner['link'] ?? 'https://shopee.co.id').toString();
          final bool isVideo = mediaType == 'video' ||
              imgPath.endsWith('.mp4') ||
              imgPath.endsWith('.webm') ||
              imgPath.endsWith('.mov');

          Widget mediaWidget;
          if (isVideo && imgPath.isNotEmpty) {
            mediaWidget = VideoPreviewWidget(
              videoUrl: imgPath,
              fallbackImage: fallback,
            );
          } else if (imgPath.startsWith('http')) {
            mediaWidget = Image.network(
              imgPath,
              fit: BoxFit.cover,
              cacheWidth: _decodePx(context, MediaQuery.sizeOf(context).width),
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFF1B4F9B),
                child: const Center(
                  child: Icon(Icons.broken_image_rounded, color: Colors.white54, size: 40),
                ),
              ),
            );
          } else {
            mediaWidget = Image.asset(
              imgPath.isNotEmpty ? imgPath : 'assets/images/banner_sponsor_1.jpg',
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: const Color(0xFF1B4F9B),
                child: const Center(
                  child: Icon(Icons.image_rounded, color: Colors.white54, size: 40),
                ),
              ),
            );
          }

          return GestureDetector(
            onTap: () {
              WishlistHelper.showMarketplaceSheet(
                context,
                sponsorName,
                targetUrl,
              );
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                mediaWidget,
                Positioned(
                  top: 7,
                  left: 7,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B4F9B),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'SPONSORED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 7,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// --- Shimmer Skeleton Product Card (Loading Placeholder) ---
class _ShimmerProductCard extends StatefulWidget {
  const _ShimmerProductCard();

  @override
  State<_ShimmerProductCard> createState() => _ShimmerProductCardState();
}

class _ShimmerProductCardState extends State<_ShimmerProductCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.grey.shade100),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Image placeholder
              AspectRatio(
                aspectRatio: 1.0,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(8),
                    ),
                    gradient: LinearGradient(
                      begin: Alignment(-1.0 + 2.0 * _controller.value, 0),
                      end: Alignment(-1.0 + 2.0 * _controller.value + 1.0, 0),
                      colors: [
                        Colors.grey.shade200,
                        Colors.grey.shade100,
                        Colors.grey.shade200,
                      ],
                    ),
                  ),
                ),
              ),
              // Text placeholders
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Title line 1
                      _buildShimmerBar(width: double.infinity, height: 10),
                      const SizedBox(height: 6),
                      // Title line 2
                      _buildShimmerBar(width: 100, height: 10),
                      const Spacer(),
                      // Rating line
                      _buildShimmerBar(width: 80, height: 8),
                      const SizedBox(height: 6),
                      // Price line
                      _buildShimmerBar(width: 90, height: 14),
                      const SizedBox(height: 4),
                      // Location line
                      _buildShimmerBar(width: 70, height: 8),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShimmerBar({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(4),
        gradient: LinearGradient(
          begin: Alignment(-1.0 + 2.0 * _controller.value, 0),
          end: Alignment(-1.0 + 2.0 * _controller.value + 1.0, 0),
          colors: [
            Colors.grey.shade200,
            Colors.grey.shade100,
            Colors.grey.shade200,
          ],
        ),
      ),
    );
  }
}
