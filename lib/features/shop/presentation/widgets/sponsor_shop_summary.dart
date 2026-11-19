import 'package:flutter/material.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';

class SponsorShopSummary extends StatelessWidget {
  const SponsorShopSummary({
    super.key,
    required this.name,
    required this.logo,
    required this.tierLabel,
    required this.productCount,
    required this.color,
    required this.onTap,
  });

  final String name, logo, tierLabel;
  final int productCount;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = ThemeManager.isDark(context);
    final textColor = dark ? ThemeManager.darkText : const Color(0xFF001944);
    return LayoutBuilder(
      builder: (context, constraints) {
        final stacked =
            constraints.maxWidth < 480 ||
            MediaQuery.textScalerOf(context).scale(14) > 18;
        final details = Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipOval(
              child: SizedBox(
                width: 44,
                height: 44,
                child: logo.startsWith('http')
                    ? Image.network(
                        logo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Icon(Icons.store, color: color),
                      )
                    : Image.asset(
                        logo,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Icon(Icons.store, color: color),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          tierLabel,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ),
                      Text(
                        '$productCount Produk Resmi',
                        style: TextStyle(fontSize: 11, color: textColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
        final button = ElevatedButton.icon(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1B4F9B),
            foregroundColor: Colors.white,
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          icon: const Icon(Icons.storefront_rounded, size: 16),
          label: const Text(
            'Kunjungi Toko',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        );
        return stacked
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [details, const SizedBox(height: 12), button],
              )
            : Row(
                children: [
                  Expanded(child: details),
                  const SizedBox(width: 16),
                  button,
                ],
              );
      },
    );
  }
}
