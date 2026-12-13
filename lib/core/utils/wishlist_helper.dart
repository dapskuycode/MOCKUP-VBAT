import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/analytics_tracker.dart';
import 'package:vbat_ponsel/core/utils/safe_link.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';

class WishlistHelper {
  // Simpan data wishlist - mulai KOSONG agar terisolasi per pengguna
  static final List<Map<String, String>> items = [];
  static final ValueNotifier<int> itemsCountNotifier = ValueNotifier<int>(0);

  static String get _storageKey {
    final email = SessionManager.userEmail.trim().toLowerCase();
    if (email.isNotEmpty) {
      return 'user_wishlist_$email';
    }
    final uid = SessionManager.userId;
    if (uid != null) {
      return 'user_wishlist_$uid';
    }
    return 'user_wishlist_guest';
  }


  static Future<void> init() async {
    await loadForCurrentUser();
  }

  static void clear() {
    items.clear();
    itemsCountNotifier.value = 0;
  }

  static Future<void> loadForCurrentUser() async {
    try {
      items.clear();
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List decoded = jsonDecode(raw);
        for (final elem in decoded) {
          items.add(Map<String, String>.from(elem));
        }
      }

      // Sinkronisasi data wishlist dengan backend jika pengguna login
      if (SessionManager.userEmail.isNotEmpty || SessionManager.userId != null) {
        final dio = Dio(
          BaseOptions(
            baseUrl: SessionManager.apiBaseUrl,
            connectTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 4),
            headers: {
              'Accept': 'application/json',
              if (SessionManager.currentToken != null)
                'Authorization': 'Bearer ${SessionManager.currentToken}',
            },
          ),
        );

        // Backend identifies the user from the Sanctum token; never put email in the URL (BUG-038).
        final res = await dio.get('/wishlist/user');
        if (res.statusCode == 200 && res.data['status'] == 'success') {
          final List backendData = res.data['data'] ?? [];
          if (backendData.isNotEmpty) {
            items.clear();
            for (final item in backendData) {
              items.add({
                'name': item['name']?.toString() ?? '',
                'price': item['price']?.toString() ?? '',
                'image': item['image']?.toString() ?? 'assets/images/product_battery.png',
                'link': item['link']?.toString() ?? '',
              });
            }
            await prefs.setString(_storageKey, jsonEncode(items));
          }
        }
      }
      itemsCountNotifier.value = items.length;
    } catch (e) {
      debugPrint('[WishlistHelper] Error loadForCurrentUser: $e');
      itemsCountNotifier.value = items.length;
    }
  }

  static Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_storageKey, jsonEncode(items));
      itemsCountNotifier.value = items.length;
    } catch (e) {
      debugPrint('[WishlistHelper] Error save: $e');
    }
  }

  static Widget buildThumbnail(String? image, String name, {double size = 60}) {
    final raw = (image ?? "").trim();
    final n = name.toLowerCase();

    String fallbackAsset = "assets/images/product_1.png";
    if (n.contains("lcd") || n.contains("layar") || n.contains("screen") || n.contains("oled")) {
      fallbackAsset = "assets/images/product_lcd.png";
    } else if (n.contains("baterai") || n.contains("battery") || n.contains("batre") || n.contains("bl-58bx")) {
      fallbackAsset = "assets/images/product_battery.png";
    }

    if (raw.startsWith("http://") || raw.startsWith("https://")) {
      return Image.network(
        raw,
        width: size,
        height: size,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return Center(
            child: SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                value: loadingProgress.expectedTotalBytes != null
                    ? loadingProgress.cumulativeBytesLoaded /
                        loadingProgress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (context, error, stackTrace) => Image.asset(
          fallbackAsset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.inventory_2_outlined,
            color: Colors.grey,
            size: 24,
          ),
        ),
      );
    }

    String assetPath = raw;
    if (assetPath.isEmpty ||
        assetPath.contains("brand_apple") ||
        assetPath.contains("brand_infinix")) {
      assetPath = fallbackAsset;
    }

    return Image.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => Image.asset(
        fallbackAsset,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => const Icon(
          Icons.inventory_2_outlined,
          color: Colors.grey,
          size: 24,
        ),
      ),
    );
  }

  static bool isWishlisted(String productName) {
    return items.any((element) => element["name"] == productName);
  }

  static bool toggleWishlist(BuildContext context, Map<String, String> item) {
    if (!SessionManager.isLoggedIn.value) {
      context.push('/login');
      return false;
    }

    final index = items.indexWhere((element) => element["name"] == item["name"]);
    final isAdded = index == -1;
    if (isAdded) {
      items.add(item);
      _save();
      AnalyticsTracker.trackWishlist(productName: item["name"], isAdded: true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${item["name"]} ditambahkan ke Wishlist ❤️"),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1B4F9B),
        ),
      );
    } else {
      items.removeAt(index);
      _save();
      AnalyticsTracker.trackWishlist(productName: item["name"], isAdded: false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("${item["name"]} dihapus dari Wishlist"),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.grey.shade800,
        ),
      );
    }
    return isAdded;
  }

  static void removeItem(int index) {
    if (index >= 0 && index < items.length) {
      final item = items[index];
      items.removeAt(index);
      _save();
      AnalyticsTracker.trackWishlist(productName: item["name"], isAdded: false);
    }
  }

  static void show(BuildContext context) {
    if (!SessionManager.isLoggedIn.value) {
      context.push('/login');
      return;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.85,
          minChildSize: 0.4,
          builder: (context, scrollController) {
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(top: 12, bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.favorite_rounded,
                            color: Colors.red,
                            size: 24,
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Wishlist Saya",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF001944),
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                      Text(
                        "${items.length} Barang",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey.shade500,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: items.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.favorite_border_rounded,
                                  size: 64,
                                  color: Colors.grey.shade300,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  "Belum ada barang di wishlist",
                                  style: TextStyle(
                                    color: Colors.grey.shade500,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final item = items[index];
                              return Card(
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: Colors.grey.shade200),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 60,
                                        height: 60,
                                        decoration: BoxDecoration(
                                          color: Colors.grey.shade100,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        padding: const EdgeInsets.all(4),
                                        child: Center(
                                          child: buildThumbnail(
                                            item["image"],
                                            item["name"] ?? "",
                                            size: 52,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              item["name"]!,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.bold,
                                                color: Color(0xFF001944),
                                                fontFamily: 'Inter',
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item["price"]!,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w600,
                                                color: Color(0xFFFD761A),
                                                fontFamily: 'Inter',
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ElevatedButton(
                                        onPressed: () {
                                          Navigator.pop(context);
                                          showMarketplaceSheet(
                                            context,
                                            item["name"]!,
                                            item["link"]!,
                                          );
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: const Color(
                                            0xFF1B4F9B,
                                          ),
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          elevation: 0,
                                        ),
                                        child: const Text(
                                          "Beli",
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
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
          },
        );
      },
    );
  }

  static Future<void> showMarketplaceSheet(
    BuildContext context,
    String productName,
    String link, {
    int? productId,
    String? storeName,
    Map<String, String>? wishlistItem,
    VoidCallback? onWishlistChanged,
  }) async {
    final bool isTokopedia = link.toLowerCase().contains("tokopedia");
    final String platform = isTokopedia ? "Tokopedia" : "Shopee";
    final Color color =
        isTokopedia ? const Color(0xFF03AC0E) : const Color(0xFFEE4D2D);
    final tokens = ThemeManager.tokens(context);
    final String partnerOwner = (storeName != null && storeName.trim().isNotEmpty)
        ? 'toko ${storeName.trim()} di $platform'
        : 'toko mitra di $platform';
    final Map<String, String> itemToSave = wishlistItem ??
        {
          'name': productName,
          'price': '',
          'image': '',
          'link': link,
        };
    final bool alreadySaved = isWishlisted(productName);

    final bool? confirmed = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(SirkuitSpacing.r16),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                SirkuitSpacing.s20,
                SirkuitSpacing.s20,
                SirkuitSpacing.s20,
                SirkuitSpacing.s24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: tokens.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Icon(
                    Icons.open_in_new_rounded,
                    size: 32,
                    color: tokens.textBrand,
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Text(
                    'Kamu akan dibuka di $platform',
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.titleMd(tokens.textPrimary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s12),
                  Text(
                    'Pembelian, pembayaran, dan pengiriman diurus oleh $partnerOwner, bukan oleh VBAT.',
                    textAlign: TextAlign.center,
                    style: SirkuitTypography.bodyMd(tokens.textSecondary),
                  ),
                  const SizedBox(height: SirkuitSpacing.s16),
                  SirkuitButton(
                    label: 'Buka $platform',
                    onPressed: () => Navigator.of(ctx).pop(true),
                  ),
                  const SizedBox(height: SirkuitSpacing.s8),
                  SirkuitButton(
                    label: alreadySaved
                        ? 'Hapus dari wishlist'
                        : 'Simpan ke wishlist',
                    variant: SirkuitButtonVariant.tertiary,
                    onPressed: () {
                      Navigator.of(ctx).pop(false);
                      toggleWishlist(context, itemToSave);
                      onWishlistChanged?.call();
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (confirmed != true || !context.mounted) return;

    // Catat click produk ke backend tracker agar click_count bertambah di web admin
    AnalyticsTracker.trackProductClick(
      productId: productId,
      productName: productName,
      url: link,
      platform: platform,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                "Membuka $platform...",
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        backgroundColor: color,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );

    await SafeLink.open(context, link);
  }

  static void openProductMarketplace(
    BuildContext context, {
    required String productName,
    String? shopeeUrl,
    String? tokopediaUrl,
    int? productId,
    String? storeName,
    Map<String, String>? wishlistItem,
    VoidCallback? onWishlistChanged,
  }) {
    AnalyticsTracker.trackProductClick(
      productId: productId,
      productName: productName,
      platform: "marketplace_picker",
    );
    final hasShopee = shopeeUrl != null && shopeeUrl.trim().isNotEmpty;
    final hasTokopedia = tokopediaUrl != null && tokopediaUrl.trim().isNotEmpty;

    if (hasShopee && hasTokopedia) {
      final tokens = ThemeManager.tokens(context);
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          return Container(
            padding: const EdgeInsets.fromLTRB(
              SirkuitSpacing.s20,
              SirkuitSpacing.s16,
              SirkuitSpacing.s20,
              SirkuitSpacing.s24,
            ),
            decoration: BoxDecoration(
              color: tokens.bgSurface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(SirkuitSpacing.r24),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: tokens.borderStrong,
                    borderRadius: BorderRadius.circular(SirkuitSpacing.r4),
                  ),
                ),
                const SizedBox(height: SirkuitSpacing.s16),
                Text(
                  'Pilih Toko Pembelian',
                  style: SirkuitTypography.titleMd(tokens.textPrimary),
                ),
                const SizedBox(height: SirkuitSpacing.s4),
                Text(
                  productName,
                  style: SirkuitTypography.bodySm(tokens.textSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: SirkuitSpacing.s20),
                // Tombol Shopee
                InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    showMarketplaceSheet(
                      context,
                      productName,
                      shopeeUrl,
                      productId: productId,
                      storeName: storeName,
                      wishlistItem: wishlistItem,
                      onWishlistChanged: onWishlistChanged,
                    );
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEE4D2D).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFEE4D2D).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Color(0xFFEE4D2D),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.shopping_bag_outlined, color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Beli di Shopee",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFFEE4D2D),
                                ),
                              ),
                              Text(
                                "Toko resmi mitra terverifikasi",
                                style: TextStyle(fontSize: 11, color: Color(0xFF737782)),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Color(0xFFEE4D2D)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                // Tombol Tokopedia
                InkWell(
                  onTap: () {
                    Navigator.pop(ctx);
                    showMarketplaceSheet(
                      context,
                      productName,
                      tokopediaUrl,
                      productId: productId,
                      storeName: storeName,
                      wishlistItem: wishlistItem,
                      onWishlistChanged: onWishlistChanged,
                    );
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: const Color(0xFF03AC0E).withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF03AC0E).withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Color(0xFF03AC0E),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.storefront_outlined, color: Colors.white, size: 18),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Beli di Tokopedia",
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: Color(0xFF03AC0E),
                                ),
                              ),
                              Text(
                                "Toko resmi mitra terverifikasi",
                                style: TextStyle(fontSize: 11, color: Color(0xFF737782)),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: Color(0xFF03AC0E)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
    } else if (hasTokopedia) {
      showMarketplaceSheet(
        context,
        productName,
        tokopediaUrl,
        productId: productId,
        storeName: storeName,
        wishlistItem: wishlistItem,
        onWishlistChanged: onWishlistChanged,
      );
    } else {
      showMarketplaceSheet(
        context,
        productName,
        shopeeUrl ?? 'https://shopee.co.id',
        productId: productId,
        storeName: storeName,
        wishlistItem: wishlistItem,
        onWishlistChanged: onWishlistChanged,
      );
    }
  }
}
