import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/core/widgets/sirkuit_components.dart';
import 'package:vbat_ponsel/core/widgets/skeleton_loading.dart';
import 'package:vbat_ponsel/core/widgets/vbat_navigation.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/login_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/pages/register_page.dart';
import 'package:vbat_ponsel/features/auth/presentation/widgets/auth_tablet_hero.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/payment_repository.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/quiz_repository.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/results_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/checkout_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_syllabus_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/free_course_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_results_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/offline_downloads_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/payment_status_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/pricelist_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/quiz_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/video_player_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/widgets/course_widgets.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/alumni_directory_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_page.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/global_search_page.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/home_header_sliver.dart';
import 'package:vbat_ponsel/features/home/presentation/pages/home_page.dart';
import 'package:vbat_ponsel/features/main_navigation/presentation/widgets/app_tour_overlay.dart';
import 'package:vbat_ponsel/features/notifikasi/presentation/pages/notification_page.dart'
    as notifikasi_page;
import 'package:vbat_ponsel/features/profile/presentation/pages/about_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/badges_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/edit_profile_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/guest_profile_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/help_center_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/profile_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/settings_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/subscription_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/transaction_history_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/widgets/kta_digital_card.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/best_deals_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/brand_detail_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/brand_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/discount_event_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/official_store_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/product_detail_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/shop_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/sponsor_detail_page.dart';
import 'package:vbat_ponsel/features/shop/presentation/pages/wishlist_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;
import 'payment_flow_test.dart' show transactionJson;
import 'pricelist_page_test.dart' show packageJson, paymentRepository;
import 'quiz_test.dart' show attemptJson, overviewJson, quizResponse;
import 'results_test.dart' show courseResult, credential;
import 'subscription_page_test.dart' show subscriptionApi;
import 'transaction_history_page_test.dart' show historyJson;
import 'student_courses_test.dart' show courseJson, pageJson, syllabusJson;

void _setLogicalSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrapRouter({
  required Widget home,
  ThemeMode themeMode = ThemeMode.light,
}) {
  ThemeManager.themeModeNotifier.value = themeMode;
  final router = GoRouter(
    initialLocation: '/test',
    routes: [
      GoRoute(path: '/test', builder: (_, _) => home),
      GoRoute(
        path: '/offline-downloads',
        builder: (_, _) => const Scaffold(body: Text('offline_downloads')),
      ),
      GoRoute(
        path: '/learning-search',
        builder: (_, _) => const Scaffold(body: Text('learning_search')),
      ),
      GoRoute(
        path: '/checkout',
        builder: (_, _) => const Scaffold(body: Text('checkout_route')),
      ),
      GoRoute(
        path: '/brand-detail/:name',
        builder: (_, s) => Scaffold(body: Text('brand_${s.pathParameters['name']}')),
      ),
      GoRoute(
        path: '/forum-detail',
        builder: (_, _) => const Scaffold(body: Text('forum_detail')),
      ),
      GoRoute(
        path: '/product-detail',
        builder: (_, _) => const Scaffold(body: Text('product_detail')),
      ),
      GoRoute(
        path: '/best-deals',
        builder: (_, _) => const Scaffold(body: Text('best_deals')),
      ),
    ],
  );
  return MaterialApp.router(
    theme: ThemeManager.lightTheme,
    darkTheme: ThemeManager.darkTheme,
    themeMode: themeMode,
    routerConfig: router,
  );
}

const _checkoutPage = CheckoutPage(
  packageId: 3,
  packageTitle: 'Android + iPhone Bundle',
  packagePrice: 'Rp2.500.000',
);

PaymentRepository _packagesRepository() => paymentRepository(
  FixtureAdapter(
    (_) => jsonBody({
      'success': true,
      'data': [packageJson()],
    }),
  ),
);

ApiClient _api(Object body) => ApiClient(
  dio: Dio()..httpClientAdapter = FixtureAdapter((_) => jsonBody(body)),
);

BrandPage _brandPage() => BrandPage(
  apiClient: _api({
    'data': {
      'popular': [],
      'all': [
        for (final name in ['Advan', 'Samsung', 'Xiaomi'])
          {'name': name, 'slug': name, 'is_popular': name != 'Advan'},
      ],
    },
  }),
);

