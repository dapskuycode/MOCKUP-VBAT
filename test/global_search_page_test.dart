import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/global_search_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

/// As `SearchApiController::search` sends it.
Map<String, dynamic> searchJson({String suffix = ''}) => {
  'success': true,
  'data': {
    'products': [
      {
        'id': 14,
        'name': 'LCD Uji$suffix',
        'price': 450000,
        'discount_price': 360000,
        'image_url': null,
        'store': 'Toko Uji',
        'tier': 'gold',
        'partner_logo': null,
        'sponsor_logo': null,
      },
    ],
    'courses': [
      {
        'id': 5,
        'title': 'Kelas LCD$suffix',
        'description': null,
        'course_type': 'iphone',
      },
    ],
    'partners': [
      {
        'id': 3,
        'name': 'Mitra LCD$suffix',
        'tier': 'gold',
        'logo': null,
        'logo_url': null,
      },
    ],
    'info': [
      {
        'id': 9,
        'slug': 'magang-lcd',
        'title': 'Magang LCD$suffix',
        'category': 'Magang',
        'body': 'Isi info',
        'external_url': null,
      },
    ],
  },
};

void main() {
  late FixtureAdapter server;
  late FutureOr<ResponseBody> Function(RequestOptions) search;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    search = (_) => jsonBody(searchJson());
    server = FixtureAdapter(
      (o) => switch (o.path) {
        '/search/popular' => jsonBody({
          'success': true,
          'data': ['lcd poco'],
        }),
        '/search' => search(o),
        _ => jsonBody({'message': 'Not found'}, 404),
      },
    );
  });

  Iterable<RequestOptions> searches() =>
      server.requests.where((r) => r.path == '/search');

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget record(BuildContext _, GoRouterState s) => Text('di ${s.uri}');
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => GlobalSearchPage(
                apiClient: ApiClient(dio: Dio()..httpClientAdapter = server),
              ),
            ),
            GoRoute(path: '/courses/:id', builder: record),
            GoRoute(path: '/product-detail', builder: record),
            GoRoute(path: '/sponsor-detail', builder: record),
            GoRoute(path: '/info/:slug', builder: record),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('each kind of result opens its own page', (tester) async {
    for (final (title, target) in [
      ('Kelas LCD', '/courses/5'),
      ('LCD Uji', '/product-detail?id=14'),
      ('Mitra LCD', '/sponsor-detail?id=3'),
      ('Magang LCD', '/info/magang-lcd'),
    ]) {
      await tester.pumpWidget(const SizedBox.shrink());
      await open(tester);
      await tester.enterText(find.byType(TextField), 'lcd');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Rp360.000'), findsOneWidget);
      expect(find.text('-20%'), findsOneWidget);
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(find.text('di $target'), findsOneWidget);
    }
  });

  testWidgets('typing asks the server once and loads no catalog', (
    tester,
  ) async {
    await open(tester);
    expect(server.requests.map((r) => r.path), ['/search/popular']);

    for (final text in ['l', 'lc', 'lcd']) {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(searches(), isEmpty);
    await tester.pumpAndSettle();
    expect(searches().single.queryParameters['q'], 'lcd');
  });

  testWidgets('a late answer for older text is ignored', (tester) async {
    final slow = Completer<ResponseBody>();
    search = (o) => o.queryParameters['q'] == 'lama'
        ? slow.future
        : jsonBody(searchJson(suffix: ' baru'));
    await open(tester);
    await tester.enterText(find.byType(TextField), 'lama');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'baru');
    await tester.pumpAndSettle();
    slow.complete(jsonBody(searchJson(suffix: ' lama')));
    await tester.pumpAndSettle();
    expect(find.text('Kelas LCD baru'), findsOneWidget);
    expect(find.text('Kelas LCD lama'), findsNothing);
  });

  testWidgets('a failure offers a retry, no match is told apart', (
    tester,
  ) async {
    search = (_) => jsonBody({}, 500);
    await open(tester);
    await tester.tap(find.text('lcd poco'));
    await tester.pumpAndSettle();
    expect(find.textContaining('tidak ditemukan'), findsNothing);

    search = (_) => jsonBody({
      'data': {'products': [], 'courses': [], 'partners': [], 'info': []},
    });
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('lcd poco” tidak ditemukan'), findsOneWidget);
  });
}
