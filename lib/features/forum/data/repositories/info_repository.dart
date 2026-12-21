import 'package:dio/dio.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';

class InfoItem {
  final int id;
  final String slug;
  final String title;
  final String category;
  final String body;
  final bool isPremium;
  final String? whatsappNumber;
  final String? ctaLabel;
  final String? externalUrl;
  final String? imageUrl;
  final bool isFeaturedPopup;
  final DateTime? publishedAt;

  const InfoItem({
    required this.id,
    required this.slug,
    required this.title,
    required this.category,
    required this.body,
    this.isPremium = false,
    this.whatsappNumber,
    this.ctaLabel,
    this.externalUrl,
    this.imageUrl,
    this.isFeaturedPopup = false,
    this.publishedAt,
  });

  factory InfoItem.fromJson(Map<String, dynamic> json) {
    return InfoItem(
      id: (json['id'] as num?)?.toInt() ?? 0,
      slug: json['slug']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Pengumuman',
      body: json['body']?.toString() ?? '',
      isPremium: json['is_premium'] == true,
      whatsappNumber: json['whatsapp_number']?.toString(),
      ctaLabel: json['cta_label']?.toString(),
      externalUrl: json['external_url']?.toString(),
      imageUrl: json['image_url']?.toString(),
      isFeaturedPopup: json['is_featured_popup'] == true,
      publishedAt: DateTime.tryParse(json['published_at']?.toString() ?? ''),
    );
  }

  Map<String, dynamic> toForumPostMap() {
    final String dateLabel = publishedAt != null
        ? '${publishedAt!.day}/${publishedAt!.month}/${publishedAt!.year}'
        : 'Baru saja';
    return {
      'id': id,
      'slug': slug,
      'category': category,
      'title': title,
      'content': body,
      'date': dateLabel,
      'ctaLabel': (ctaLabel != null && ctaLabel!.trim().isNotEmpty)
          ? ctaLabel!
          : (externalUrl != null && externalUrl!.trim().isNotEmpty
                ? 'Buka tautan →'
                : 'Lihat detail →'),
      if (ctaLabel != null && ctaLabel!.trim().isNotEmpty)
        'actionLabel': ctaLabel!.trim()
      else if (externalUrl != null && externalUrl!.trim().isNotEmpty)
        'actionLabel': 'Buka tautan',
      if (externalUrl != null && externalUrl!.isNotEmpty)
        'externalUrl': externalUrl,
      if (whatsappNumber != null && whatsappNumber!.isNotEmpty)
        'whatsappNumber': whatsappNumber,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
    };
  }
}

class InfoRepository {
  final ApiClient api;

  InfoRepository({ApiClient? api}) : api = api ?? ApiClient(dio: Dio());

  /// What the server accepts for a new post, in the order the app shows them.
  static const List<String> categories = [
    'Pengumuman',
    'Ruang Konsultasi',
    'Lowongan',
    'Magang',
    'Upgrade Kelas Offline',
    'Alumni',
  ];

  /// The categories that have posts, known ones first in the agreed order.
  static List<String> categoriesOf(Iterable<String> present) {
    final found = present.toSet();
    return [
      ...categories.where(found.contains),
      ...found.where((c) => !categories.contains(c)),
    ];
  }

  Future<List<InfoItem>> listPublished({
    String? category,
    String? query,
    bool featuredOnly = false,
  }) async {
    final res = await api.get(
      '/info',
      queryParameters: {
        if (category != null && category != 'Semua') 'category': category,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        if (featuredOnly) 'featured': 1,
      },
    );
    final body = res.data is Map ? res.data as Map : const {};
    final list = body['data'] is List ? body['data'] as List : const [];
    return list
        .whereType<Map>()
        .map((e) => InfoItem.fromJson(Map<String, dynamic>.from(e)))
        .toList(growable: false);
  }

  /// Null when the server does not know [slug].
  Future<InfoItem?> find(String slug) async {
    try {
      final res = await api.get('/info/${Uri.encodeComponent(slug)}');
      return InfoItem.fromJson(
        Map<String, dynamic>.from((res.data as Map)['data'] as Map),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return null;
      rethrow;
    }
  }

  Future<InfoItem> createInfo({
    required String title,
    required String category,
    required String body,
    String? ctaLabel,
    String? externalUrl,
    String? whatsappNumber,
    bool isFeaturedPopup = false,
  }) async {
    final res = await api.post(
      '/admin/info',
      data: {
        'title': title.trim(),
        'category': category,
        'body': body.trim(),
        if (ctaLabel != null && ctaLabel.trim().isNotEmpty)
          'cta_label': ctaLabel.trim(),
        if (externalUrl != null && externalUrl.trim().isNotEmpty)
          'external_url': externalUrl.trim(),
        if (whatsappNumber != null && whatsappNumber.trim().isNotEmpty)
          'whatsapp_number': whatsappNumber.trim(),
        'is_featured_popup': isFeaturedPopup,
        'publish_now': true,
      },
    );
    final map = Map<String, dynamic>.from(res.data as Map);
    return InfoItem.fromJson(Map<String, dynamic>.from(map['data'] as Map));
  }
}
