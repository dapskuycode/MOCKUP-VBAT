import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/official_store_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/wishlist_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;
import 'official_store_page_test.dart' show officialJson;

void main() {
  late FixtureAdapter server;
  final answers = <String, FutureOr<ResponseBody> Function()>{};

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    answers.clear();
    server = FixtureAdapter(
      (o) => answers[o.path]?.call() ?? jsonBody({'message': 'Not found'}, 404),
    );
  });

  ApiClient api() => ApiClient(dio: Dio()..httpClientAdapter = server);

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(393, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: GoRouter(
          routes: [GoRoute(path: '/', builder: (_, _) => page)],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  // First on purpose: nothing has touched the session yet.
  test('streak and badges are empty before the server answers', () {
    expect(SessionManager.streakDaysNotifier.value, 0);
    expect(SessionManager.unlockedBadgeCodes.value, isEmpty);
  });

  test('lib holds no sample data and no stock class pictures', () {
    final sample = RegExp(
      r"Andi Pratama|TRX-001234|00418|Oppo Reno|shopee\.co\.id['"
      '"]|BraderParts|TITAN Tools|Sunshine Official|Pragmafix|'
      r'course_1\.png|banner_sponsor_|banner_promo_diskon|PHOTO-2026',
    );
    final found = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in sample.allMatches(file.readAsStringSync()))
            '${file.path}: ${match[0]}',
    ];
    expect(found, isEmpty);
  });

  test('lib promises nothing the server does not keep and simulates nothing', () {
    final claim = RegExp(r'100% ori|[Gg]aransi|\(Simulasi\)|minimal 70%');
    final found = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final match in claim.allMatches(file.readAsStringSync()))
            '${file.path}: ${match[0]}',
    ];
    expect(found, isEmpty);
  });

  testWidgets('a wishlist item without a store does not get a guessed one', (
    tester,
  ) async {
    WishlistHelper.items.add({
      'id': '3',
      'name': 'Baterai Sunshine',
      'price': 'Rp1.000',
      'link': '',
    });
    addTearDown(WishlistHelper.clear);
    await show(tester, const WishlistPage());
    expect(find.text('Toko mitra'), findsOneWidget);
    expect(find.text('Sunshine Official'), findsNothing);
  });

  testWidgets('gender shows in Indonesian and is sent as the server stores it', (
    tester,
  ) async {
    SessionManager.gender = 'male';
    SessionManager.userName = 'Uji';
    SessionManager.dioFactoryOverride = (o) => Dio(o)..httpClientAdapter = server;
    addTearDown(() {
      SessionManager.gender = null;
      SessionManager.userNameNotifier.value = '';
      SessionManager.dioFactoryOverride = null;
    });
    answers['/user/demographics'] = () => jsonBody({'status': 'success'});
    await show(tester, EditProfilePage(apiClient: api()));
    expect(find.text('Laki-laki'), findsOneWidget);
    expect(find.text('male'), findsNothing);

    await tester.tap(find.text('Laki-laki'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perempuan').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simpan perubahan'));
    await tester.pumpAndSettle();
    final sent = server.requests.singleWhere(
      (r) => r.path == '/user/demographics',
    );
    expect((sent.data as Map)['gender'], 'female');
  });

  group('region picker', () {
    Finder dropdown(String hint) =>
        find.widgetWithText(DropdownButton<String>, hint);

    Future<void> open(WidgetTester tester) async {
      await show(tester, EditProfilePage(apiClient: api()));
      await tester.tap(find.textContaining('Pilih kota / kabupaten'));
      await tester.pumpAndSettle();
    }

    testWidgets('offers the regions of the server only', (tester) async {
      answers['/regions/provinces'] = () => jsonBody({
        'data': [
          {'id': 2, 'name': 'Papua Tengah'},
        ],
      });
      answers['/regions/cities/2'] = () => jsonBody({
        'data': [
          {'id': 9, 'name': 'Kabupaten Nabire', 'type': 'Kabupaten'},
        ],
      });
      await open(tester);
      await tester.tap(dropdown('Pilih provinsi'));
      await tester.pumpAndSettle();
      expect(find.text('Jawa Tengah'), findsNothing);
      await tester.tap(find.text('Papua Tengah').last);
      await tester.pumpAndSettle();
      await tester.tap(dropdown('Pilih kota / kabupaten'));
      await tester.pumpAndSettle();
      expect(find.text('Semarang'), findsNothing);
      await tester.tap(find.text('Kabupaten Nabire').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Terapkan wilayah'));
      await tester.pumpAndSettle();
      expect(find.text('Kabupaten Nabire, Papua Tengah'), findsOneWidget);
    });

    testWidgets('a failure offers a retry instead of a built-in list', (
      tester,
    ) async {
      answers['/regions/provinces'] = () => jsonBody({}, 500);
      await open(tester);
      expect(find.text('Pilih provinsi'), findsNothing);
      expect(find.text('Terapkan wilayah'), findsNothing);
      answers['/regions/provinces'] = () => jsonBody({
        'data': [
          {'id': 2, 'name': 'Papua Tengah'},
        ],
      });
      await tester.tap(find.text('Coba lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Pilih provinsi'), findsOneWidget);
    });
  });

  testWidgets('the filter offers and counts the loaded products only', (
    tester,
  ) async {
    answers['/shop/official-store'] = () => jsonBody({
      'data': [
        {...officialJson(1, 'Topi VBAT'), 'brand': 'Merek Uji'},
        officialJson(2, 'Kaos VBAT', category: 'Kaos'),
      ],
    });
    await show(tester, OfficialStorePage(apiClient: api()));
    await tester.tap(find.byTooltip('Filter produk'));
    await tester.pumpAndSettle();
    expect(find.text('Xiaomi'), findsNothing);
    expect(find.text('Baterai'), findsNothing);
    expect(find.text('Terapkan (2 produk)'), findsOneWidget);
    await tester.tap(find.widgetWithText(SirkuitChip, 'Merek Uji'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan (1 produk)'));
    await tester.pumpAndSettle();
    expect(find.text('Topi VBAT'), findsOneWidget);
    expect(find.text('Kaos VBAT'), findsNothing);

    // The choice is still there when the filter opens again.
    await tester.tap(find.byTooltip('Filter produk'));
    await tester.pumpAndSettle();
    expect(find.text('Terapkan (1 produk)'), findsOneWidget);
  });

  testWidgets('products without a brand have no brand filter', (tester) async {
    answers['/shop/official-store'] = () => jsonBody({
      'data': [officialJson(1, 'Topi VBAT')],
    });
    await show(tester, OfficialStorePage(apiClient: api()));
    await tester.tap(find.byTooltip('Filter produk'));
    await tester.pumpAndSettle();
    expect(find.text('Brand'), findsNothing);
  });
}
