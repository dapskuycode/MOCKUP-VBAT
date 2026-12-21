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
import 'package:vbat_ponsel/core/widgets/marketplace_redirect_dialog.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_state_view.dart';

class WishlistHelper {
  @visibleForTesting
  static Dio? dioOverride;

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
    // An answer for the previous account must not reach the next one.
    final version = SessionManager.sessionVersion;
    final storageKey = _storageKey;
    try {
      items.clear();
      final prefs = await SharedPreferences.getInstance();
      if (version != SessionManager.sessionVersion) return;
      final raw = prefs.getString(storageKey);
      if (raw != null && raw.isNotEmpty) {
        final List decoded = jsonDecode(raw);
        for (final elem in decoded) {
          items.add(Map<String, String>.from(elem));
        }
      }

      // Sinkronisasi data wishlist dengan backend jika pengguna login
      if (SessionManager.userEmail.isNotEmpty || SessionManager.userId != null) {
        final dio = (dioOverride ?? Dio())
          ..options = BaseOptions(
            baseUrl: SessionManager.apiBaseUrl,
            connectTimeout: const Duration(seconds: 4),
            receiveTimeout: const Duration(seconds: 4),
            headers: {
              'Accept': 'application/json',
              if (SessionManager.currentToken != null)
                'Authorization': 'Bearer ${SessionManager.currentToken}',
            },
          );

        // Backend identifies the user from the Sanctum token; never put email in the URL (BUG-038).
        final res = await dio.get('/wishlist/user');
        if (version != SessionManager.sessionVersion) return;
        if (res.statusCode == 200 && res.data['status'] == 'success') {
          final List backendData = res.data['data'] ?? [];
          items.clear();
          for (final item in backendData) {
            items.add({
              'id': item['id']?.toString() ?? '',
              'name': item['name']?.toString() ?? '',
              'price': item['price']?.toString() ?? '',
              'image': item['image']?.toString() ?? '',
              'partner': item['partner']?.toString() ?? '',
              'tier': item['tier']?.toString() ?? '',
              'partner_logo': item['partner_logo']?.toString() ?? '',
              'link': item['link']?.toString() ?? '',
            });
          }
          await prefs.setString(storageKey, jsonEncode(items));
        }
      }
      itemsCountNotifier.value = items.length;
    } catch (e) {
      if (version != SessionManager.sessionVersion) return;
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
    final Widget fallbackIcon = SizedBox(
      width: size,
      height: size,
      child: const Center(
        child: Icon(
          Icons.inventory_2_outlined,
          color: Colors.grey,
          size: 24,
        ),
      ),
    );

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
        errorBuilder: (context, error, stackTrace) => fallbackIcon,
      );
    }

    if (raw.startsWith("assets/")) {
      return Image.asset(
        raw,
        width: size,
        height: size,
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) => fallbackIcon,
      );
    }

    return fallbackIcon;
  }

  static bool isWishlisted(String productName) {
    return items.any((element) => element["name"] == productName);
  }

  static void _syncToServer(Map item, {required bool isAdded}) {
    final id = int.tryParse(item['id']?.toString() ?? '') ?? 0;
    AnalyticsTracker.trackWishlist(
      productId: id > 0 ? id : null,
      productName: item['name']?.toString() ?? '',
      isAdded: isAdded,
    );
  }

  static bool toggleWishlist(BuildContext context, Map<String, dynamic> item) {
    if (!SessionManager.isLoggedIn.value) {
      context.push('/login');
      return false;
    }

    final String name = item["name"]?.toString() ?? '';
    final index = items.indexWhere((element) => element["name"] == name);
    final isAdded = index == -1;
    if (isAdded) {
      // Product ids arrive from the API as numbers.
      items.add(item.map((key, value) => MapEntry(key, value?.toString() ?? '')));
      _save();
      _syncToServer(item, isAdded: true);
      SirkuitStatePresets.showSuccessSnackBar(
        context,
        'Disimpan ke wishlist',
        actionLabel: 'Lihat',
        onAction: () => GoRouter.maybeOf(context)?.push('/wishlist'),
      );
    } else {
      // The saved copy is the one with the id the server knows.
      final saved = items.removeAt(index);
      _save();
      _syncToServer({...item, ...saved}, isAdded: false);
      SirkuitStatePresets.showSnackBar(
        context,
        message: 'Dihapus dari wishlist',
        duration: const Duration(seconds: 2),
      );
    }
    return isAdded;
  }

  static void removeItem(int index) {
    if (index >= 0 && index < items.length) {
      final item = items[index];
      items.removeAt(index);
      _save();
      _syncToServer(item, isAdded: false);
    }
  }

  static void show(BuildContext context) {
    if (!SessionManager.isLoggedIn.value) {
      context.push('/login');
      return;
    }

    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: const Color(0x8C0F141C),
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        side: isDark
            ? BorderSide(color: tokens.borderDefault)
            : BorderSide.none,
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
                      color: tokens.borderStrong,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const SirkuitIcon(SirkuitIconName.heart, size: 24),
                          const SizedBox(width: 8),
                          Text(
                            "Wishlist Saya",
                            style: SirkuitTypography.titleMd(
                              tokens.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        "${items.length} Barang",
                        style: SirkuitTypography.labelMd(
                          tokens.textSecondary,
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
                                  color: tokens.textDisabled,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  "Belum ada barang di wishlist",
                                  style: SirkuitTypography.bodyMd(
                                    tokens.textSecondary,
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
                                color: tokens.bgSurfaceRaised,
                                margin: const EdgeInsets.only(bottom: 12),
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: tokens.borderDefault),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 60,
                                        height: 60,
                                        decoration: BoxDecoration(
                                          color: tokens.bgMuted,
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
                                              style: SirkuitTypography.labelLg(
                                                tokens.textPrimary,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item["price"]!,
                                              style: SirkuitTypography.priceMd(
                                                tokens.textPrice,
                                              ).copyWith(fontSize: 13),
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
                                          backgroundColor: tokens.actionPrimary,
                                          foregroundColor:
                                              tokens.actionOnPrimary,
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
    bool offerWishlist = true,
  }) async {
    if (SafeLink.classify(link) == SafeLinkKind.rejected) {
      SirkuitStatePresets.showErrorSnackBar(
        context,
        'Tautan toko belum tersedia.',
      );
      return;
    }
    final bool isTokopedia = link.toLowerCase().contains("tokopedia");
    final String platform = isTokopedia ? "Tokopedia" : "Shopee";
    final tokens = ThemeManager.tokens(context);
    final bool isDark = ThemeManager.isDark(context);
    final String partnerOwner = (storeName != null && storeName.trim().isNotEmpty)
        ? 'toko ${storeName.trim()} di $platform'
        : 'toko mitra di $platform';
    final Map<String, String> itemToSave = {
      if (productId != null) 'id': '$productId',
      'name': productName,
      'price': '',
      'image': '',
      'link': link,
    };
    final bool alreadySaved = isWishlisted(productName);

    final bool? confirmed = await showModalBottomSheet<bool>(
      context: context,
      barrierColor: const Color(0x8C0F141C),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: tokens.bgSurface,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(SirkuitSpacing.r16),
            ),
            border: isDark
                ? Border(top: BorderSide(color: tokens.borderDefault))
                : null,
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
                  // An ad without a product id cannot be saved on the server.
                  if (offerWishlist && (productId != null || alreadySaved)) ...[
                    const SizedBox(height: SirkuitSpacing.s8),
                    SirkuitButton(
                      label: alreadySaved
                          ? 'Hapus dari wishlist'
                          : 'Simpan ke wishlist',
                      variant: SirkuitButtonVariant.tertiary,
                      onPressed: () {
                        Navigator.of(ctx).pop(false);
                        toggleWishlist(context, itemToSave);
                      },
                    ),
                  ],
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

    final bool shouldProceed = await MarketplaceRedirectDialog.show(
      context,
      platform: platform,
      storeName: storeName,
    );
    if (!shouldProceed || !context.mounted) return;

    await SafeLink.open(context, link);
  }
}
