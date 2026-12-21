import 'dart:async';
import 'dart:math';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/skeleton_loading.dart';
import 'package:vbat_ponsel/core/utils/media_url.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/domain/repositories/course_repository.dart';
import 'package:vbat_ponsel/features/shop/data/repositories/feed_repository.dart';
import 'home_header_sliver.dart';
import 'package:vbat_ponsel/core/widgets/video_preview_widget.dart';
import 'package:vbat_ponsel/core/widgets/horizontal_sponsor_slider.dart';
import 'package:vbat_ponsel/core/widgets/event_promo_carousel.dart';
import 'package:vbat_ponsel/core/utils/sponsor_tier_store.dart';
import 'package:vbat_ponsel/core/widgets/sponsor_tier_badge.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';
import '../widgets/flash_sale_popup_dialog.dart';
import '../widgets/latest_info_popup_dialog.dart';
import '../widgets/sponsor_ad_popup_dialog.dart';

/// Physical pixels for a [logical] extent, so network images decode at display
/// size instead of full resolution (BUG-042).
int _decodePx(BuildContext context, double logical) =>
    (logical * MediaQuery.devicePixelRatioOf(context)).round();

class HomePage extends StatefulWidget {
  final CourseRepository? courses;
  final InfoRepository? info;
  const HomePage({super.key, this.courses, this.info});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  SirkuitColors get _tokens => ThemeManager.tokens(context);
  Color get _primaryBlue => _tokens.textBrand;

  bool get _isDark => ThemeManager.isDark(context);
  Color get _bgLight => _tokens.bgCanvas;
  Color get _cardColor => _tokens.bgSurface;
  Color get _textDark => _tokens.textPrimary;
  Color get _textGray => _tokens.textSecondary;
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

  Timer? _countdownTimer;
  Duration _dealCountdown = const Duration(hours: 2, minutes: 14, seconds: 33);

  final ScrollController _scrollController = ScrollController();

  // CW-09: banner promo hanya diisi dari API /banners/hero. Tidak ada banner,
  // sponsor, atau tautan contoh di kode.
  List<Map<String, dynamic>> _promoBanners = [];

  // CW-09: banner sponsor horizontal hanya diisi dari API. Tidak ada banner,
  // sponsor, atau judul uji yang dipatok di kode.
  List<Map<String, dynamic>> _horizontalSponsorBanners = [];

  static bool _adShown = false;

  // Mosaic blocks: setiap blok punya 'pattern' (4×2 grid of 'x'/'y') dan 'items' (8 cards)
  // Dibangun secara deterministik dari data asli API tanpa pengulangan acak.
  final List<Map<String, dynamic>> _mosaicBlocks = [];
  List<Map<String, dynamic>> _mosaicTailItems = [];
  List<Map<String, dynamic>> _cardSliders = [];
  bool _isInitialLoading = true;
  bool _isLoadingMore = false;
  bool _openingMaterial = false;
  bool _loadMoreError = false;
  String? _nextHomeCursor;
  bool _hasMoreHomeItems = false;

  // Frekuensi & batas banner dari API (/feed/home & /banners/cards)
  int _homeBannerInterval = 8;
  int _homeMaxBanners = 5;
  int _cardBannerInterval = 8;
  int _cardBannerMaxSlots = 10;

  // Produk rekomendasi Beranda murni diisi dari API (/feed/home & /shop/products)
  final List<Map<String, dynamic>> _productTemplates = [];

  // Materi pembelajaran Beranda murni diisi dari API `/feed/home` (`D1`)
  final List<Map<String, dynamic>> _learningTemplates = [];