Future<void> _seedSession() async {
  SessionManager.dioFactoryOverride = (o) => Dio(o)
    ..httpClientAdapter = FixtureAdapter(
      (r) => jsonBody(
        r.path == '/auth/me' ? profile(1) : {'success': true, 'data': {}},
      ),
    );
  await SessionManager.saveSession(
    token: 'fixture-token',
    name: '',
    email: '',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    WishlistHelper.items.clear();
    WishlistHelper.itemsCountNotifier.value = 0;
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    await _seedSession();
  });

  tearDown(() async {
    WishlistHelper.items.clear();
    WishlistHelper.itemsCountNotifier.value = 0;
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });

  testWidgets('TB02: Belajar tablet header exposes Unduhan CTA on landscape', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(1194, 834));

    final dio = Dio()
      ..httpClientAdapter = FixtureAdapter(
        (r) => jsonBody(pageJson([courseJson(id: 1)], scope: 'catalog')),
      );
    final repo = CourseRepositoryImpl(apiClient: ApiClient(dio: dio));

    await tester.pumpWidget(
      _wrapRouter(home: LearningPage(repository: repo, initialScope: 'catalog')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Unduhan'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TB03: CourseSyllabusPage renders split layout on 1194x834', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(1194, 834));

    final dio = Dio()
      ..httpClientAdapter = FixtureAdapter((r) => jsonBody(syllabusJson()));
    final repo = CourseRepositoryImpl(apiClient: ApiClient(dio: dio));

    await tester.pumpWidget(
      _wrapRouter(home: CourseSyllabusPage(courseId: 1, repository: repo)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(find.text('Silabus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TB06, TB12, TB13: Shop tablet split and grid render cleanly', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(1194, 834));

    // TB06 ProductDetailPage
    await tester.pumpWidget(
      _wrapRouter(
        home: const ProductDetailPage(
          productData: {
            'name': 'Solder Uap 858D',
            'price': 'Rp450.000',
            'store': 'BraderParts',
            'marketplace': 'Shopee',
            'link': 'https://shopee.co.id/test',
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);

    // TB12 BrandPage + BrandDetailPage
    await tester.pumpWidget(_wrapRouter(home: _brandPage()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(home: const BrandDetailPage(brandName: 'Samsung')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Model HP Samsung'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // TB13 WishlistPage in 834x1194 portrait dark mode
    _setLogicalSize(tester, const Size(834, 1194));
    WishlistHelper.items.addAll([
      {
        'name': 'Baterai iPhone 13',
        'price': 'Rp320.000',
        'store': 'BraderParts Official',
        'link': 'https://shopee.co.id/a',
      },
      {
        'name': 'IC Power PM8150',
        'price': 'Rp95.000',
        'store': 'BraderParts Official',
        'link': 'https://tokopedia.com/b',
      },
      {
        'name': 'Kawat Jumper 0.02mm',
        'price': 'Rp45.000',
        'store': 'BraderParts Official',
        'link': 'https://shopee.co.id/c',
      },
    ]);
    await tester.pumpWidget(
      _wrapRouter(home: const WishlistPage(), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.text('Baterai iPhone 13'), findsOneWidget);
    expect(find.text('IC Power PM8150'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TB17 & TB26: Results hardware & credentials use split layout', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(1194, 834));

    final dio = Dio()
      ..httpClientAdapter = FixtureAdapter((r) {
        if (r.path.contains('credentials')) {
          return jsonBody({
            'success': true,
            'data': {
              'items': [credential()],
              'page': 1,
              'last_page': 1,
            },
          });
        }
        return jsonBody({
          'success': true,
          'data': {
            'courses': [courseResult()],
            'page': 1,
            'last_page': 1,
          },
        });
      });
    final repo = ResultsRepository(ApiClient(dio: dio));

    await tester.pumpWidget(
      _wrapRouter(
        home: LearningResultsPage(section: 'hardware', repository: repo),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(
        home: LearningResultsPage(section: 'credentials', repository: repo),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TB18, TB19, TB23: Pricelist, Checkout, Forum, Downloads split', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(1194, 834));

    await tester.pumpWidget(_wrapRouter(home: PricelistPage(repository: _packagesRepository())));
    await tester.pumpAndSettle();
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(find.text('Ringkasan paket'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_wrapRouter(home: _checkoutPage));
    await tester.pumpAndSettle();
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(find.text('Bayar sekarang'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final infoRepo = InfoRepository(
      api: ApiClient(
        dio: Dio()
          ..httpClientAdapter = FixtureAdapter((o) {
            return jsonBody({
              'success': true,
              'data': [
                {
                  'id': 1,
                  'slug': 'info-uji-split',
                  'title': 'Jadwal Pelatihan Batch Baru',
                  'category': 'Berita',
                  'body': 'Detail informasi resmi dari server.',
                  'cta_label': 'Lihat detail',
                },
              ],
            }, 200);
          }),
      ),
    );
    await tester.pumpWidget(_wrapRouter(home: ForumPage(repository: infoRepo)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Bagikan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_wrapRouter(home: const OfflineDownloadsPage()));
    await tester.pumpAndSettle();
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TB25: HardwareLockedSheet shows Dialog on tablet and Sheet on phone', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(834, 1194));

    await tester.pumpWidget(
      _wrapRouter(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => HardwareLockedSheet.show(
                  context,
                  prerequisiteTitle: 'Kelas Android',
                  description: 'Tuntaskan materi.',
                  ctaLabel: 'Lanjutkan',
                  onCta: () {},
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.text('Nanti saja'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Nanti saja'));
    await tester.pumpAndSettle();

    // Phone (< 600 dp) keeps modal bottom sheet without Dialog
    _setLogicalSize(tester, const Size(393, 852));
    await tester.pumpWidget(
      _wrapRouter(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: FilledButton(
                onPressed: () => HardwareLockedSheet.show(
                  context,
                  prerequisiteTitle: 'Kelas Android',
                  description: 'Tuntaskan materi.',
                  ctaLabel: 'Lanjutkan',
                  onCta: () {},
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(Dialog), findsNothing);
    expect(find.text('Nanti saja'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Dark Tablet Mode (153:6780): Auth hero, chips, split & dialog render cleanly', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(1194, 834));

    // TB09 Auth split hero in Dark Mode
    await tester.pumpWidget(
      _wrapRouter(home: const LoginPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    expect(find.byType(AuthTabletHeroPanel), findsOneWidget);
    expect(find.text('Teknisi andal mulai dari sini.'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(home: const RegisterPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    expect(find.byType(AuthTabletHeroPanel), findsOneWidget);
    expect(tester.takeException(), isNull);

    // SirkuitChip selected fill in Dark Mode uses bgBrandSubtle
    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: const Scaffold(
          body: Center(
            child: SirkuitChip(label: 'Semua', selected: true),
          ),
        ),
      ),
    );
    await tester.pump();
    final Material chipMat = tester.widget<Material>(
      find.descendant(
        of: find.byType(SirkuitChip),
        matching: find.byType(Material),
      ),
    );
    expect(chipMat.color, SirkuitColors.dark.bgBrandSubtle);

    // TB06, TB18, TB19, TB23 in Dark Mode
    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: const ProductDetailPage(
          productData: {
            'name': 'LCD OLED iPhone 13',
            'price': 'Rp1.150.000',
            'store': 'BraderParts',
            'link': 'https://shopee.co.id/test',
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(home: PricelistPage(repository: _packagesRepository()), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(home: _checkoutPage, themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);

    final darkInfoRepo = InfoRepository(
      api: ApiClient(
        dio: Dio()
          ..httpClientAdapter = FixtureAdapter((o) {
            return jsonBody({
              'success': true,
              'data': [
                {
                  'id': 1,
                  'slug': 'info-uji-dark-split',
                  'title': 'Jadwal Pelatihan Batch Baru',
                  'category': 'Berita',
                  'body': 'Detail informasi resmi dari server.',
                  'cta_label': 'Lihat detail',
                },
              ],
            }, 200);
          }),
      ),
    );
    await tester.pumpWidget(
      _wrapRouter(home: ForumPage(repository: darkInfoRepo), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Bagikan'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(home: const OfflineDownloadsPage(), themeMode: ThemeMode.dark),
    );
    await tester.pumpAndSettle();
    expect(find.byType(SirkuitSplitLayout), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('01 Beranda Compact Dark (153:18635) uses #0F141C canvas and dark card borders', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: const HomePage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Cari kursus atau sparepart...'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // SirkuitProductCard in dark mode renders borderDefault
    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: const Scaffold(
          body: SizedBox(
            width: 185,
            height: 308,
            child: SirkuitProductCard(
              title: 'LCD iPhone 13 Pro',
              price: 'Rp1.250.000',
              image: SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final Container cardContainer = tester.widget<Container>(
      find.descendant(
        of: find.byType(SirkuitProductCard),
        matching: find.byType(Container),
      ).first,
    );
    final BoxDecoration deco = cardContainer.decoration! as BoxDecoration;
    expect(deco.color, SirkuitColors.dark.bgSurface);
    expect(deco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 600));
  });

  testWidgets('02 Kelas Saya Compact Dark (153:15743) shows Unduhan button and dark card borders', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    final dio = Dio()
      ..httpClientAdapter = FixtureAdapter(
        (r) => jsonBody(pageJson([courseJson(id: 1)], scope: 'mine')),
      );
    final repo = CourseRepositoryImpl(apiClient: ApiClient(dio: dio));

    await tester.pumpWidget(
      _wrapRouter(
        home: LearningPage(repository: repo, initialScope: 'mine'),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Unduhan'), findsNWidgets(2));
    expect(find.text('Cari materi di semua kelas'), findsOneWidget);
    expect(find.text('Fixture B05: kelas 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('03 Detail Kelas Compact Dark (153:15486) renders dark surface, share action, and certificate card', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    final fixture = syllabusJson();
    final data = fixture['data'] as Map<String, dynamic>;
    data['next_unit'] = {
      'kind': 'material',
      'id': 7,
      'course_id': 1,
      'module_id': 10,
      'title': 'Video pengukuran',
      'material_type': 'youtube_video',
      'can_open': true,
      'reason': 'accessible',
      'is_required': true,
    };
    final dio = Dio()
      ..httpClientAdapter = FixtureAdapter((r) => jsonBody(fixture));
    final repo = CourseRepositoryImpl(apiClient: ApiClient(dio: dio));

    await tester.pumpWidget(
      _wrapRouter(
        home: CourseSyllabusPage(courseId: 1, repository: repo),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.byIcon(Icons.share_rounded), findsOneWidget);
    expect(find.text('Syarat e-sertifikat'), findsOneWidget);
    expect(find.text('Silabus'), findsOneWidget);
    expect(find.text('Lanjutkan belajar'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.share_rounded));
    await tester.pump();
    expect(find.text('Tautan kelas disalin'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('04 Pemutar Video Compact Dark (153:15549) renders dark canvas, mandatory banner, and playlist rows', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: const VideoPlayerPage(
          title: '3.2 Membaca skema jalur power',
          isPreview: true,
          playlist: [
            {'title': '3.2 Membaca skema jalur power'},
            {'title': '3.3 Short di jalur VBAT'},
            {'title': 'Kuis Modul 3'},
          ],
          currentIndex: 0,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(
      find.text('Mode wajib tonton: video tidak bisa dipercepat atau dilewati.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('3.3 Short di jalur VBAT'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Berikutnya di modul ini'), findsOneWidget);
    expect(find.text('3.3 Short di jalur VBAT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('05 Kuis Compact Dark (153:15585) renders dark canvas, bordered question card, and quiz options', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    final dio = Dio()
      ..httpClientAdapter = FixtureAdapter(
        (r) => quizResponse(
          overviewJson(attempt: attemptJson(answers: {'101': 'a'})),
        ),
      );
    final repo = QuizRepository(ApiClient(dio: dio));

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: QuizPage(quizId: 7, repository: repo),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.byIcon(Icons.close_rounded), findsOneWidget);
    expect(find.text('Soal 1 dari 1'), findsOneWidget);
    expect(
      find.text('Pilih prosedur sebelum mengukur tegangan pada papan ponsel.'),
      findsOneWidget,
    );
    expect(find.byType(SirkuitQuizOption), findsNWidgets(2));
    expect(find.text('Kumpulkan jawaban'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('06 Sertifikat Compact Dark (153:15634) renders dark canvas, A4 card, and shield-check status', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    late final ResultsRepository repo;
    final dio = Dio()
      ..httpClientAdapter = FixtureAdapter(
        (r) => jsonBody({
          'success': true,
          'data': {
            'items': [
              credential()
                ..['is_public'] = true
                ..['verification_url'] =
                    '${repo.api.dio.options.baseUrl.replaceFirst(RegExp(r'/$'), '')}/lms/credentials/verify/AND-2026-00418',
            ],
            'page': 1,
            'last_page': 1,
          },
        }),
      );
    repo = ResultsRepository(ApiClient(dio: dio));

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: LearningResultsPage(section: 'credentials', repository: repo),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Sertifikat Saya'), findsOneWidget);
    expect(find.text('SERTIFIKAT KOMPETENSI'), findsOneWidget);
    expect(find.text('Sertifikat valid · tercatat resmi'), findsOneWidget);
    expect(find.text('Salin tautan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('07 Langganan Compact Dark (153:15666) renders dark canvas, KTA card, and plan benefits', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: SubscriptionPage(apiClient: subscriptionApi()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Langganan & Akses'), findsOneWidget);
    expect(find.text('KTA VBAT'), findsOneWidget);
    expect(find.text('Belum Berlangganan'), findsOneWidget);
    expect(find.text('Manfaat keanggotaan'), findsOneWidget);
    expect(find.text('Lihat paket belajar'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('08 Belanja Best Deal + outbound sheet Compact Dark (153:15713) renders dark borders and sheet', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: const BestDealsPage(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Best Deal'), findsOneWidget);

    final BuildContext pageContext = tester.element(find.byType(BestDealsPage));
    WishlistHelper.showMarketplaceSheet(
      pageContext,
      'Solder Station Digital 75W',
      'https://shopee.co.id/brader_parts',
      productId: 12,
      storeName: 'BraderParts',
    );
    await tester.pumpAndSettle();

    expect(find.text('Kamu akan dibuka di Shopee'), findsOneWidget);
    expect(find.text('Buka Shopee'), findsOneWidget);
    expect(find.text('Simpan ke wishlist'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('01 Beranda full scroll Dark (153:18398) scrolls through mosaic blocks and FeedSkeleton cleanly', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: const HomePage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.scrollUntilVisible(
      find.text('Rekomendasi untukmu'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rekomendasi untukmu'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byType(SirkuitFeedFooter),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(SirkuitFeedFooter), findsOneWidget);
    expect(tester.takeException(), isNull);

    // FeedLoadingSkeletonRow cards in dark mode render borderDefault
    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: const Scaffold(
          body: FeedLoadingSkeletonRow(mixedHomeFeed: true),
        ),
      ),
    );
    await tester.pump();
    final Container skeletonCard = tester.widget<Container>(
      find.descendant(
        of: find.byType(ProductCardSkeleton),
        matching: find.byType(Container),
      ).first,
    );
    final BoxDecoration deco = skeletonCard.decoration! as BoxDecoration;
    expect(deco.color, SirkuitColors.dark.bgSurface);
    expect(deco.border, Border.all(color: SirkuitColors.dark.borderDefault));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('B1 Belanja Compact Dark (153:15823) renders dark canvas, sections, and product grid', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: const ShopPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.byType(HomeHeaderSliver), findsOneWidget);
    expect(find.text('Toko Resmi VBAT'), findsNothing);
    expect(find.text('Best Deal'), findsNWidgets(2));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('B2 Detail Produk Compact Dark (153:15893) renders dark canvas, info dividers, and recommendation grid', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: const ProductDetailPage(
          productData: {
            'name': 'Baterai Infinix Hot 10 Play BL-58BX Original',
            'price': 'Rp145.000',
            'original_price': 'Rp180.000',
            'discount_label': '-19%',
            'image': 'assets/images/product_battery.png',
            'images': [
              'assets/images/product_battery.png',
              'assets/images/product_lcd.png',
              'assets/images/product_1.png',
              'assets/images/product_battery.png',
            ],
            'partner': 'BraderParts',
            'tier': 'DIAMOND',
            'rating': '4.9',
            'sold': '1,5 rb',
            'link': 'https://shopee.co.id/brader_parts',
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Detail Produk'), findsOneWidget);
    expect(find.text('Baterai Infinix Hot 10 Play BL-58BX Original'), findsWidgets);
    expect(find.text('Rp145.000'), findsWidgets);
    expect(find.text('Deskripsi produk'), findsOneWidget);
    expect(find.text('Beli di Shopee'), findsOneWidget);
    expect(find.text('Ikuti'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Produk lain'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Produk lain'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('B3 Toko Sponsor Compact Dark (153:15937) renders dark canvas, bordered cards, and product grid', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: const SponsorDetailPage(
          sponsorData: {
            'name': 'BraderParts',
            'tier': 'DIAMOND',
            'location': 'Jakarta Barat',
            'rating': '4.9',
            'followers_count': '12.4 rb',
            'description':
                'Distributor sparepart HP sejak 2015. Transaksi dilakukan di marketplace resmi toko.',
            'marketplace_url': 'https://shopee.co.id/brader_parts',
            'website_url': 'https://braderparts.example.com',
            'products': [
              {
                'name': 'Baterai Infinix Hot 10 Play BL-58BX Original',
                'price': 145000,
                'original_price': 'Rp180.000',
                'discount_label': '-19%',
                'category': 'Baterai',
                'rating': '4.9',
                'sold': '1,5 rb',
                'image': 'assets/images/product_battery.png',
              },
              {
                'name': 'LCD iPhone 11 Pro Max Original Quality',
                'price': 1250000,
                'category': 'LCD',
                'rating': '4.8',
                'sold': '850',
                'image': 'assets/images/product_lcd.png',
              },
            ],
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Toko Mitra'), findsOneWidget);
    expect(find.text('BraderParts'), findsWidgets);
    expect(find.text('Tentang mitra'), findsOneWidget);
    expect(find.text('Shopee'), findsOneWidget);
    expect(find.text('Website'), findsOneWidget);

    final Container aboutCard = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Tentang mitra'),
            matching: find.byType(Container),
          )
          .first,
    );
    final BoxDecoration aboutDeco = aboutCard.decoration! as BoxDecoration;
    expect(aboutDeco.color, SirkuitColors.dark.bgSurface);
    expect(aboutDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.scrollUntilVisible(
      find.byType(SirkuitProductCard).first,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(SirkuitProductCard), findsWidgets);

    await tester.scrollUntilVisible(
      find.byType(SirkuitFeedFooter),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(SirkuitFeedFooter), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('B4 Katalog Best Deal Compact Dark (153:15977) renders dark catalog, chips, sort, and grid', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        home: BestDealsPage(apiClient: _api({'data': []})),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Best Deal'), findsOneWidget);
    expect(find.text('Cari produk promo, alat, atau sponsor…'), findsOneWidget);
    expect(find.text('0 produk diskon terverifikasi'), findsOneWidget);
    expect(find.byType(SirkuitChip), findsWidgets);

    final Container searchBox = tester.widget<Container>(
      find
          .ancestor(
            of: find.byType(TextField),
            matching: find.byType(Container),
          )
          .first,
    );
    final BoxDecoration searchDeco = searchBox.decoration! as BoxDecoration;
    expect(searchDeco.color, SirkuitColors.dark.bgSurface);
    expect(searchDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.tap(find.text('Diskon tertinggi'));
    await tester.pumpAndSettle();
    expect(find.text('Urutkan produk'), findsOneWidget);
    await tester.tap(find.text('Harga termurah'));
    await tester.pumpAndSettle();
    expect(find.text('Harga termurah'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byType(SirkuitFeedFooter),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(SirkuitFeedFooter), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('B5 Semua Brand (A-Z) Compact Dark (153:16013) renders dark canvas, banner, and A-Z list', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: _brandPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Brand HP'), findsOneWidget);
    expect(find.text('Cari brand HP…'), findsOneWidget);
    expect(find.text('Brand terpopuler'), findsOneWidget);
    expect(find.text('Semua brand (A–Z)'), findsOneWidget);
    expect(find.text('Advan'), findsOneWidget);

    final Container listCard = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Advan'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).borderRadius ==
                      BorderRadius.circular(SirkuitSpacing.r16),
            ),
          )
          .first,
    );
    final BoxDecoration listDeco = listCard.decoration! as BoxDecoration;
    expect(listDeco.color, SirkuitColors.dark.bgSurface);
    expect(listDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.enterText(find.byType(TextField), 'xi');
    await tester.pump();
    expect(find.text('Advan'), findsNothing);
    expect(find.text('Xiaomi'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('B6 Detail Brand Compact Dark (153:16119) renders dark hero, filter bar, and model cards', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        home: BrandDetailPage(
          brandName: 'Oppo',
          apiClient: ApiClient(
            dio: Dio()
              ..httpClientAdapter = FixtureAdapter(
                (_) => jsonBody({
                  'data': {
                    'models': [
                      {
                        'series': 'SERI RENO',
                        'name': 'Oppo Reno 12 Pro',
                        'has_course': true,
                      },
                      {'series': 'SERI RENO', 'name': 'Oppo Reno 12'},
                    ],
                  },
                }),
              ),
          ),
        ),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Oppo'), findsOneWidget);
    expect(find.text('Model HP Oppo'), findsOneWidget);
    expect(find.text('2 model tersedia'), findsOneWidget);
    expect(find.text('SERI RENO'), findsOneWidget);
    expect(find.text('Oppo Reno 12 Pro'), findsOneWidget);
    expect(find.text('Oppo Reno 12'), findsOneWidget);

    final Material modelMaterial = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Oppo Reno 12 Pro'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Material &&
                  w.shape is RoundedRectangleBorder &&
                  w.color == SirkuitColors.dark.bgSurface,
            ),
          )
          .first,
    );
    final RoundedRectangleBorder modelShape =
        modelMaterial.shape! as RoundedRectangleBorder;
    expect(modelShape.side, BorderSide(color: SirkuitColors.dark.borderDefault));

    await tester.tap(find.text('Ada kursus').first);
    await tester.pump();
    expect(find.text('Oppo Reno 12 Pro'), findsOneWidget);
    expect(find.text('Oppo Reno 12'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('B7 Wishlist Compact Dark (153:16207) renders dark grouped store cards and disclaimer', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));
    WishlistHelper.clear();
    WishlistHelper.items.addAll([
      {
        'name': 'LCD iPhone 11 Pro Max OLED',
        'price': 'Rp1.250.000',
        'image': 'assets/images/product_lcd.png',
        'link': 'https://shopee.co.id/brader_parts',
        'store': 'BraderParts Indonesia',
      },
      {
        'name': 'Baterai Samsung S20 Ultra',
        'price': 'Rp210.000',
        'image': 'assets/images/product_battery.png',
        'link': 'https://shopee.co.id/brader_parts',
        'store': 'BraderParts Indonesia',
      },
      {
        'name': 'Blower Quick 857D Hot Air Gun',
        'price': 'Rp850.000',
        'image': 'assets/images/product_1.png',
        'link': 'https://shopee.co.id/titan_tools',
        'store': 'TITAN Tools Official',
      },
    ]);
    WishlistHelper.itemsCountNotifier.value = 3;
    addTearDown(WishlistHelper.clear);

    await tester.pumpWidget(
      _wrapRouter(home: const WishlistPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Wishlist Saya'), findsOneWidget);
    expect(find.text('Hapus semua'), findsOneWidget);
    expect(find.text('BraderParts Indonesia'), findsOneWidget);
    expect(find.text('TITAN Tools Official'), findsOneWidget);
    expect(find.text('Kunjungi'), findsNWidgets(2));
    expect(find.text('Beli di Shopee'), findsNWidgets(3));
    expect(
      find.text('Wishlist hanya pengingat. Pembelian tetap di toko marketplace mitra.'),
      findsOneWidget,
    );

    final Container storeCard = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('BraderParts Indonesia'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).borderRadius ==
                      BorderRadius.circular(SirkuitSpacing.r16),
            ),
          )
          .first,
    );
    final BoxDecoration storeDeco = storeCard.decoration! as BoxDecoration;
    expect(storeDeco.color, SirkuitColors.dark.bgSurface);
    expect(storeDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('B8 Event Diskon Compact Dark (153:16264) renders dark header and grid, without a countdown when no event runs', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        home: DiscountEventPage(apiClient: _api({'has_active_event': false})),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Event Diskon'), findsOneWidget);
    expect(find.text('EVENT'), findsOneWidget);
    expect(find.text('Belum ada event diskon aktif saat ini'), findsOneWidget);
    expect(find.text('Berakhir dalam'), findsNothing);
    expect(find.text('Cari produk diskon…'), findsOneWidget);

    final Container searchBox = tester.widget<Container>(
      find
          .ancestor(
            of: find.byType(TextField),
            matching: find.byType(Container),
          )
          .first,
    );
    final BoxDecoration searchDeco = searchBox.decoration! as BoxDecoration;
    expect(searchDeco.color, SirkuitColors.dark.bgSurface);
    expect(searchDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.scrollUntilVisible(
      find.byType(SirkuitFeedFooter),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byType(SirkuitFeedFooter), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('A1 Akun Profil + KTA Compact Dark (153:16304) renders dark header, stats, badges, and menu groups', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: const ProfilePage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Akun'), findsOneWidget);
    expect(find.text('Ubah'), findsOneWidget);
    expect(find.text('Video'), findsOneWidget);
    expect(find.text('Badge & pencapaian'), findsOneWidget);
    expect(find.text('PEMBELAJARAN'), findsOneWidget);

    Container findBorderedSurfaceCard(String descendantText) {
      return tester.widget<Container>(
        find
            .ancestor(
              of: find.text(descendantText),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Container &&
                    w.decoration is BoxDecoration &&
                    (w.decoration! as BoxDecoration).borderRadius ==
                        BorderRadius.circular(SirkuitSpacing.r16) &&
                    (w.decoration! as BoxDecoration).color ==
                        SirkuitColors.dark.bgSurface,
              ),
            )
            .first,
      );
    }

    final BoxDecoration statsDeco =
        findBorderedSurfaceCard('Video').decoration! as BoxDecoration;
    expect(statsDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    final BoxDecoration badgesDeco =
        findBorderedSurfaceCard('Badge & pencapaian').decoration! as BoxDecoration;
    expect(badgesDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    final BoxDecoration menuDeco =
        findBorderedSurfaceCard('Kelas & hasil belajar').decoration!
            as BoxDecoration;
    expect(menuDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.scrollUntilVisible(
      find.text('Keluar dari akun'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('AKUN & LANGGANAN'), findsOneWidget);
    expect(find.text('PENGATURAN & LAINNYA'), findsOneWidget);
    expect(find.text('Keluar dari akun'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('A2 KTA QR verifikasi publik Compact Dark (153:16379) opens bordered dark dialog cleanly', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    final bool prevLoggedIn = SessionManager.isLoggedIn.value;
    final String prevName = SessionManager.userNameNotifier.value;
    final String prevMember = SessionManager.membershipNumberNotifier.value;
    SessionManager.isLoggedIn.value = true;
    SessionManager.userNameNotifier.value = 'Andi Pratama Wijaya';
    SessionManager.membershipNumberNotifier.value = 'VBAT-2026-0418';
    addTearDown(() {
      SessionManager.isLoggedIn.value = prevLoggedIn;
      SessionManager.userNameNotifier.value = prevName;
      SessionManager.membershipNumberNotifier.value = prevMember;
    });

    await tester.pumpWidget(
      _wrapRouter(home: const ProfilePage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await tester.tap(find.byType(KtaDigitalCard));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(Dialog), findsOneWidget);
    final Dialog qrDialog = tester.widget<Dialog>(find.byType(Dialog));
    expect(qrDialog.backgroundColor, SirkuitColors.dark.bgSurface);
    final RoundedRectangleBorder dialogShape =
        qrDialog.shape! as RoundedRectangleBorder;
    expect(dialogShape.side, BorderSide(color: SirkuitColors.dark.borderDefault));

    expect(find.text('Verifikasi KTA publik'), findsOneWidget);
    expect(
      find.text('Pindai untuk memastikan keaslian anggota'),
      findsOneWidget,
    );
    expect(find.text('VBAT-2026-0418'), findsNWidgets(2));
    expect(find.text('Andi Pratama Wijaya'), findsNWidgets(3));
    expect(find.text('Aktif seumur hidup'), findsOneWidget);
    expect(find.text('Salin link verifikasi'), findsOneWidget);
    expect(find.text('Tutup'), findsOneWidget);

    await tester.tap(find.text('Tutup'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(Dialog), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('A3 Akun Tamu Compact Dark (153:16404) renders dark header, benefit card, and explore tiles', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        home: const GuestProfilePage(redirectIfLoggedOut: false),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Belum masuk ke akun'), findsOneWidget);
    expect(
      find.text('Masuk untuk menyimpan progres, sertifikat & KTA'),
      findsOneWidget,
    );
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.text('Daftar gratis'), findsOneWidget);
    expect(find.text('Keuntungan member'), findsOneWidget);
    expect(find.text('Preview video materi gratis'), findsOneWidget);
    expect(find.text('Sertifikat digital resmi & KTA'), findsOneWidget);
    expect(find.text('Bergabung komunitas teknisi'), findsOneWidget);
    expect(find.text('Harga spesial dari mitra sponsor'), findsOneWidget);
    expect(find.text('Jelajahi dulu'), findsOneWidget);
    expect(find.text('Lihat kursus'), findsOneWidget);
    expect(find.text('Lihat produk'), findsOneWidget);
    expect(find.text('Cari brand'), findsOneWidget);

    final Container benefitCard = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Keuntungan member'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).borderRadius ==
                      BorderRadius.circular(SirkuitSpacing.r16),
            ),
          )
          .first,
    );
    final BoxDecoration benefitDeco = benefitCard.decoration! as BoxDecoration;
    expect(benefitDeco.color, SirkuitColors.dark.bgSurface);
    expect(benefitDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('A4 Edit Profil Compact Dark (153:16441) renders dark warning banner, form fields, and sticky CTA', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: const EditProfilePage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Edit Profil'), findsOneWidget);
    expect(find.text('Simpan'), findsOneWidget);
    expect(find.text('Ganti foto'), findsOneWidget);
    expect(find.text('DATA PRIBADI'), findsOneWidget);
    expect(find.text('Nama lengkap (untuk sertifikat)'), findsOneWidget);
    expect(find.text('INFORMASI KONTAK'), findsOneWidget);
    expect(find.text('Simpan perubahan'), findsOneWidget);

    final Container warningBox = tester.widget<Container>(
      find
          .ancestor(
            of: find.textContaining('Pastikan data benar.'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).color ==
                      SirkuitColors.dark.bgPromoSubtle,
            ),
          )
          .first,
    );
    final BoxDecoration warningDeco = warningBox.decoration! as BoxDecoration;
    expect(
      warningDeco.border,
      Border.all(color: SirkuitColors.dark.statusWarning.withValues(alpha: 0.3)),
    );

    await tester.scrollUntilVisible(
      find.text('Hapus akun saya'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('MEDIA SOSIAL'), findsOneWidget);
    expect(find.text('Hapus akun saya'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Ganti foto'),
      -300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ganti foto'));
    await tester.pumpAndSettle();
    expect(find.text('Ganti foto profil'), findsOneWidget);
    // No camera package yet, and no photo to remove.
    expect(find.text('Kamera'), findsNothing);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('Hapus foto'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('A5 Pengaturan Compact Dark (153:16475) renders dark theme cards, switches, and section dividers', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: const SettingsPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Pengaturan'), findsOneWidget);
    expect(find.text('TEMA TAMPILAN'), findsOneWidget);
    expect(find.text('Terang'), findsOneWidget);
    expect(find.text('Gelap'), findsOneWidget);
    expect(find.text('Sistem'), findsOneWidget);
    expect(find.text('NOTIFIKASI'), findsOneWidget);
    expect(find.text('Pengingat belajar harian'), findsOneWidget);
    expect(find.text('BAHASA'), findsNothing);
    expect(find.text('VIDEO'), findsOneWidget);

    final Container notifCard = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Pengingat belajar harian'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).borderRadius ==
                      BorderRadius.circular(SirkuitSpacing.r16),
            ),
          )
          .first,
    );
    final BoxDecoration notifDeco = notifCard.decoration! as BoxDecoration;
    expect(notifDeco.color, SirkuitColors.dark.bgSurface);
    expect(notifDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.scrollUntilVisible(
      find.text('VBAT Ponsel v1.0.0'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('INFORMASI'), findsOneWidget);
    expect(find.text('Hubungi bantuan'), findsOneWidget);
    expect(find.text('Kebijakan privasi'), findsOneWidget);
    expect(find.text('Syarat & ketentuan'), findsOneWidget);
    expect(find.text('Tentang VBAT Ponsel'), findsOneWidget);
    expect(find.text('VBAT Ponsel v1.0.0'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('A6 Riwayat Transaksi Compact Dark (153:16538) renders dark cards, pills, and filters', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        home: TransactionHistoryPage(
          repository: paymentRepository(
            FixtureAdapter(
              (_) => jsonBody(
                historyJson([
                  transactionJson('settlement', id: 1234),
                  transactionJson('pending', id: 1180),
                  transactionJson('cancelled', id: 1095),
                ]),
              ),
            ),
          ),
        ),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Riwayat Transaksi'), findsOneWidget);
    expect(find.text('VBAT-20261222-1234'), findsOneWidget);
    expect(find.text('VBAT-20261222-1180'), findsOneWidget);
    expect(find.text('Menunggu pembayaran'), findsOneWidget);
    expect(find.text('Lanjutkan pembayaran'), findsOneWidget);
    expect(find.text('VBAT-20261222-1095'), findsOneWidget);

    final Container trxCard = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('VBAT-20261222-1234'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).borderRadius ==
                      BorderRadius.circular(SirkuitSpacing.r16),
            ),
          )
          .first,
    );
    final BoxDecoration trxDeco = trxCard.decoration! as BoxDecoration;
    expect(trxDeco.color, SirkuitColors.dark.bgSurface);
    expect(trxDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.tap(find.text('Menunggu'));
    await tester.pump();
    expect(find.text('VBAT-20261222-1180'), findsOneWidget);
    expect(find.text('VBAT-20261222-1234'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('A7 Pusat Bantuan Compact Dark (153:16584) renders dark cards, Pak Tomi banner, and FAQ accordion', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    SessionManager.isPremium.value = true;
    AppConfigStore.vipWhatsapp = '62811000';
    await tester.pumpWidget(
      _wrapRouter(
        home: HelpCenterPage(
          apiClient: _api({
            'data': [
              {
                'question': 'Kenapa video tidak bisa dipercepat?',
                'answer': 'Jawaban dari server.',
              },
              {
                'question': 'Bagaimana cara klaim retur baterai/LCD?',
                'answer': 'Jawaban dari server.',
              },
            ],
          }),
        ),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Pusat Bantuan'), findsOneWidget);
    expect(find.text('Cari topik bantuan…'), findsOneWidget);
    expect(find.text('Chat Pak Tomi (WhatsApp)'), findsOneWidget);
    expect(find.text('Email bantuan'), findsOneWidget);
    expect(find.text('Tanya jawab populer'), findsOneWidget);
    expect(find.text('Kenapa video tidak bisa dipercepat?'), findsOneWidget);

    Container findBorderedCard(String text) {
      return tester.widget<Container>(
        find
            .ancestor(
              of: find.text(text),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Container &&
                    w.decoration is BoxDecoration &&
                    (w.decoration! as BoxDecoration).borderRadius ==
                        BorderRadius.circular(SirkuitSpacing.r16) &&
                    (w.decoration! as BoxDecoration).color ==
                        SirkuitColors.dark.bgSurface,
              ),
            )
            .first,
      );
    }

    final BoxDecoration emailDeco =
        findBorderedCard('Email bantuan').decoration! as BoxDecoration;
    expect(emailDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    final BoxDecoration faqDeco =
        findBorderedCard('Kenapa video tidak bisa dipercepat?').decoration!
            as BoxDecoration;
    expect(faqDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.enterText(find.byType(TextField), 'retur');
    await tester.pump();
    expect(
      find.text('Bagaimana cara klaim retur baterai/LCD?'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('A8 Tentang VBAT Ponsel Compact Dark (153:16631) renders dark version, bordered card, and sheet', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: const AboutPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Scaffold scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Tentang'), findsOneWidget);
    expect(find.textContaining('Versi '), findsOneWidget);
    expect(
      find.textContaining('PT Quantum Telematika Nusantara'),
      findsOneWidget,
    );
    expect(find.text('Profil perusahaan'), findsOneWidget);
    expect(find.text('Syarat & ketentuan layanan'), findsOneWidget);
    expect(find.text('Kebijakan privasi'), findsOneWidget);
    expect(find.text('Lisensi perangkat lunak'), findsOneWidget);

    final Container menuCard = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('Profil perusahaan'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).borderRadius ==
                      BorderRadius.circular(SirkuitSpacing.r16),
            ),
          )
          .first,
    );
    final BoxDecoration menuDeco = menuCard.decoration! as BoxDecoration;
    expect(menuDeco.color, SirkuitColors.dark.bgSurface);
    expect(menuDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));

    await tester.tap(find.text('Profil perusahaan'));
    await tester.pumpAndSettle();
    expect(find.text('PT Quantum Telematika Nusantara'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('A1 Akun Dark v1.5.4 (153:18859) renders ProfilePage with dark VbatBottomNav cleanly', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: Scaffold(
          backgroundColor: SirkuitColors.dark.bgCanvas,
          body: const ProfilePage(),
          bottomNavigationBar: VbatBottomNav(
            activeLogicalIndex: 4,
            tokens: SirkuitColors.dark,
            onSelectLogicalIndex: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    final Container navBox = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(VbatBottomNav),
            matching: find.byType(Container),
          )
          .first,
    );
    final BoxDecoration navDeco = navBox.decoration! as BoxDecoration;
    expect(navDeco.color, SirkuitColors.dark.bgSurface);
    expect(
      navDeco.border,
      Border(top: BorderSide(color: SirkuitColors.dark.borderDefault)),
    );
    expect(find.byType(ProfilePage), findsOneWidget);
    expect(find.text('Akun'), findsNWidgets(2));
    expect(find.text('KtaCard'), findsNothing);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('Belajar L1 and L3 Compact Dark render dark AppBar dividers and status card borders', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: PricelistPage(repository: _packagesRepository()), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    final AppBar l1AppBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(
      l1AppBar.shape,
      Border(bottom: BorderSide(color: SirkuitColors.dark.borderDefault)),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(
        home: PaymentStatusPage(
          transactionId: 41,
          repository: paymentRepository(
            FixtureAdapter(
              (_) => jsonBody({
                'success': true,
                'data': transactionJson('settlement'),
              }),
            ),
          ),
        ),
        themeMode: ThemeMode.dark,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final Scaffold l3Scaffold =
        tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(l3Scaffold.backgroundColor, SirkuitColors.dark.bgCanvas);
    expect(find.text('Pembayaran berhasil'), findsOneWidget);
    final Container l3Card = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('No. referensi'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).borderRadius ==
                      BorderRadius.circular(SirkuitSpacing.r16),
            ),
          )
          .first,
    );
    final BoxDecoration l3Deco = l3Card.decoration! as BoxDecoration;
    expect(l3Deco.color, SirkuitColors.dark.bgSurface);
    expect(l3Deco.border, Border.all(color: SirkuitColors.dark.borderDefault));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('Auth S3, S4, and S8 Compact Dark render #171D28 surface and bordered tour bubble', (
    tester,
  ) async {
    _setLogicalSize(tester, const Size(393, 852));

    await tester.pumpWidget(
      _wrapRouter(home: const LoginPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    final Scaffold s3Scaffold =
        tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(s3Scaffold.backgroundColor, SirkuitColors.dark.bgSurface);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(home: const RegisterPage(), themeMode: ThemeMode.dark),
    );
    await tester.pump();
    final Scaffold s4Scaffold =
        tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(s4Scaffold.backgroundColor, SirkuitColors.dark.bgSurface);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _wrapRouter(
        themeMode: ThemeMode.dark,
        home: Scaffold(
          backgroundColor: SirkuitColors.dark.bgCanvas,
          body: Stack(
            children: [
              const SizedBox.expand(),
              AppTourOverlay(
                stepIndex: 0,
                useRail: false,
                destinationKeys: const {},
                onNext: () {},
                onSkip: () {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1 dari 4'), findsOneWidget);
    final Container bubbleCard = tester.widget<Container>(
      find
          .ancestor(
            of: find.text('1 dari 4'),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration! as BoxDecoration).borderRadius ==
                      BorderRadius.circular(SirkuitSpacing.r16),
            ),
          )
          .first,
    );
    final BoxDecoration bubbleDeco = bubbleCard.decoration! as BoxDecoration;
    expect(bubbleDeco.color, SirkuitColors.dark.bgSurface);
    expect(bubbleDeco.border, Border.all(color: SirkuitColors.dark.borderDefault));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets(
    'Badges A9, OfficialStore B9, Forum I1/I3, Search H1, Notif H2, FreeCourse D render Dark Mode cleanly',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      _setLogicalSize(tester, const Size(393, 852));

      await tester.pumpWidget(
        _wrapRouter(home: const BadgesPage(), themeMode: ThemeMode.dark),
      );
      await tester.pump();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        SirkuitColors.dark.bgCanvas,
      );
      expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNotNull);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapRouter(home: const OfficialStorePage(), themeMode: ThemeMode.dark),
      );
      await tester.pump();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        SirkuitColors.dark.bgCanvas,
      );
      expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNotNull);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapRouter(home: const ForumPage(), themeMode: ThemeMode.dark),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        SirkuitColors.dark.bgCanvas,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapRouter(
          home: const AlumniDirectoryPage(),
          themeMode: ThemeMode.dark,
        ),
      );
      await tester.pump();
      expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNotNull);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapRouter(home: const GlobalSearchPage(), themeMode: ThemeMode.dark),
      );
      await tester.pump();
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        SirkuitColors.dark.bgCanvas,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapRouter(
          home: const notifikasi_page.NotificationPage(),
          themeMode: ThemeMode.dark,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        SirkuitColors.dark.bgCanvas,
      );
      expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNotNull);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        _wrapRouter(home: const FreeCoursePage(), themeMode: ThemeMode.dark),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        SirkuitColors.dark.bgCanvas,
      );
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    },
  );

  testWidgets(
    'Tablet Dark Mode (153:6780): VbatNavRail and TB01-TB23 landscape (1194x834) & portrait (834x1194) render cleanly',
    (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});

      // Test VbatNavRail in Dark Mode on 1194x834 landscape
      _setLogicalSize(tester, const Size(1194, 834));
      await tester.pumpWidget(
        _wrapRouter(
          themeMode: ThemeMode.dark,
          home: Scaffold(
            backgroundColor: SirkuitColors.dark.bgCanvas,
            body: Row(
              children: [
                VbatNavRail(
                  activeLogicalIndex: 0,
                  tokens: SirkuitColors.dark,
                  onSelectLogicalIndex: (_) {},
                ),
                const Expanded(child: HomePage()),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      final Container railContainer = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(VbatNavRail),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Container &&
                    w.decoration is BoxDecoration &&
                    (w.decoration! as BoxDecoration).border is Border &&
                    ((w.decoration! as BoxDecoration).border! as Border).right !=
                        BorderSide.none,
              ),
            )
            .first,
      );
      final BoxDecoration railDeco = railContainer.decoration! as BoxDecoration;
      expect(railDeco.color, SirkuitColors.dark.bgSurface);
      expect(
        (railDeco.border! as Border).right.color,
        SirkuitColors.dark.borderDefault,
      );
      expect(tester.takeException(), isNull);

      for (final size in const [Size(1194, 834), Size(834, 1194)]) {
        _setLogicalSize(tester, size);

        // TB01 Home, TB05 Shop, TB08 Profile, TB11 BestDeals, TB12 Brand,
        // TB13 Wishlist, TB14 OfficialStore, TB15 Search, TB16 Ebook, TB22 FreeCourse
        for (final page in <Widget>[
          const HomePage(),
          const ShopPage(),
          const ProfilePage(),
          const SponsorDetailPage(
            sponsorData: {
              'name': 'BraderParts',
              'tier': 'DIAMOND',
              'location': 'Jakarta Barat',
              'rating': '4.9',
            },
          ),
          const BestDealsPage(),
          const BrandPage(),
          const WishlistPage(),
          const OfficialStorePage(),
          const GlobalSearchPage(),
          const EbookPage(),
          const FreeCoursePage(),
          const ForumPage(),
        ]) {
          await tester.pumpWidget(
            _wrapRouter(home: page, themeMode: ThemeMode.dark),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            tester
                .widget<Scaffold>(find.byType(Scaffold).first)
                .backgroundColor,
            SirkuitColors.dark.bgCanvas,
          );
          expect(tester.takeException(), isNull);
        }
      }

      // Advance timers cleanly before disposal
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 100));
    },
  );
}
