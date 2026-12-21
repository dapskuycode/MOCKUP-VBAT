import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/alumni_directory_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/alumni_shop_form_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/edit_profile_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

/// The `AlumniShop` row as the server returns it.
Map<String, dynamic> shopJson({String status = 'approved'}) => {
  'id': 4,
  'user_id': 7,
  'shop_name': 'Konter Uji',
  'address': 'Jl. Uji 1',
  'city_name': 'Semarang',
  'province_id': 2,
  'city_id': 9,
  'whatsapp_number': '0812345',
  'specialties': ['iPhone', 'LCD'],
  'is_public_opt_in': true,
  'verification_status': status,
};

void main() {
  late FixtureAdapter server;
  late ResponseBody Function() stored;
  late ResponseBody Function(Map<String, dynamic>) put;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    stored = () => jsonBody({'success': true, 'data': shopJson()});
    put = (sent) => jsonBody({
      'success': true,
      'data': {...shopJson(status: 'pending'), ...sent},
    });
    server = FixtureAdapter(
      (o) => o.path != '/user/alumni-shop'
          ? jsonBody({'message': 'Not found'}, 404)
          : o.method == 'PUT'
          ? put(Map<String, dynamic>.from(jsonDecode(jsonEncode(o.data)) as Map))
          : stored(),
    );
  });

  ApiClient api([FixtureAdapter? adapter]) =>
      ApiClient(dio: Dio()..httpClientAdapter = adapter ?? server);
  List<Map> puts() => [
    for (final r in server.requests)
      if (r.method == 'PUT') r.data as Map,
  ];

  Future<void> show(WidgetTester tester, Widget page) async {
    tester.view.physicalSize = const Size(393, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(path: '/', builder: (_, _) => page),
            GoRoute(
              path: '/alumni-shop-form',
              builder: (_, _) => const Text('form konter'),
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(int index) => find.byType(TextFormField).at(index);
  Future<void> save(WidgetTester tester) async {
    await tester.tap(find.text('Simpan konter'));
    await tester.pumpAndSettle();
  }

  testWidgets('a new shop is checked, sent and waits for the admin', (
    tester,
  ) async {
    stored = () => jsonBody({'success': true, 'data': null});
    await show(tester, AlumniShopFormPage(apiClient: api()));
    expect(find.text('Belum terdaftar'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);

    await tester.enterText(field(0), 'AB');
    await tester.enterText(field(3), 'wa.me/62812');
    await tester.enterText(field(4), '1,2,3,4,5,6,7,8,9');
    await save(tester);
    expect(find.text('Nama konter harus 3–160 karakter'), findsOneWidget);
    expect(find.text('Alamat harus 5–500 karakter'), findsOneWidget);
    expect(find.textContaining('Isi dengan angka'), findsOneWidget);
    expect(find.text('Maksimal 8 keahlian'), findsOneWidget);
    expect(puts(), isEmpty);

    await tester.enterText(field(0), ' Konter Baru ');
    await tester.enterText(field(1), 'Jl. Baru 2');
    await tester.enterText(field(3), '');
    await tester.enterText(field(4), 'iPhone, , LCD');
    await tester.tap(find.byType(Switch));
    await save(tester);
    expect(puts().single, {
      'shop_name': 'Konter Baru',
      'address': 'Jl. Baru 2',
      'city_name': null,
      'province_id': null,
      'city_id': null,
      'whatsapp_number': null,
      'specialties': ['iPhone', 'LCD'],
      'is_public_opt_in': true,
    });
    expect(find.text('Menunggu verifikasi admin'), findsOneWidget);
  });

  testWidgets('name, address or WhatsApp warns before an approved shop is sent', (
    tester,
  ) async {
    for (final index in [0, 1, 3]) {
      server.requests.clear();
      await show(tester, AlumniShopFormPage(apiClient: api()));
      expect(find.text('Terverifikasi'), findsOneWidget);
      await tester.enterText(field(index), '08123456');
      await save(tester);
      expect(find.text('Konter akan ditinjau ulang'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(puts(), isEmpty);

      await save(tester);
      await tester.tap(find.text('Tetap simpan'));
      await tester.pumpAndSettle();
      expect(puts(), hasLength(1));
      expect(find.text('Menunggu verifikasi admin'), findsOneWidget);
    }
  });

  testWidgets('other changes save without a warning and keep the region', (
    tester,
  ) async {
    put = (sent) => jsonBody({
      'data': {...shopJson(), ...sent},
    });
    await show(tester, AlumniShopFormPage(apiClient: api()));
    await tester.enterText(field(4), 'Android');
    await save(tester);
    expect(find.text('Terverifikasi'), findsOneWidget);
    expect(puts().last['specialties'], ['Android']);
    expect(puts().last['province_id'], 2);
    expect(puts().last['city_id'], 9);

    await tester.enterText(field(2), 'Solo');
    await save(tester);
    expect(puts().last['city_name'], 'Solo');
    expect(puts().last.containsKey('city_id'), isFalse);
  });

  testWidgets('a rejected shop, a refusal and a failed load are explained', (
    tester,
  ) async {
    stored = () => jsonBody({'data': shopJson(status: 'rejected')});
    put = (_) => jsonBody({
      'message': 'x',
      'errors': {
        'shop_name': ['Nama konter tidak valid.'],
      },
    }, 422);
    await show(tester, AlumniShopFormPage(apiClient: api()));
    expect(find.text('Ditolak admin'), findsOneWidget);
    expect(find.textContaining('Alasan'), findsNothing);
    stored = () => jsonBody({
      'data': {
        ...shopJson(status: 'rejected'),
        'rejection_reason': 'Alamat tidak ditemukan',
      },
    });
    await show(tester, AlumniShopFormPage(apiClient: api()));
    expect(
      find.textContaining('Alasan: Alamat tidak ditemukan'),
      findsOneWidget,
    );
    await tester.enterText(field(0), 'Konter Lain');
    await save(tester);
    expect(find.text('Nama konter tidak valid.'), findsOneWidget);
    expect(find.text('Konter Lain'), findsOneWidget);

    stored = () => jsonBody({}, 500);
    await show(tester, AlumniShopFormPage(apiClient: api()));
    expect(find.text('Simpan konter'), findsNothing);
    stored = () => jsonBody({'data': null});
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Belum terdaftar'), findsOneWidget);
  });

  testWidgets('the directory filters by city and links to the form', (
    tester,
  ) async {
    Map<String, dynamic> row(String name, String city) => {
      'id': 1,
      'name': name,
      'owner_name': 'Hendra',
      'address': 'Jl. Uji',
      'city': city,
      'specialties': [],
    };
    var answer = () => jsonBody({}, 500);
    final directory = FixtureAdapter((_) => answer());
    await show(tester, AlumniDirectoryPage(apiClient: api(directory)));
    expect(find.text('Belum ada konter alumni'), findsNothing);
    answer = () => jsonBody({
      'data': [row('Konter A', 'Semarang'), row('Konter B', 'Pontianak')],
    });
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Terdekat'), findsNothing);
    expect(find.text('Spesialis iPhone'), findsNothing);

    await tester.tap(find.text('Pontianak').first);
    await tester.pumpAndSettle();
    expect(find.text('Konter B'), findsOneWidget);
    expect(find.text('Konter A'), findsNothing);

    await tester.tap(find.text('Atur konter saya'));
    await tester.pumpAndSettle();
    expect(find.text('form konter'), findsOneWidget);
  });

  testWidgets('Edit Profil links to the form, guests must sign in', (
    tester,
  ) async {
    await show(tester, const EditProfilePage());
    final link = find.text('Atur konter dan direktori alumni');
    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pumpAndSettle();
    expect(find.text('form konter'), findsOneWidget);

    SessionManager.isLoggedIn.value = false;
    AppRouter.router.go('/alumni-shop-form');
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: AppRouter.router),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(LoginPage), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
