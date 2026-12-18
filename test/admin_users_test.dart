import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/sirkuit_tokens.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/admin/data/repositories/admin_user_repository.dart';
import 'package:vbat_ponsel/features/admin/presentation/pages/admin_users_page.dart';
import 'package:vbat_ponsel/features/forum/data/repositories/info_repository.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/create_thread_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_page.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/profile_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

Widget _wrapApp(Widget home, {ThemeMode themeMode = ThemeMode.dark}) {
  ThemeManager.themeModeNotifier.value = themeMode;
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => home),
      GoRoute(path: '/admin/users', builder: (_, _) => const SizedBox()),
      GoRoute(path: '/create-thread', builder: (_, _) => const SizedBox()),
      GoRoute(path: '/main', builder: (_, _) => const SizedBox()),
      GoRoute(path: '/login', builder: (_, _) => const SizedBox()),
    ],
  );
  return MaterialApp.router(
    theme: ThemeData.light(useMaterial3: true),
    darkTheme: ThemeData.dark(useMaterial3: true),
    themeMode: themeMode,
    routerConfig: router,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SessionManager.isLoggedIn.value = false;
    SessionManager.userRole = null;
    SessionManager.userRoleNotifier.value = '';
    SessionManager.userId = null;
  });

  testWidgets(
    'ProfilePage and ForumPage hide Super Admin actions for student and show them for super_admin',
    (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);

      // Logged in as student
      SessionManager.isLoggedIn.value = true;
      SessionManager.userId = 10;
      SessionManager.userRole = 'student';
      SessionManager.userRoleNotifier.value = 'student';

      await tester.pumpWidget(_wrapApp(const ProfilePage()));
      await tester.pump();
      expect(find.text('PANEL SUPERADMIN'), findsNothing);
      expect(find.text('Manajemen & Tambah User'), findsNothing);

      await tester.pumpWidget(_wrapApp(const ForumPage()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Buat Informasi'), findsNothing);

      // Logged in as super_admin
      SessionManager.userRole = 'super_admin';
      SessionManager.userRoleNotifier.value = 'super_admin';

      await tester.pumpWidget(_wrapApp(const ProfilePage()));
      await tester.pump();
      expect(find.text('PANEL SUPERADMIN'), findsOneWidget);
      expect(find.text('Manajemen & Tambah User'), findsOneWidget);
      expect(find.text('Buat Postingan Informasi'), findsOneWidget);

      await tester.pumpWidget(_wrapApp(const ForumPage()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Buat Informasi'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'AdminUsersPage validates Tambah User client-side and submits valid user to backend',
    (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);

      SessionManager.isLoggedIn.value = true;
      SessionManager.userId = 1;
      SessionManager.userRole = 'super_admin';
      SessionManager.userRoleNotifier.value = 'super_admin';

      int postCalls = 0;
      Map<String, dynamic>? lastPayload;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
      dio.httpClientAdapter = FixtureAdapter((options) async {
        if (options.method == 'GET' && options.path.endsWith('/admin/users')) {
          return jsonBody({
            'success': true,
            'data': [
              {
                'id': 1,
                'name': 'Admin VBAT',
                'email': 'admin@vbat.test',
                'role': 'super_admin',
                'membership_status': 'none',
              },
              {
                'id': 2,
                'name': 'Andi Teknisi',
                'email': 'andi@vbat.test',
                'role': 'technician',
                'phone': '081234567890',
                'membership_number': 'VBAT-202612-ABC123',
                'membership_status': 'active',
              },
            ],
            'meta': {'current_page': 1, 'last_page': 1, 'total': 2},
          }, 200);
        }
        if (options.method == 'POST' && options.path.endsWith('/admin/users')) {
          postCalls++;
          lastPayload = Map<String, dynamic>.from(options.data as Map);
          return jsonBody({
            'success': true,
            'data': {
              'id': 3,
              'name': lastPayload!['name'],
              'email': lastPayload!['email'],
              'role': lastPayload!['role'],
              'membership_status': 'none',
            },
          }, 201);
        }
        return jsonBody({'message': 'Not found'}, 404);
      });

      final repo = AdminUserRepository(api: ApiClient(dio: dio));
      await tester.pumpWidget(_wrapApp(AdminUsersPage(repository: repo)));
      await tester.pumpAndSettle();

      expect(
        tester.widget<Scaffold>(find.byType(Scaffold).first).backgroundColor,
        SirkuitColors.dark.bgCanvas,
      );
      expect(find.text('Andi Teknisi'), findsOneWidget);
      expect(find.text('Teknisi'), findsWidgets);

      // Open Tambah User sheet
      await tester.tap(find.text('Tambah User'));
      await tester.pumpAndSettle();
      expect(find.text('Tambah Pengguna Baru'), findsOneWidget);

      // Submit empty form -> blocked client-side (0 API calls)
      await tester.ensureVisible(find.text('Tambahkan User'));
      await tester.tap(find.text('Tambahkan User'));
      await tester.pump();
      expect(postCalls, 0);
      expect(find.text('Nama minimal 2 karakter.'), findsOneWidget);

      // Fill valid form
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Nama lengkap'),
        'Siti Siswa',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'siti@vbat.test',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Kata sandi'),
        'Secret1234',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Konfirmasi kata sandi'),
        'Secret1234',
      );

      await tester.ensureVisible(find.text('Tambahkan User'));
      await tester.tap(find.text('Tambahkan User'));
      await tester.pumpAndSettle();

      expect(postCalls, 1);
      expect(lastPayload?['email'], 'siti@vbat.test');
      expect(lastPayload?['role'], 'student');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CreateThreadPage enforces https:// external URL and publishes one-way info',
    (WidgetTester tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);

      int publishCalls = 0;
      Map<String, dynamic>? publishedPayload;
      final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
      dio.httpClientAdapter = FixtureAdapter((options) async {
        if (options.method == 'POST' && options.path.endsWith('/admin/info')) {
          publishCalls++;
          publishedPayload = Map<String, dynamic>.from(options.data as Map);
          return jsonBody({
            'success': true,
            'data': {
              'id': 11,
              'slug': 'live-youtube-skema',
              'title': publishedPayload!['title'],
              'category': publishedPayload!['category'],
              'body': publishedPayload!['body'],
              'external_url': publishedPayload!['external_url'],
            },
          }, 201);
        }
        return jsonBody({'message': 'Not found'}, 404);
      });

      final repo = InfoRepository(api: ApiClient(dio: dio));
      await tester.pumpWidget(_wrapApp(CreateThreadPage(repository: repo)));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Judul informasi'),
        'Live YouTube Skema',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Isi informasi'),
        'Ikuti sesi bedah skema langsung di channel YouTube resmi VBAT Ponsel.',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'URL Tautan (https://...)'),
        'http://insecure.example.com',
      );

      await tester.tap(find.text('Publikasikan'));
      await tester.pump();
      expect(publishCalls, 0);
      expect(
        find.text('Tautan wajib menggunakan URL https:// yang valid.'),
        findsOneWidget,
      );

      // Fix URL to https://
      await tester.enterText(
        find.widgetWithText(TextFormField, 'URL Tautan (https://...)'),
        'https://youtube.com/watch?v=vbat999',
      );
      await tester.tap(find.text('Publikasikan'));
      await tester.pumpAndSettle();

      expect(publishCalls, 1);
      expect(
        publishedPayload?['external_url'],
        'https://youtube.com/watch?v=vbat999',
      );
      expect(tester.takeException(), isNull);
    },
  );
}
