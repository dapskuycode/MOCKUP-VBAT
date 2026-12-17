import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_icons.dart';

/// Helper untuk mengelola bookmark materi belajar teknisi (terpisah dari Wishlist sparepart toko)
/// Menyimpan data secara persisten ke SharedPreferences ('learning_bookmarks')
class BookmarkHelper {
  static String get _storageKey =>
      'learning_bookmarks_${SessionManager.userId ?? 'guest'}';
  static final List<Map<String, dynamic>> _items = [];
  static bool _isInitialized = false;
  static int _generation = 0;

  static void clearMemory() {
    _generation++;
    _items.clear();
    _isInitialized = false;
  }

  static Future<void> resetForSession() async {
    clearMemory();
    await init();
  }

  static List<Map<String, dynamic>> get items => List.unmodifiable(_items);

  /// Inisialisasi awal saat aplikasi start
  static Future<void> init() async {
    if (_isInitialized) return;
    final generation = _generation;
    final key = _storageKey;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(key);
      if (generation != _generation || key != _storageKey) return;
      if (raw != null && raw.isNotEmpty) {
        final List decoded = jsonDecode(raw);
        _items.clear();
        _items.addAll(decoded.map((e) => Map<String, dynamic>.from(e)));
      } else {
        _items.clear();
      }
      _isInitialized = true;
    } catch (e) {
      debugPrint('[BookmarkHelper] Error initializing: $e');
    }
  }

  static Future<void> _save() async {
    final key = _storageKey;
    final snapshot = jsonEncode(_items);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, snapshot);
    } catch (e) {
      debugPrint('[BookmarkHelper] Error saving bookmarks: $e');
    }
  }

  static bool isBookmarked(String id) {
    return _items.any((element) => element["id"]?.toString() == id);
  }

  static bool toggleBookmark(BuildContext context, Map<String, dynamic> item) {
    final itemId = item["id"]?.toString() ?? item["title"];
    final index = _items.indexWhere(
      (element) => (element["id"]?.toString() ?? element["title"]) == itemId,
    );
    final isAdded = index == -1;

    if (isAdded) {
      _items.add({
        ...item,
        "id": itemId,
        "savedAt": DateTime.now().toIso8601String(),
      });
      _save();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(
                Icons.bookmark_added_rounded,
                color: Colors.amber,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${item["title"] ?? "Materi"} disimpan ke Bookmark Belajar',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: const Color(0xFF1B4F9B),
        ),
      );
    } else {
      _items.removeAt(index);
      _save();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${item["title"] ?? "Materi"} dihapus dari Bookmark Belajar',
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.grey.shade800,
        ),
      );
    }
    return isAdded;
  }

  /// Menampilkan modal daftar bookmark materi belajar
  static void show(BuildContext context) {
    final tokens = ThemeManager.tokens(context);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(SirkuitSpacing.r24),
        ),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              minChildSize: 0.4,
              builder: (context, scrollController) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: SirkuitSpacing.s20,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(
                          top: SirkuitSpacing.s12,
                          bottom: SirkuitSpacing.s20,
                        ),
                        decoration: BoxDecoration(
                          color: tokens.borderStrong,
                          borderRadius: BorderRadius.circular(
                            SirkuitSpacing.r4,
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.bookmark_rounded,
                                color: tokens.textBrand,
                                size: 22,
                              ),
                              const SizedBox(width: SirkuitSpacing.s8),
                              Text(
                                'Bookmark Materi Belajar',
                                style: SirkuitTypography.titleMd(
                                  tokens.textPrimary,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${_items.length} Materi',
                            style: SirkuitTypography.labelMd(
                              tokens.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: SirkuitSpacing.s16),
                      Expanded(
                        child: _items.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.bookmark_border_rounded,
                                      size: 56,
                                      color: tokens.textTertiary,
                                    ),
                                    const SizedBox(height: SirkuitSpacing.s12),
                                    Text(
                                      'Belum ada materi pelajaran yang di-bookmark',
                                      style: SirkuitTypography.titleSm(
                                        tokens.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: SirkuitSpacing.s4),
                                    Text(
                                      'Tekan ikon bookmark pada silabus untuk menyimpan materi penting',
                                      textAlign: TextAlign.center,
                                      style: SirkuitTypography.bodySm(
                                        tokens.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                controller: scrollController,
                                itemCount: _items.length,
                                itemBuilder: (context, index) {
                                  final item = _items[index];
                                  final isVideo =
                                      item['type'] == 'video' ||
                                      item['videoUrl'] != null;
                                  return Card(
                                    color: tokens.bgSurface,
                                    margin: const EdgeInsets.only(
                                      bottom: SirkuitSpacing.s12,
                                    ),
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                        SirkuitSpacing.r16,
                                      ),
                                      side: BorderSide(
                                        color: tokens.borderDefault,
                                      ),
                                    ),
                                    child: ListTile(
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: SirkuitSpacing.s16,
                                            vertical: SirkuitSpacing.s8,
                                          ),
                                      leading: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: tokens.bgBrandSubtle,
                                          borderRadius: BorderRadius.circular(
                                            SirkuitSpacing.r12,
                                          ),
                                        ),
                                        child: Center(
                                          child: SirkuitIcon(
                                            isVideo
                                                ? SirkuitIconName.course
                                                : SirkuitIconName.ebook,
                                            size: 22,
                                          ),
                                        ),
                                      ),
                                      title: Text(
                                        item['title'] ?? 'Materi Pelajaran',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: SirkuitTypography.labelLg(
                                          tokens.textPrimary,
                                        ),
                                      ),
                                      subtitle: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          const SizedBox(height: 4),
                                          Text(
                                            item["category"] ??
                                                item["module"] ??
                                                "LMS VBAT",
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey.shade600,
                                            ),
                                          ),
                                          if (item["duration"] != null)
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                top: 2,
                                              ),
                                              child: Text(
                                                "Durasi: ${item["duration"]}",
                                                style: const TextStyle(
                                                  fontSize: 11,
                                                  color: Colors.black54,
                                                ),
                                              ),
                                            ),
                                        ],
                                      ),
                                      trailing: IconButton(
                                        icon: const Icon(
                                          Icons.bookmark_remove_rounded,
                                          color: Colors.redAccent,
                                        ),
                                        tooltip: "Hapus bookmark",
                                        onPressed: () {
                                          setSheetState(() {
                                            _items.removeAt(index);
                                            _save();
                                          });
                                        },
                                      ),
                                      onTap: () {
                                        Navigator.pop(context);
                                        // Navigate to course detail
                                        context.push(
                                          '/course-detail',
                                          extra: {
                                            'category':
                                                item["category"] ??
                                                'Kelas Teknisi',
                                            'module':
                                                item["module"] ??
                                                'Materi Belajar',
                                          },
                                        );
                                      },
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
      },
    );
  }
}
