import 'dart:io';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/widgets/catalog_product_card.dart';
import 'package:vbat_ponsel/features/shop/presentation/widgets/sponsor_shop_summary.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    final config = File('.dart_tool/package_config.json');
    final packages = jsonDecode(config.readAsStringSync())['packages'] as List;
    final root = config.absolute.uri.resolve(
      packages.singleWhere((p) => p['name'] == 'flutter')['rootUri'] as String,
    );
    for (final entry in {
      'Inter': 'Roboto-Regular.ttf',
      'MaterialIcons': 'MaterialIcons-Regular.otf',
    }.entries) {
      final font = File.fromUri(
        Uri.parse(
          '$root/',
        ).resolve('../../bin/cache/artifacts/material_fonts/${entry.value}'),
      );
      await (FontLoader(entry.key)..addFont(
            Future.value(ByteData.sublistView(font.readAsBytesSync())),
          ))
          .load();
    }
  });
  for (final width in [320.0, 390.0, 402.0, 820.0]) {
    for (final scale in [1.0, 2.0]) {
      for (final dark in [false, true]) {
        testWidgets('shop cards fit $width, text $scale, dark $dark', (
          tester,
        ) async {
          tester.view.physicalSize = Size(width, 1500);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          final capture = GlobalKey();
          ThemeManager.themeModeNotifier.value = dark
              ? ThemeMode.dark
              : ThemeMode.light;
          addTearDown(
            () => ThemeManager.themeModeNotifier.value = ThemeMode.light,
          );
          var visits = 0;
          var wishlist = 0;
          var opened = 0;
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? ThemeManager.darkTheme : ThemeManager.lightTheme,
              home: MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 1500),
                  textScaler: TextScaler.linear(scale),
                ),
                child: Scaffold(
                  body: RepaintBoundary(
                    key: capture,
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Builder(
                          builder: (context) {
                            final cardWidth = (width - 44) / 2;
                            return Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: dark
                                        ? ThemeManager.darkCard
                                        : Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: SponsorShopSummary(
                                    name:
                                        'BraderParts Indonesia dengan nama toko panjang',
                                    logo: 'assets/images/product_battery.png',
                                    tierLabel: 'PLATINUM SPONSOR',
                                    productCount: 128,
                                    color: const Color(0xFF3182CE),
                                    onTap: () => visits++,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    for (var i = 0; i < 2; i++) ...[
                                      if (i > 0) const SizedBox(width: 12),
                                      SizedBox(
                                        width: cardWidth,
                                        height: CatalogProductCard.extent(
                                          context,
                                          cardWidth,
                                        ),
                                        child: CatalogProductCard(
                                          name:
                                              'Baterai original untuk perbaikan ponsel dengan nama panjang',
                                          price: 'Rp12.345.678',
                                          originalPrice: i == 0
                                              ? 'Rp15.000.000'
                                              : null,
                                          image:
                                              'assets/images/product_battery.png',
                                          sponsor:
                                              'Toko sponsor dengan nama panjang',
                                          rating: '4.9',
                                          sold: '12500+',
                                          promotion: 'HEMAT 20%',
                                          onTap: () => opened++,
                                          onWishlist: () => wishlist++,
                                          isWishlisted: false,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          await tester.tap(find.text('Kunjungi Toko'));
          expect(visits, 1);
          await tester.ensureVisible(
            find.byTooltip('Simpan ke wishlist').first,
          );
          await tester.tap(find.byTooltip('Simpan ke wishlist').first);
          expect(wishlist, 1);
          expect(opened, 0);
          await tester.tap(find.text('Rp12.345.678').first);
          expect(opened, 1);
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (width == 402 && scale == 1) {
            final boundary =
                capture.currentContext!.findRenderObject()
                    as RenderRepaintBoundary;
            await tester.runAsync(() async {
              final image = await boundary.toImage();
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              File(
                '/tmp/vbat-shop-${dark ? 'dark' : 'light'}.png',
              ).writeAsBytesSync(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
        });
      }
    }
  }
}