  @override
  void initState() {
    super.initState();
    ThemeManager.themeModeNotifier.addListener(_onThemeChanged);
    _loadInitialHome();

    // Scroll listener untuk pagination API (Figma F1 52:5533: sisa scroll 400 px)
    _scrollController.addListener(() {
      if (_scrollController.position.pixels >=
          _scrollController.position.maxScrollExtent - 400) {
        _loadMore();
      }
    });

    _syncDealCountdown();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      _syncDealCountdown();
    });

    // Tampilkan pop-up iklan saat pertama kali buka
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!_adShown && mounted) {
        _adShown = true;
        await _showAdDialog();
        if (!mounted) return;
        await LatestInfoPopupDialog.showFeatured(
          context,
          repository: widget.info,
        );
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
                final map = Map<String, dynamic>.from(item);
                return {
                  "id": map['id'],
                  "title": map['title'] ?? '',
                  "description": map['description'] ?? '',
                  "image": resolveMediaUrl(map['media_path']),
                  "thumbnail": resolveMediaUrl(map['thumbnail_url']),
                  "sponsor": map['sponsor_name'] ?? map['sponsor']?['name'] ?? '',
                  "tier": (map['tier'] ?? map['sponsor']?['tier'] ?? '').toString().toUpperCase(),
                  "logo": extractSponsorLogo(map),
                  "target_url": map['target_url'] ?? '',
                  "link": map['target_url'] ?? '',
                  "media_type": map['media_type'] ?? 'image',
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
                final map = Map<String, dynamic>.from(item);
                return {
                  "id": map['id'],
                  "title": map['title'] ?? '',
                  "description": map['description'] ?? '',
                  "image": resolveMediaUrl(map['media_path']),
                  "thumbnail": resolveMediaUrl(map['thumbnail_url']),
                  "sponsor": map['sponsor_name'] ?? map['sponsor']?['name'] ?? '',
                  "tier": (map['tier'] ?? map['sponsor']?['tier'] ?? '').toString().toUpperCase(),
                  "logo": extractSponsorLogo(map),
                  "target_url": map['target_url'] ?? '',
                  "link": map['target_url'] ?? '',
                  "media_type": map['media_type'] ?? 'image',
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
        final placement = res.data['placement'];
        if (mounted) {
          setState(() {
            if (placement is Map) {
              final int? interval =
                  (placement['insertion_interval'] as num?)?.toInt();
              final int? slots = (placement['max_slots'] as num?)?.toInt();
              if (interval != null && interval > 0) {
                _cardBannerInterval = interval;
              }
              if (slots != null && slots >= 0) {
                _cardBannerMaxSlots = slots;
              }
            }
            if (list.isEmpty) {
              _cardSliders = [];
            } else {
              _cardSliders = list.map((item) {
                final map = Map<String, dynamic>.from(item);
                final mediaUrl = resolveMediaUrl(map['media_path']);
                return {
                  "id": map['id'],
                  "title": map['title'] ?? '',
                  "description": map['description'] ?? '',
                  "image": mediaUrl,
                  "media_path": mediaUrl,
                  "media_type": (map['media_type'] ?? 'image').toString().toLowerCase(),
                  "thumbnail_url": resolveMediaUrl(map['thumbnail_url'] ?? map['thumbnail_path']),
                  "sponsor": map['sponsor_name'] ?? map['sponsor']?['name'] ?? '',
                  "logo": extractSponsorLogo(map),
                  "tier": (map['tier'] ?? map['sponsor']?['tier'] ?? 'PARTNER').toString().toUpperCase(),
                  "target_url": map['target_url'] ?? '',
                  "link": map['target_url'] ?? '',
                };
              }).toList();
            }
            _rebuildMosaicBlocks();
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
    final bool sponsorSuppressed =
        await SponsorAdPopupDialog.isSuppressedToday();
    final bool flashSuppressed =
        await FlashSalePopupDialog.isSuppressedToday();
    List<Map<String, dynamic>> popupList = [];
    if (!sponsorSuppressed || !flashSuppressed) {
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
    }

    if (!mounted) return;
    // D3: Jangan tampilkan popup dummy saat server tidak mengirim popup aktif.
    if (popupList.isEmpty) {
      return;
    }

    final flashItems = popupList.where((item) {
      final type = (item['popup_type'] ?? item['type'] ?? '')
          .toString()
          .toLowerCase();
      return type == 'flash_sale' ||
          item['promo_price'] != null ||
          item['discount_price'] != null;
    }).toList();

    if (flashItems.isNotEmpty && !flashSuppressed) {
      await FlashSalePopupDialog.show(context, item: flashItems.first);
      return;
    }

    final sponsorItems = popupList
        .where((item) => !flashItems.contains(item))
        .toList();
    if (sponsorItems.isNotEmpty && !sponsorSuppressed) {
      await SponsorAdPopupDialog.show(context, items: sponsorItems);
    }
  }
  void _syncDealCountdown() {
    if (_activeDiscountEvents.isEmpty) {
      if (_dealCountdown != Duration.zero) {
        setState(() => _dealCountdown = Duration.zero);
      }
      return;
    }
    final first = _activeDiscountEvents.first;
    final rawEnd = (first['ends_at'] ?? first['end_at'])?.toString();
    final parsed = rawEnd != null ? DateTime.tryParse(rawEnd) : null;
    if (parsed != null) {
      final diff = parsed.difference(DateTime.now());
      setState(() {
        _dealCountdown = diff.isNegative ? Duration.zero : diff;
      });
    } else {
      setState(() => _dealCountdown = Duration.zero);
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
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

  /// Susun ulang blok mosaic secara deterministik dari data asli API.
  /// Setiap produk dan materi hanya tampil 1 kali (tanpa pengulangan acak),
  /// dan card banner sponsor hanya disisipkan sesuai `_cardBannerInterval` & `_cardBannerMaxSlots`.
  void _rebuildMosaicBlocks() {
    _mosaicBlocks.clear();
    _mosaicTailItems = [];

    int prodIdx = 0;
    int learnIdx = 0;
    int cardBannersPlaced = 0;
    int blockIdx = 0;
    final int blocksPerCardBanner = max(1, (_cardBannerInterval / 8).ceil());

    while (prodIdx < _productTemplates.length ||
        learnIdx < _learningTemplates.length) {
      final int remainingTotal =
          (_productTemplates.length - prodIdx) +
          (_learningTemplates.length - learnIdx);
      final bool allowBannerThisBlock =
          _cardSliders.isNotEmpty &&
          cardBannersPlaced < _cardBannerMaxSlots &&
          (blockIdx % blocksPerCardBanner == 0);
      final int availableWithBanner =
          remainingTotal + (allowBannerThisBlock ? 1 : 0);

      if (availableWithBanner < 8) {
        // Sisa kurang dari 8 item: tampilkan di grid ekor tanpa menduplikasi produk.
        while (prodIdx < _productTemplates.length) {
          _mosaicTailItems.add(Map<String, dynamic>.from(_productTemplates[prodIdx++]));
        }
        while (learnIdx < _learningTemplates.length) {
          _mosaicTailItems.add(Map<String, dynamic>.from(_learningTemplates[learnIdx++]));
        }
        break;
      }

      final pattern = _mosaicPatterns[blockIdx % _mosaicPatterns.length];
      final items = <Map<String, dynamic>>[];
      bool bannerPlacedInBlock = false;

      for (final row in pattern) {
        for (final type in row) {
          if (allowBannerThisBlock && !bannerPlacedInBlock && type == 'x') {
            items.add({'type': 'banner_sponsor'});
            bannerPlacedInBlock = true;
            cardBannersPlaced++;
          } else if (type == 'x' && prodIdx < _productTemplates.length) {
            items.add(Map<String, dynamic>.from(_productTemplates[prodIdx++]));
          } else if (type == 'y' && learnIdx < _learningTemplates.length) {
            items.add(Map<String, dynamic>.from(_learningTemplates[learnIdx++]));
          } else if (prodIdx < _productTemplates.length) {
            items.add(Map<String, dynamic>.from(_productTemplates[prodIdx++]));
          } else if (learnIdx < _learningTemplates.length) {
            items.add(Map<String, dynamic>.from(_learningTemplates[learnIdx++]));
          }
        }
      }

      if (items.length == 8) {
        _mosaicBlocks.add({'pattern': pattern, 'items': items});
        blockIdx++;
      } else {
        _mosaicTailItems.addAll(items);
        break;
      }
    }
  }

  void _ingestHomeFeedItems(List<Map<String, dynamic>> feedItems) {
    for (final item in feedItems) {
      final type = item['content_type'];
      if (type == 'material') {
        final title = (item['title'] ?? '').toString().trim();
        if (title.isNotEmpty && !_learningTemplates.any((t) => t['id'] == item['id'])) {
          final int secs = (item['duration_seconds'] as num?)?.toInt() ?? 0;
          final String durationStr = secs > 0
              ? '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}'
              : '';
          final String instructorName =
              (item['instructor_name'] ?? item['instructor'] ?? item['course_title'] ?? '')
                  .toString()
                  .trim();
          final String viewsStr =
              (item['views'] ?? item['views_count'] ?? '').toString().trim();
          _learningTemplates.add({
            "type": "learning",
            "id": item['id'],
            "courseId": item['course_id'],
            "isFree": item['is_free'] == true,
            "isPreview": item['is_preview'] == true,
            "materialType": item['material_type'],
            "title": title,
            "instructor": instructorName,
            "duration": durationStr,
            "views": viewsStr,
            "image": resolveMediaUrl(item['thumbnail']),
            "videoUrl": (item['youtube_url'] ?? '').toString(),
            "badge": (item['is_free'] == true || item['is_preview'] == true) ? "FREE" : "PREMIUM",
          });
        }
      } else if (type == 'product') {
        final name = (item['name'] ?? '').toString().trim();
        if (name.isNotEmpty && !_productTemplates.any((p) => p['name'] == name)) {
          final String partnerLogo = extractSponsorLogo(item);
          final num basePrice = (item['price'] as num?) ?? 0;
          final num discPrice = (item['discount_price'] as num?) ?? basePrice;
          final int discPct = (item['discount_percentage'] as num?)?.toInt() ?? 0;
          final bool hasDisc = discPct > 0 && discPrice < basePrice;
          _productTemplates.add({
            "id": item['id'],
            "type": "product",
            "name": name,
            "description": item['description'] ?? "",
            "price": _formatRupiah(hasDisc ? discPrice : basePrice),
            if (hasDisc) "original_price": _formatRupiah(basePrice),
            if (hasDisc) "discount_label": "-$discPct%",
            "rating": item['rating']?.toString() ?? "",
            "sold": item['sold']?.toString() ?? "",
            "image": resolveMediaUrl(item['image']),
            "isMitra": true,
            "partner": item['sponsor']?['name'] ?? "",
            "tier": item['sponsor']?['tier'] ?? "",
            "partner_logo": partnerLogo,
            "sponsor_logo": partnerLogo,
            if (item['sponsor'] is Map) "sponsor": item['sponsor'],
            "shopee_url": item['shopee_url']?.toString(),
            "tokopedia_url": item['tokopedia_url']?.toString(),
            "link": item['shopee_url'] ?? item['tokopedia_url'] ?? "",
          });
        }
      }
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || !_hasMoreHomeItems || _nextHomeCursor == null) return;
    setState(() {
      _isLoadingMore = true;
      _loadMoreError = false;
    });

    try {
      final feed = await FeedRepository.getHomeFeed(
        cursor: _nextHomeCursor,
        perPage: 16,
      );
      if (!mounted) return;
      setState(() {
        _nextHomeCursor = feed.nextCursor;
        _hasMoreHomeItems = feed.hasMore;
        _homeBannerInterval = max(1, feed.bannerInterval);
        _homeMaxBanners = max(0, feed.maxBanners);
        _ingestHomeFeedItems(feed.items);
        _rebuildMosaicBlocks();
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingMore = false;
        _loadMoreError = true;
      });
    }
  }

  Future<void> _fetchHomeFeed() async {
    try {
      final feed = await FeedRepository.getHomeFeed(perPage: 16);
      if (mounted) {
        setState(() {
          _nextHomeCursor = feed.nextCursor;
          _hasMoreHomeItems = feed.hasMore;
          _homeBannerInterval = max(1, feed.bannerInterval);
          _homeMaxBanners = max(0, feed.maxBanners);
          _ingestHomeFeedItems(feed.items);
          _rebuildMosaicBlocks();
        });
      }
    } catch (_) {}
  }

  Future<void> _fetchCatalogProducts() async {
    try {
      final dio = Dio(
        BaseOptions(
          baseUrl: SessionManager.apiBaseUrl,
          connectTimeout: const Duration(seconds: 4),
          receiveTimeout: const Duration(seconds: 4),
        ),
      );
      final res = await dio.get('/shop/products');
      final list = res.data is Map ? res.data['data'] : null;
      if (list is List && list.isNotEmpty && mounted) {
        bool added = false;
        setState(() {
          for (final raw in list.whereType<Map>()) {
            final item = Map<String, dynamic>.from(raw);
            final name = (item['name'] ?? '').toString().trim();
            if (name.isEmpty) continue;
            if (!_productTemplates.any((p) => p['name'] == name)) {
              final partnerLogo = extractSponsorLogo(item);
              final sponsorName =
                  (item['sponsor']?['name'] ?? item['partner'] ?? '').toString();
              final tier =
                  (item['sponsor']?['tier'] ?? item['tier'] ?? 'PARTNER')
                      .toString();
              final num basePrice = (item['price'] as num?) ?? 0;
              final num discPrice = (item['discount_price'] as num?) ?? basePrice;
              final int discPct = (item['discount_percentage'] as num?)?.toInt() ?? 0;
              final bool hasDisc = discPct > 0 && discPrice < basePrice;
              _productTemplates.add({
                "id": item['id'],
                "type": "product",
                "name": name,
                "description": item['description'] ?? "",
                "price": _formatRupiah(hasDisc ? discPrice : basePrice),
                if (hasDisc) "original_price": _formatRupiah(basePrice),
                if (hasDisc) "discount_label": "-$discPct%",
                "rating": item['rating']?.toString() ?? "",
                "sold": item['sold']?.toString() ?? "",
                "image": resolveMediaUrl(item['image']),
                "isMitra": sponsorName.isNotEmpty,
                "partner": sponsorName,
                "tier": tier,
                "partner_logo": partnerLogo,
                "sponsor_logo": partnerLogo,
                if (item['sponsor'] is Map) "sponsor": item['sponsor'],
                "shopee_url": item['shopee_url']?.toString(),
                "tokopedia_url": item['tokopedia_url']?.toString(),
                "link": item['shopee_url'] ?? item['tokopedia_url'] ?? "",
              });
              added = true;
            }
          }
          if (added) {
            _rebuildMosaicBlocks();
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _loadInitialHome() async {
    try {
      await Future.wait([
        _fetchBestDeals(),
        _fetchHeroSliders(),
        _fetchActiveDiscountEvents(),
        _fetchShopHorizontalBanners(),
        _fetchCardSliders(),
        _fetchHomeFeed(),
        _fetchCatalogProducts(),
      ]).timeout(const Duration(milliseconds: 1200), onTimeout: () => []);
    } catch (_) {
    } finally {
      if (mounted && _isInitialLoading) {
        setState(() => _isInitialLoading = false);
      }
    }
  }

  Future<void> _refreshAll() async {
    if (mounted) {
      setState(() => _isInitialLoading = true);
    }
    try {
      await Future.wait([
        _fetchHeroSliders(),
        _fetchShopHorizontalBanners(),
        _fetchBestDeals(),
        _fetchCardSliders(),
        _fetchHomeFeed(),
        _fetchCatalogProducts(),
      ]);
    } finally {
      if (mounted) {
        setState(() => _isInitialLoading = false);
      }
    }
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

  // --- Dynamic Slivers Generator (Figma 01 Beranda & TB01) ---
  List<Widget> _buildSlivers(BuildContext context) {
    final bool isTabletWide =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax;
    final List<Widget> slivers = [];

    // 1. Header Sliver
    slivers.add(const HomeHeaderSliver());

    if (_isInitialLoading) {
      slivers.add(
        const SliverToBoxAdapter(
          child: SirkuitAdaptiveBody(child: HomeFeedSkeleton()),
        ),
      );
      slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 96)));
      return slivers;
    }

    // 2. Aksi Cepat, Menu Ikon Utama (5), Hero Sponsor (16:9), & Event Promo Carousel
    slivers.add(
      SliverToBoxAdapter(
        child: Container(
          color: _cardColor,
          padding: isTabletWide
              ? const EdgeInsets.fromLTRB(24, 16, 24, 16)
              : const EdgeInsets.fromLTRB(0, 10, 0, 8),
          child: SirkuitAdaptiveBody(
            child: isTabletWide
                ? _buildTabletHeroAndMenu()
                : _buildPhoneHeroAndMenu(),
          ),
        ),
      ),
    );

    // Gap antara Header/Menu/Hero dengan seksi Best Deal (Figma 45:4033)
    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 8)));

    // 3. Best Deal Section (Figma 45:4034 & TB01 64:413)
    slivers.add(
      SliverToBoxAdapter(
        child: Container(
          color: _cardColor,
          padding: const EdgeInsets.fromLTRB(0, 12, 0, 16),
          child: SirkuitAdaptiveBody(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isTabletWide ? 24 : 16,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                GestureDetector(
                                  onTap: () => context.push('/best-deals'),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(
                                        colors: [
                                          Color(0xFFF25C05),
                                          Color(0xFFFF9800),
                                        ],
                                        begin: Alignment.centerLeft,
                                        end: Alignment.centerRight,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Color(0x4DFD761A),
                                          blurRadius: 6,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: const Text(
                                      'BEST DEAL',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 12,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ),
                                ),
                                if (_activeDiscountEvents.isNotEmpty) ...[
                                  const SizedBox(width: 8),
                                  _buildCountdownRow(),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => context.push('/best-deals'),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'Lihat semua',
                              style: SirkuitTypography.labelMd(_primaryBlue)
                                  .copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(width: 2),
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
                ),
                if (_bestDeals.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 248,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.symmetric(
                        horizontal: isTabletWide ? 24 : 16,
                      ),
                      itemCount: _bestDeals.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (context, idx) {
                        final item = _bestDeals[idx];
                        final origPrice = _formatRupiah(item['price'] ?? 0);
                        final discPrice = _formatRupiah(
                          item['discount_price'] ?? item['price'] ?? 0,
                        );
                        final discNum = item['discount_percentage'] ?? 15;
                        final discPercent = '$discNum%';
                        final partnerName =
                            item['sponsor'] != null &&
                                item['sponsor']['name'] != null
                            ? item['sponsor']['name'].toString()
                            : (item['partner'] ?? 'Mitra VBAT');
                        final tier =
                            (item['sponsor']?['tier'] ?? item['tier'] ?? 'PARTNER')
                                .toString();
                        return _buildBestDealCard(
                          item['name'] ?? '',
                          discPrice,
                          origPrice,
                          discPercent,
                          resolveMediaUrl(item['image']),
                          partner: partnerName,
                          tier: tier,
                          rawItem: item,
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    // 4. Banner Pemisah Sponsor 3:1 (Figma 45:4046)
    slivers.add(
      SliverToBoxAdapter(
        child: SirkuitAdaptiveBody(child: _buildStaticSeparatorBanner()),
      ),
    );

    // 5. Header Rekomendasi Untukmu (Figma 45:4050)
    slivers.add(
      SliverToBoxAdapter(
        child: SirkuitAdaptiveBody(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isTabletWide ? 24 : 16,
              vertical: 4,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Rekomendasi untukmu',
                    style: SirkuitTypography.titleMd(_textDark).copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SirkuitIcon(SirkuitIconName.star, size: 20),
              ],
            ),
          ),
        ),
      ),
    );

    // 6. Mosaic blocks (4 baris x 2 kolom di Phone, 4 kolom seimbang di Tablet TB01)
    // Banner pemisah disisipkan sesuai frekuensi `_homeBannerInterval` & `_homeMaxBanners` dari API.
    final int blocksPerSeparator = max(1, (_homeBannerInterval / 8).ceil());
    int separatorsShown = 0;
    for (int blockIdx = 0; blockIdx < _mosaicBlocks.length; blockIdx++) {
      slivers.add(
        SliverToBoxAdapter(
          child: SirkuitAdaptiveBody(
            child: _buildMosaicBlock(context, _mosaicBlocks[blockIdx]),
          ),
        ),
      );
      if ((blockIdx + 1) % blocksPerSeparator == 0 &&
          separatorsShown < _homeMaxBanners) {
        slivers.add(
          SliverToBoxAdapter(
            child: SirkuitAdaptiveBody(
              child: _buildStaticSeparatorBanner(blockIdx: separatorsShown),
            ),
          ),
        );
        separatorsShown++;
      }
    }

    // 6b. Sisa item (< 8) ditampilkan satu kali saja tanpa menduplikasi produk/materi
    if (_mosaicTailItems.isNotEmpty) {
      slivers.add(
        SliverToBoxAdapter(
          child: SirkuitAdaptiveBody(
            child: _buildTailItemsGrid(context, _mosaicTailItems),
          ),
        ),
      );
    }

    // 7. Feed Skeleton (50:295) + FeedFooter / state_memua (50:313, 361x58)
    slivers.add(
      SliverToBoxAdapter(
        child: SirkuitAdaptiveBody(
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isTabletWide ? 24 : 8,
              vertical: 8,
            ),
            child: Column(
              children: [
                if (_isLoadingMore)
                  const FeedLoadingSkeletonRow(mixedHomeFeed: true),
                SirkuitFeedFooter(
                  state: _loadMoreError
                      ? SirkuitFeedFooterState.error
                      : (_hasMoreHomeItems
                            ? SirkuitFeedFooterState.loading
                            : SirkuitFeedFooterState.end),
                  onRetry: _loadMore,
                  onScrollTop: () {
                    if (_scrollController.hasClients) {
                      _scrollController.animateTo(
                        0,
                        duration: const Duration(milliseconds: 400),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // 8. Safe area ruang nav bawah
    slivers.add(const SliverToBoxAdapter(child: SizedBox(height: 96)));

    return slivers;
  }

  Widget _buildPhoneHeroAndMenu() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 48,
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
              const SizedBox(width: 10),
              ValueListenableBuilder<int>(
                valueListenable: SessionManager.streakDaysNotifier,
                builder: (context, streakDays, _) => _buildQuickAction(
                  SirkuitIconName.flame,
                  SirkuitIconHue.orange,
                  'Streak Belajar',
                  streakDays > 0
                      ? '$streakDays hari beruntun!'
                      : 'Mulai streak hari ini',
                  onTap: _showStreakDialog,
                ),
              ),
              const SizedBox(width: 10),
              _buildQuickAction(
                SirkuitIconName.kta,
                SirkuitIconHue.blue,
                'Member VBat',
                'Akses Alumni',
                onTap: _showMemberDialog,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
          child: _buildMainMenuRow(),
        ),
        _buildPromoBannerSlider(),
        if (_activeDiscountEvents.isNotEmpty)
          EventPromoCarousel(
            events: _activeDiscountEvents,
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          ),
      ],
    );
  }

  Widget _buildTabletHeroAndMenu() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 6,
          child: HorizontalSponsorSlider(
            key: const ValueKey('home_top_hero_slider'),
            banners: _promoBanners,
            margin: EdgeInsets.zero,
            aspectRatio: 16 / 9,
            borderRadius: 12,
            figmaCleanStyle: true,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  children: [
                    _buildQuickAction(
                      SirkuitIconName.certificate,
                      SirkuitIconHue.green,
                      'Sertifikat Saya',
                      'Lihat pencapaian',
                      onTap: () => context.push('/certificate'),
                    ),
                    const SizedBox(width: 10),
                    ValueListenableBuilder<int>(
                      valueListenable: SessionManager.streakDaysNotifier,
                      builder: (context, streakDays, _) => _buildQuickAction(
                        SirkuitIconName.flame,
                        SirkuitIconHue.orange,
                        'Streak Belajar',
                        streakDays > 0
                            ? '$streakDays hari beruntun!'
                            : 'Mulai streak hari ini',
                        onTap: _showStreakDialog,
                      ),
                    ),
                    const SizedBox(width: 10),
                    _buildQuickAction(
                      SirkuitIconName.kta,
                      SirkuitIconHue.blue,
                      'Member VBat',
                      'Akses Alumni',
                      onTap: _showMemberDialog,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              _buildMainMenuRow(),
              if (_activeDiscountEvents.isNotEmpty) ...[
                const SizedBox(height: 12),
                EventPromoCarousel(
                  events: _activeDiscountEvents,
                  margin: EdgeInsets.zero,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMainMenuRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildIconMenu(
          SirkuitIconName.course,
          SirkuitIconHue.blue,
          'Kelas Saya',
          onTap: () {
            SessionManager.currentTabIndex.value = 2; // Belajar Tab
          },
        ),
        _buildIconMenu(
          SirkuitIconName.tools,
          SirkuitIconHue.orange,
          'Alat Servis',
          onTap: () {
            SessionManager.currentTabIndex.value = 1; // Shop Tab
          },
        ),
        _buildIconMenu(
          SirkuitIconName.crown,
          SirkuitIconHue.amber,
          'VBat Premium',
          onTap: () => context.push('/pricelist'),
        ),
        _buildIconMenu(
          SirkuitIconName.megaphone,
          SirkuitIconHue.blue,
          'Pusat Informasi',
          onTap: () {
            SessionManager.currentTabIndex.value = 3; // Informasi Tab
          },
        ),
        _buildIconMenu(
          SirkuitIconName.partner,
          SirkuitIconHue.sky,
          'Mitra',
          onTap: () {
            SessionManager.currentTabIndex.value = 1;
          },
        ),
      ],
    );
  }

  Widget _buildCountdownRow() {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(_dealCountdown.inHours.remainder(24));
    final mins = twoDigits(_dealCountdown.inMinutes.remainder(60));
    final secs = twoDigits(_dealCountdown.inSeconds.remainder(60));

    Widget box(String value) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF15161A),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
        border: _isDark
            ? Border.all(color: _tokens.borderDefault, width: 0.75)
            : null,
      ),
      child: Text(
        value,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          height: 1.15,
        ),
      ),
    );

    Widget colon() => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        ':',
        style: SirkuitTypography.labelSm(_textDark).copyWith(
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Berakhir',
          style: SirkuitTypography.bodySm(_textGray).copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(width: 6),
        box(hours),
        colon(),
        box(mins),
        colon(),
        box(secs),
      ],
    );
  }

  // ---- MOSAIC BLOCK BUILDER (Figma 58:4939 & TB01 64:619) ----
  // Setiap kolom selalu memiliki jumlah slot tinggi (x) & pendek (y) seimbang,
  // sehingga tinggi semua kolom sama persis tanpa celah kosong.
  Widget _buildMosaicBlock(BuildContext context, Map<String, dynamic> block) {
    final pattern = (block['pattern'] as List)
        .map((r) => (r as List).cast<String>())
        .toList();
    final items = (block['items'] as List).cast<Map<String, dynamic>>();
    if (items.length < 8) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (_, constraints) {
        final bool isWideTablet =
            constraints.maxWidth >= SirkuitBreakpoints.mediumMax;
        final double hPad = isWideTablet ? 24 : 8;
        final double gap = isWideTablet ? 12 : 7;
        final int cols = isWideTablet ? 4 : 2;
        final double innerW = constraints.maxWidth - (hPad * 2);
        final double cw = (innerW - (gap * (cols - 1))) / cols;
        final bool largeText =
            MediaQuery.textScalerOf(context).scale(1) > 1.35;
        // F2 Rule 1 (58:6045): slot tinggi = lebar kolom / 0.6 (308 px di HP 393), slot pendek = 192 px.
        final double hTall = largeText ? max(cw + 132, cw / 0.55) : cw / 0.6;
        final double hShort = largeText
            ? cw * (224 / 185)
            : cw * (192 / 185);

        if (isWideTablet) {
          // Pisahkan 4 slot x (tall) & 4 slot y (short) dari blok menjadi 4 kolom,
          // masing-masing kolom berisi 1 tall + 1 short (urutan berselang-seling).
          final tallEntries = <({String type, Map<String, dynamic> item})>[];
          final shortEntries = <({String type, Map<String, dynamic> item})>[];
          for (int row = 0; row < 4; row++) {
            for (int col = 0; col < 2; col++) {
              final type = pattern[row][col];
              final item = items[row * 2 + col];
              if (type == 'x' || item['type'] == 'banner_sponsor') {
                tallEntries.add((type: 'x', item: item));
              } else {
                shortEntries.add((type: 'y', item: item));
              }
            }
          }
          return Padding(
            padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(4, (colIdx) {
                final tall = tallEntries[colIdx];
                final short = shortEntries[colIdx];
                final bool tallFirst = colIdx.isEven;
                final first = tallFirst ? tall : short;
                final second = tallFirst ? short : tall;
                final double h1 = tallFirst ? hTall : hShort;
                final double h2 = tallFirst ? hShort : hTall;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: colIdx < 3 ? gap : 0),
                    child: Column(
                      children: [
                        SizedBox(
                          width: cw,
                          height: h1,
                          child: _buildMosaicCell(
                            context,
                            first.type,
                            first.item,
                            cw,
                          ),
                        ),
                        SizedBox(height: gap),
                        SizedBox(
                          width: cw,
                          height: h2,
                          child: _buildMosaicCell(
                            context,
                            second.type,
                            second.item,
                            cw,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ),
          );
        }

        return Padding(
          padding: EdgeInsets.fromLTRB(hPad, 8, hPad, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: List.generate(4, (row) {
                    final type = pattern[row][0];
                    final item = items[row * 2];
                    final h = type == 'x' ? hTall : hShort;

                    return Padding(
                      padding: EdgeInsets.only(bottom: row < 3 ? gap : 0),
                      child: SizedBox(
                        width: cw,
                        height: h,
                        child: _buildMosaicCell(context, type, item, cw),
                      ),
                    );
                  }),
                ),
              ),
              SizedBox(width: gap),
              Expanded(
                child: Column(
                  children: List.generate(4, (row) {
                    final type = pattern[row][1];
                    final item = items[row * 2 + 1];
                    final h = type == 'x' ? hTall : hShort;

                    return Padding(
                      padding: EdgeInsets.only(bottom: row < 3 ? gap : 0),
                      child: SizedBox(
                        width: cw,
                        height: h,
                        child: _buildMosaicCell(context, type, item, cw),
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Grid untuk sisa item (< 8) agar semua produk & materi asli tampil persis 1 kali.
  Widget _buildTailItemsGrid(
    BuildContext context,
    List<Map<String, dynamic>> items,
  ) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final bool isWideTablet =
            constraints.maxWidth >= SirkuitBreakpoints.mediumMax;
        final double hPad = isWideTablet ? 24 : 8;
        final double gap = isWideTablet ? 12 : 7;
        final int cols = isWideTablet ? 4 : 2;
        final double innerW = constraints.maxWidth - (hPad * 2);
        final double cw = (innerW - (gap * (cols - 1))) / cols;
        final double aspect = SirkuitProductCard.gridAspectRatio(context);

        return Padding(
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 0),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: cols,
              mainAxisSpacing: gap,
              crossAxisSpacing: gap,
              childAspectRatio: aspect,
            ),
            itemCount: items.length,
            itemBuilder: (context, idx) {
              final item = items[idx];
              final isCourse = item['type'] == 'learning';
              return _buildMosaicCell(context, isCourse ? 'y' : 'x', item, cw);
            },
          ),
        );
      },
    );
  }

  // Pilih widget berdasarkan type cell
  Widget _buildMosaicCell(
    BuildContext context,
    String type,
    Map<String, dynamic> item,
    double cellWidth,
  ) {
    if (item['type'] == 'banner_sponsor') {
      return SponsorSliderCard(banners: _cardSliders);
    }
    return type == 'x'
        ? _buildFigmaMosaicProductCard(context, item, cellWidth)
        : _buildFigmaCourseCard(context, item);
  }

  // Figma ProductCard (3:2 Size=Grid) untuk slot 'x' di Beranda
  Widget _buildFigmaMosaicProductCard(
    BuildContext context,
    Map<String, dynamic> item,
    double cellWidth,
  ) {
    final String img = (item['image'] ?? '').toString();
    final String rating = (item['rating'] ?? '').toString().trim();
    final String sold = (item['sold'] ?? '').toString().trim();
    final String? ratingInfo = rating.isNotEmpty
        ? (sold.isNotEmpty ? '$rating · $sold terjual' : rating)
        : null;
    final String partner = (item['partner'] ?? '').toString().trim();
    final String tier = (item['tier'] ?? (partner.isNotEmpty ? 'DIAMOND' : ''))
        .toString();
    final String? discRaw = item['discount_label']?.toString();

    final Widget imageWidget = Container(
      color: _tokens.bgMuted,
      child: img.startsWith('http')
          ? Image.network(
              img,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              cacheWidth: _decodePx(context, cellWidth),
              errorBuilder: (_, _, _) =>
                  SirkuitProductCard.placeholder(context),
            )
          : img.startsWith('assets/')
          ? Image.asset(
              img,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, _, _) =>
                  SirkuitProductCard.placeholder(context),
            )
          : SirkuitProductCard.placeholder(context),
    );

    final String prodTitle = (item['name'] ?? '').toString();
    final String prodPrice = (item['price'] ?? '').toString().replaceAll('Rp ', 'Rp');
    final bool isFav = WishlistHelper.isWishlisted(prodTitle);

    return SirkuitProductCard(
      title: prodTitle,
      price: prodPrice,
      originalPrice: item['original_price']?.toString(),
      discountLabel: discRaw,
      ratingInfo: ratingInfo,
      storeName: partner.isNotEmpty ? partner : null,
      storeTier: tier.isNotEmpty ? tier : null,
      storeTierIcon: tier.isNotEmpty ? SponsorTierStore.iconFor(tier) : null,
      image: imageWidget,
      topRightOverlay: GestureDetector(
        onTap: () {
          WishlistHelper.toggleWishlist(context, {
            'id': item['id'],
            'name': prodTitle,
            'price': prodPrice,
            'image': img,
            'partner': partner,
            'tier': tier,
            'link': (item['link'] ?? item['shopee_url'] ?? item['tokopedia_url'] ?? '').toString(),
          });
          setState(() {});
        },
        child: Container(
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: _tokens.bgSurface.withValues(alpha: 0.9),
            shape: BoxShape.circle,
            border: _isDark ? Border.all(color: _tokens.borderDefault) : null,
          ),
          child: Icon(
            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: isFav ? _tokens.statusDanger : _tokens.textSecondary,
            size: 15,
          ),
        ),
      ),
      onTap: () => context.push('/product-detail', extra: item),
    );
  }

  /// The feed does not know this user's access, so the server decides whether a
  /// material plays in full. The class page explains everything that is locked.
  Future<void> _openMaterial(Map<String, dynamic> item) async {
    if (_openingMaterial) return;
    final int courseId = int.tryParse('${item['courseId']}') ?? 0;
    final int? materialId = int.tryParse('${item['id']}');
    final bool isFree = item['isFree'] == true;
    final bool isVideo = item['materialType'] == 'youtube_video';
    final String previewUrl = item['isPreview'] == true
        ? item['videoUrl'].toString()
        : '';
    void openCourse() => context.push('/courses/$courseId');
    void openPreview() => context.push(
      '/video-player',
      extra: {
        'title': item['title'],
        'isPreview': true,
        'videoUrl': previewUrl,
        'courseId': courseId,
      },
    );

    if (!isVideo) return openCourse();
    if (!SessionManager.isLoggedIn.value) {
      return previewUrl.isEmpty ? openCourse() : openPreview();
    }
    _openingMaterial = true;
    final courses =
        widget.courses ?? CourseRepositoryImpl(apiClient: ApiClient(dio: Dio()));
    final result = await courses.getSyllabus(courseId);
    _openingMaterial = false;
    if (!mounted) return;
    result.fold((_) => openCourse(), (syllabus) {
      if (!syllabus.course.access.hasAccess) {
        return previewUrl.isEmpty ? openCourse() : openPreview();
      }
      final bool canOpen = syllabus.modules
          .expand((m) => m.activities)
          .any((a) => a.kind == 'material' && a.id == materialId && a.canOpen);
      if (!canOpen) return openCourse();
      context.push(
        '/video-player',
        extra: {
          'title': item['title'],
          'materialId': materialId,
          'isFreeClass': isFree,
        },
      );
    });
  }

  // Figma CourseCard feed · judul di atas (97:7620) untuk slot 'y' di Beranda
  Widget _buildFigmaCourseCard(
    BuildContext context,
    Map<String, dynamic> item,
  ) {
    final String badge = (item['badge'] ?? 'FREE').toString().toUpperCase();
    final bool isPremium = badge == 'PREMIUM';
    final String instructor = (item['instructor'] ?? '').toString().trim();
    final String views = (item['views'] ?? '').toString().trim();
    final String metaLine = instructor.isNotEmpty && views.isNotEmpty
        ? '$instructor · $views ditonton'
        : instructor.isNotEmpty
        ? instructor
        : views.isNotEmpty
        ? '$views ditonton'
        : 'VBAT Academy';
    final String? duration = item['duration']?.toString();

    return Material(
      color: _tokens.bgSurface,
      borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      child: InkWell(
        onTap: () => _openMaterial(item),
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
            border: _isDark ? Border.all(color: _tokens.borderDefault) : null,
            boxShadow: SirkuitShadows.card(_isDark),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Judul & metadata di atas thumbnail agar jelas berbeda dengan ProductCard (97:7620)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 36),
                        child: Text(
                          (item['title'] ?? '').toString(),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: SirkuitTypography.bodySm(_textDark).copyWith(
                            fontSize: 13,
                            height: 18 / 13,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const SirkuitIcon(
                            SirkuitIconName.course,
                            size: 12,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              metaLine,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SirkuitTypography.bodySm(_textGray).copyWith(
                                fontSize: 11,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              AspectRatio(
                aspectRatio: 185 / 116,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(color: const Color(0xFF0F141C)),
                    VideoPreviewWidget(
                      videoUrl: (item['videoUrl'] ?? '').toString(),
                      fallbackImage: (item['image'] ?? '').toString(),
                      showPromoBadge: false,
                    ),
                    // Subtle scrim matching Figma 49:1327
                    Container(color: const Color(0x2E000000)),
                    // Indikator Play bulat 36dp di tengah thumbnail (Figma 97:7637)
                    Center(
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Color(0xFF0F141C),
                          size: 22,
                        ),
                      ),
                    ),
                    // Satu chip opsional hanya untuk kelas Premium (Figma 44:228 / 97:7620)
                    if (isPremium)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(5, 3, 7, 3),
                          decoration: BoxDecoration(
                            color: _tokens.bgSurface,
                            borderRadius: BorderRadius.circular(6),
                            border: _isDark
                                ? Border.all(color: _tokens.borderDefault)
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lock_rounded,
                                size: 12,
                                color: _tokens.textBrand,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'Premium',
                                style: SirkuitTypography.labelSm(
                                  _tokens.textBrand,
                                ).copyWith(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // Bottom-right Durasi (Figma 49:1331)
                    if (duration != null && duration.isNotEmpty)
                      Positioned(
                        right: 8,
                        bottom: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xC714161A),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            duration,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              height: 1.15,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---- BANNER HERO SPONSOR (Figma 45:4018: 16:9 · maks 6 slide) ----
  Widget _buildPromoBannerSlider() {
    return HorizontalSponsorSlider(
      key: const ValueKey('home_top_hero_slider'),
      banners: _promoBanners,
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      aspectRatio: 16 / 9,
      borderRadius: 12,
      figmaCleanStyle: true,
    );
  }



  /// Sumber banner pemisah 3:1 (Slot B) murni dari API:
  /// utamakan `/banners/shop-horizontal`, cadangan `/banners/hero` bila belum ada
  /// banner horizontal terpisah. Tidak ada banner contoh lokal statis.
  List<Map<String, dynamic>> get _effectiveSeparatorBanners {
    if (_horizontalSponsorBanners.isNotEmpty) return _horizontalSponsorBanners;
    if (_promoBanners.isNotEmpty) return _promoBanners;
    return const [];
  }

  // ---- SEPARATOR BANNER (3:1 Figma 45:4046; 2x 3:1 di Tablet TB01 64:609) ----
  Widget _buildStaticSeparatorBanner({int blockIdx = 0}) {
    final bool isWideTablet =
        MediaQuery.sizeOf(context).width >= SirkuitBreakpoints.mediumMax;
    final banners = _effectiveSeparatorBanners;
    if (banners.isEmpty) return const SizedBox.shrink();
    final sliderKey = blockIdx == 0
        ? const ValueKey('home_bottom_horizontal_separator_slider')
        : ValueKey('home_horizontal_separator_slider_$blockIdx');

    if (isWideTablet && banners.length >= 2) {
      final int firstIdx = (blockIdx * 2) % banners.length;
      final int secondIdx = (firstIdx + 1) % banners.length;
      return Padding(
        key: sliderKey,
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
        child: Row(
          children: [
            Expanded(
              child: HorizontalSponsorSlider(
                banners: [banners[firstIdx]],
                margin: EdgeInsets.zero,
                aspectRatio: 3.0,
                borderRadius: 12,
                figmaCleanStyle: true,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: HorizontalSponsorSlider(
                banners: [banners[secondIdx]],
                margin: EdgeInsets.zero,
                aspectRatio: 3.0,
                borderRadius: 12,
                figmaCleanStyle: true,
              ),
            ),
          ],
        ),
      );
    }

    return HorizontalSponsorSlider(
      key: sliderKey,
      banners: banners,
      margin: EdgeInsets.fromLTRB(
        isWideTablet ? 24 : 16,
        12,
        isWideTablet ? 24 : 16,
        12,
      ),
      aspectRatio: 3.0,
      borderRadius: 12,
      figmaCleanStyle: true,
    );
  }

  // --- Aksi Cepat Item (Figma QuickAction 44:254) ---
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
        padding: const EdgeInsets.fromLTRB(10, 6, 14, 6),
        decoration: BoxDecoration(
          color: _tokens.bgMuted,
          borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
          border: _isDark ? Border.all(color: _tokens.borderDefault) : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SirkuitIconTile(
              icon: icon,
              hue: hue,
              size: SirkuitIconTileSize.s36,
            ),
            const SizedBox(width: SirkuitSpacing.s8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: SirkuitTypography.labelSm(_textDark).copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  subtitle,
                  style: SirkuitTypography.bodySm(_textGray).copyWith(
                    fontSize: 9,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- Menu Utama Ikon (Figma HomeMenuItem 44:268: 64dp lebar, tile 48dp, label 10px) ---
  Widget _buildIconMenu(
    SirkuitIconName icon,
    SirkuitIconHue hue,
    String label, {
    String badge = '',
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
                    top: -4,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: _cardColor, width: 1.5),
                      ),
                      child: Text(
                        badge,
                        style: SirkuitTypography.labelSm(badgeTextColor).copyWith(
                          fontSize: 7.5,
                          height: 1.1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: SirkuitTypography.labelSm(_textDark).copyWith(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                height: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Figma ProductCard (Size=Compact 52:4746): 136x246, gambar 1:1, diskon top-left, TierBadge Size=S
  Widget _buildBestDealCard(
    String name,
    String price,
    String originalPrice,
    String discount,
    String assetImage, {
    required String partner,
    String tier = 'DIAMOND',
    Map<String, dynamic>? rawItem,
  }) {
    final bool hasDiscount = discount != '0%' && discount != '0';
    final String? discountChip =
        hasDiscount ? '-$discount'.replaceAll('--', '-') : null;

    final Widget imageWidget = Container(
      color: _tokens.bgMuted,
      child: assetImage.startsWith('http')
          ? Image.network(
              assetImage,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              cacheWidth: _decodePx(context, 136),
              errorBuilder: (_, _, _) =>
                  SirkuitProductCard.placeholder(context),
            )
          : assetImage.startsWith('assets/')
          ? Image.asset(
              assetImage,
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
              errorBuilder: (_, _, _) =>
                  SirkuitProductCard.placeholder(context),
            )
          : SirkuitProductCard.placeholder(context),
    );

    final bool isFav = WishlistHelper.isWishlisted(name);
    return SizedBox(
      width: 136,
      child: SirkuitProductCard(
        compact: true,
        title: name,
        price: price.replaceAll('Rp ', 'Rp'),
        originalPrice: hasDiscount ? originalPrice.replaceAll('Rp ', 'Rp') : null,
        discountLabel: discountChip,
        storeName: partner,
        storeTier: tier,
        storeTierIcon: SponsorTierStore.iconFor(tier),
        image: imageWidget,
        topRightOverlay: GestureDetector(
          onTap: () {
            WishlistHelper.toggleWishlist(context, {
              'id': rawItem?['id'],
              'name': name,
              'price': price.replaceAll('Rp ', 'Rp'),
              'image': assetImage,
              'partner': partner,
              'tier': tier,
              'link': (rawItem?['shopee_url'] ?? rawItem?['tokopedia_url'] ?? rawItem?['link'] ?? '').toString(),
            });
            setState(() {});
          },
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: _tokens.bgSurface.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              border: _isDark ? Border.all(color: _tokens.borderDefault) : null,
            ),
            child: Icon(
              isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: isFav ? _tokens.statusDanger : _tokens.textSecondary,
              size: 14,
            ),
          ),
        ),
        onTap: () {
          final partnerLogo = extractSponsorLogo(rawItem);
          context.push(
            '/product-detail',
            extra: {
              ...?rawItem,
              'name': name,
              'price': price.replaceAll('Rp ', 'Rp'),
              if (hasDiscount)
                'original_price': originalPrice.replaceAll('Rp ', 'Rp'),
              'discount_label': ?discountChip,
              'image': assetImage,
              'partner': partner,
              'tier': tier,
              'partner_logo': partnerLogo,
              'sponsor_logo': partnerLogo,
            },
          );
        },
      ),
    );
  }

  Future<void> _showSirkuitDialog(List<Widget> children) =>
      _showVbatOverlayDialog(context, children);

  // P3 Dialog streak belajar (Figma 89:5317)
  void _showStreakDialog() {
    final tokens = _tokens;
    final bool isDark = _isDark;
    const days = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    final int streakDays = SessionManager.streakDaysNotifier.value;
    final int filledCount = streakDays.clamp(0, days.length);
    final String titleText = streakDays > 0
        ? 'Streak $streakDays hari! 🔥'
        : 'Mulai streak belajar! 🔥';
    final String bodyText = streakDays > 0
        ? 'Kamu belajar $streakDays hari berturut-turut. Tonton 1 materi hari ini agar streak tidak putus.'
        : 'Tonton 1 materi hari ini untuk mulai membangun streak belajarmu.';

    _showSirkuitDialog([
      const SirkuitIconTile(
        icon: SirkuitIconName.flame,
        hue: SirkuitIconHue.orange,
        size: SirkuitIconTileSize.s48,
      ),
      const SizedBox(height: 12),
      Text(
        titleText,
        textAlign: TextAlign.center,
        style: SirkuitTypography.titleMd(
          tokens.textPrimary,
        ).copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 12),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(days.length, (idx) {
            final bool done = idx < filledCount;
            return Padding(
              padding: EdgeInsets.only(right: idx < 6 ? 6 : 0),
              child: Column(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: done
                          ? tokens.badgePromo
                          : (isDark
                                ? tokens.borderDefault
                                : const Color(0xFFE2E8F0)),
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    days[idx],
                    style: SirkuitTypography.labelSm(
                      tokens.textSecondary,
                    ).copyWith(fontSize: 10),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
      const SizedBox(height: 12),
      Text(
        bodyText,
        textAlign: TextAlign.center,
        style: SirkuitTypography.bodySm(
          tokens.textSecondary,
        ).copyWith(fontSize: 13),
      ),
      const SizedBox(height: 12),
      SirkuitButton(
        label: 'Lanjut belajar',
        onPressed: () {
          Navigator.of(context).pop();
          SessionManager.currentTabIndex.value = 2;
        },
      ),
      const SizedBox(height: 12),
      SirkuitButton(
        label: 'Nanti saja',
        variant: SirkuitButtonVariant.tertiary,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ]);
  }

  // P4 Dialog benefit anggota KTA (Figma 89:5355)
  void _showMemberDialog() {
    final tokens = _tokens;
    _showSirkuitDialog([
      const SirkuitIconTile(
        icon: SirkuitIconName.kta,
        hue: SirkuitIconHue.blue,
        size: SirkuitIconTileSize.s48,
      ),
      const SizedBox(height: 12),
      Text(
        'Keuntungan Anggota VBAT',
        textAlign: TextAlign.center,
        style: SirkuitTypography.titleMd(
          tokens.textPrimary,
        ).copyWith(fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 12),
      _benefitRow(
        SirkuitIconName.course,
        'Akses penuh materi kelas & pelatihan resmi VBAT',
      ),
      const SizedBox(height: 10),
      _benefitRow(
        SirkuitIconName.certificate,
        'Sertifikat terverifikasi lewat QR KTA',
      ),
      const SizedBox(height: 10),
      _benefitRow(SirkuitIconName.chat, 'Akses Ruang Konsultasi teknisi'),
      const SizedBox(height: 12),
      SirkuitButton(
        label: 'Lihat KTA saya',
        onPressed: () {
          Navigator.of(context).pop();
          SessionManager.currentTabIndex.value = 4;
        },
      ),
      const SizedBox(height: 12),
      SirkuitButton(
        label: 'Tutup',
        variant: SirkuitButtonVariant.tertiary,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ]);
  }

  Widget _benefitRow(SirkuitIconName icon, String text) {
    return Row(
      children: [
        SirkuitIcon(icon, size: 24),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: SirkuitTypography.bodyMd(_tokens.textPrimary).copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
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
    final tokens = ThemeManager.tokens(context);
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.borderDefault),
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

Future<void> _showVbatOverlayDialog(
  BuildContext context,
  List<Widget> children,
) {
  final tokens = ThemeManager.tokens(context);
  final bool isDark = ThemeManager.isDark(context);
  return showDialog<void>(
    context: context,
    barrierColor: const Color(0x9E0F141C),
    builder: (ctx) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 329),
        child: Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: BorderRadius.circular(SirkuitSpacing.r24),
            border: isDark ? Border.all(color: tokens.borderDefault) : null,
            boxShadow: const [
              BoxShadow(
                color: Color(0x47000000),
                blurRadius: 40,
                offset: Offset(0, 16),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: children,
            ),
          ),
        ),
      ),
    ),
  );
}

// --- Partner Logo Card Widget (1-cell Grid Card) ---
class PartnerLogoCardWidget extends StatelessWidget {
  final Map<String, dynamic> partner;
  const PartnerLogoCardWidget({super.key, required this.partner});

  void _showPartnerDetailDialog(BuildContext context, Map<String, dynamic> data) {
    final tokens = ThemeManager.tokens(context);
    final String partnerName = (data['name'] ?? 'Mitra Resmi VBAT').toString();
    final String rawTier = (data['tier'] ?? '').toString().trim();
    final String cleanTier = rawTier.isEmpty
        ? ''
        : SponsorTierBadge.cleanTierName(rawTier);
    final String description =
        (data['description'] ??
                'Mitra distribusi resmi & terverifikasi VBAT. Suku cadang asli bergaransi, tools presisi, dan pasokan rutin untuk alumni & teknisi VBAT.')
            .toString();
    final String? logoPath = data['image'] as String?;

    _showVbatOverlayDialog(context, [
      Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: tokens.bgBrandSubtle,
          border: Border.all(color: tokens.borderDefault),
        ),
        clipBehavior: Clip.antiAlias,
        child: logoPath != null && logoPath.isNotEmpty
            ? (logoPath.startsWith('http')
                  ? Image.network(
                      logoPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: SirkuitIcon(SirkuitIconName.shop, size: 28),
                      ),
                    )
                  : Image.asset(
                      logoPath,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Center(
                        child: SirkuitIcon(SirkuitIconName.shop, size: 28),
                      ),
                    ))
            : const Center(
                child: SirkuitIcon(SirkuitIconName.shop, size: 28),
              ),
      ),
      const SizedBox(height: 12),
      Text(
        partnerName,
        textAlign: TextAlign.center,
        style: SirkuitTypography.titleMd(tokens.textPrimary).copyWith(
          fontWeight: FontWeight.w700,
        ),
      ),
      if (cleanTier.isNotEmpty) ...[
        const SizedBox(height: 12),
        SponsorTierBadge(
          rawTier: cleanTier,
          fontSize: 13,
          iconSize: 18,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          iconSource: SponsorTierStore.iconFor(cleanTier),
        ),
      ],
      const SizedBox(height: 12),
      Text(
        description,
        textAlign: TextAlign.center,
        style: SirkuitTypography.bodySm(tokens.textSecondary).copyWith(
          fontSize: 13,
        ),
      ),
      const SizedBox(height: 12),
      IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _buildGuaranteeTile(
                tokens,
                icon: SirkuitIconName.seal,
                label: '100% ori',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildGuaranteeTile(
                tokens,
                icon: SirkuitIconName.refund,
                label: 'Garansi retur',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildGuaranteeTile(
                tokens,
                icon: SirkuitIconName.truck,
                label: 'Kirim cepat',
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      SirkuitButton(
        label: 'Lihat toko',
        onPressed: () {
          Navigator.of(context).pop();
          if (GoRouter.maybeOf(context) != null) {
            context.push(
              '/brand-detail/${Uri.encodeComponent(partnerName)}',
            );
          } else {
            SessionManager.currentTabIndex.value = 1;
          }
        },
      ),
      const SizedBox(height: 12),
      SirkuitButton(
        label: 'Tutup',
        variant: SirkuitButtonVariant.tertiary,
        onPressed: () => Navigator.of(context).pop(),
      ),
    ]);
  }

  Widget _buildGuaranteeTile(
    SirkuitColors tokens, {
    required SirkuitIconName icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.bgMuted,
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          SirkuitIcon(icon, size: 24),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: SirkuitTypography.labelSm(tokens.textPrimary),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    return GestureDetector(
      onTap: () => _showPartnerDetailDialog(context, partner),
      child: Container(
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.borderDefault),
          boxShadow: SirkuitShadows.card(isDark),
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
                    color: partner["color"] ?? tokens.bgMuted,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.borderDefault),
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
                      color: partner["badge"] ?? tokens.actionPrimary,
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.bgSurface, width: 1.5),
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
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: tokens.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            // CW-05: klaim "Mitra Terverifikasi" dihapus karena tidak
            // berasal dari data.
            Text(
              "Mitra Resmi VBAT",
              style: TextStyle(fontSize: 9, color: tokens.textSecondary),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: tokens.bgBrandSubtle,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                "Lihat Detail",
                style: TextStyle(
                  color: tokens.textBrand,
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
    // D2: Tidak ada kartu iklan lokal statis saat `/banners/cards` kosong.
    if (widget.banners.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      foregroundDecoration: ThemeManager.isDark(context)
          ? BoxDecoration(
              borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
              border: Border.all(
                color: ThemeManager.tokens(context).borderDefault,
              ),
            )
          : null,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(SirkuitSpacing.r12),
        child: Stack(
          fit: StackFit.expand,
          children: [
          PageView.builder(
            controller: _pageController,
            itemCount: widget.banners.length,
            onPageChanged: (idx) => setState(() => _currentIndex = idx),
            itemBuilder: (context, index) {
              final banner = widget.banners[index];
              final String imgPath =
                  (banner['image'] ?? banner['media_path'] ?? '').toString();
              final String mediaType =
                  (banner['media_type'] ?? 'image').toString().toLowerCase();
              final String thumbUrl =
                  (banner['thumbnail_url'] ?? banner['thumbnail'] ?? '')
                      .toString();
              final String fallback = thumbUrl.isNotEmpty
                  ? thumbUrl
                  : 'assets/images/banner_sponsor_1.jpg';
              final String sponsorName =
                  (banner['sponsor'] ?? 'Sponsor Vbat').toString();
              final String targetUrl =
                  (banner['target_url'] ??
                          banner['link'] ??
                          '')
                      .toString();
              final bool isVideo =
                  mediaType == 'video' ||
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
                  cacheWidth: _decodePx(
                    context,
                    MediaQuery.sizeOf(context).width,
                  ),
                  errorBuilder: (_, _, _) => Container(
                    color: const Color(0xFF0A1F40),
                    child: const Center(
                      child: Icon(
                        Icons.broken_image_rounded,
                        color: Colors.white54,
                        size: 40,
                      ),
                    ),
                  ),
                );
              } else {
                mediaWidget = Image.asset(
                  imgPath.isNotEmpty
                      ? imgPath
                      : 'assets/images/banner_sponsor_1.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    color: const Color(0xFF0A1F40),
                    child: const Center(
                      child: Icon(
                        Icons.image_rounded,
                        color: Colors.white54,
                        size: 40,
                      ),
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0x9914161A),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Iklan',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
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
          if (widget.banners.length > 1)
            Positioned(
              bottom: 10,
              left: 0,
              right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(widget.banners.length, (idx) {
                  final bool active = idx == _currentIndex;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: active ? 14 : 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: active ? Colors.white : const Color(0x80FFFFFF),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  );
                }),
              ),
            ),
        ],
        ),
      ),
    );
  }
}
