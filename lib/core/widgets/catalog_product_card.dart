import 'package:flutter/material.dart';

class CatalogProductCard extends StatelessWidget {
  const CatalogProductCard({
    super.key,
    required this.name,
    required this.price,
    required this.image,
    required this.onTap,
    required this.onWishlist,
    required this.isWishlisted,
    this.sponsor = '',
    this.rating = '',
    this.sold = '',
    this.originalPrice,
    this.promotion,
  });

  final String name, price, image, sponsor, rating, sold;
  final String? originalPrice, promotion;
  final VoidCallback onTap, onWishlist;
  final bool isWishlisted;

  static double extent(BuildContext context, double width) =>
      width / 0.68 + (MediaQuery.textScalerOf(context).scale(13) - 13) * 8;

  @override
  Widget build(BuildContext context) {
    Widget placeholder(BuildContext context, Object error, StackTrace? stack) =>
        const Center(child: Icon(Icons.image_outlined, color: Colors.grey));

    return Material(
      color: Colors.grey.shade200,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            image.startsWith('http')
                ? Image.network(
                    image,
                    fit: BoxFit.cover,
                    errorBuilder: placeholder,
                  )
                : Image.asset(
                    image,
                    fit: BoxFit.cover,
                    errorBuilder: placeholder,
                  ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Color(0x33000000),
                    Color(0xE6000000),
                  ],
                  stops: [0.2, 0.45, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 4, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              _badge('PRODUK', const Color(0xFF1B4F9B)),
                              if (promotion != null)
                                _badge(promotion!, const Color(0xFFA83A00)),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: isWishlisted
                            ? 'Hapus dari wishlist'
                            : 'Simpan ke wishlist',
                        onPressed: onWishlist,
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                        ),
                        icon: Icon(
                          isWishlisted
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: isWishlisted
                              ? Colors.red.shade200
                              : Colors.white,
                          size: 18,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (sponsor.isNotEmpty) ...[
                          Text(
                            sponsor,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFFFD54F),
                              fontSize: 10,
                            ),
                          ),
                          const SizedBox(height: 4),
                        ],
                        Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            height: 1.2,
                          ),
                        ),
                        if (rating.isNotEmpty || sold.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              if (rating.isNotEmpty) ...[
                                const Icon(
                                  Icons.star_rounded,
                                  color: Colors.amber,
                                  size: 12,
                                ),
                                const SizedBox(width: 3),
                              ],
                              Expanded(
                                child: Text(
                                  [
                                    if (rating.isNotEmpty) rating,
                                    if (sold.isNotEmpty) '$sold terjual',
                                  ].join(' • '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 5),
                        Text(
                          price,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (originalPrice != null)
                          Text(
                            originalPrice!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              decoration: TextDecoration.lineThrough,
                              decorationColor: Colors.white,
                            ),
                          ),
                      ],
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

  Widget _badge(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 10,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}
