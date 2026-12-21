import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/assignment_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_syllabus_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_results_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/quiz_page.dart';
import 'package:vbat_ponsel/features/forum/presentation/pages/forum_detail_page.dart';
import 'package:vbat_ponsel/features/notifikasi/presentation/pages/notification_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  var userRows = <Map<String, dynamic>>[];
  var broadcastRows = <Map<String, dynamic>>[];

  FutureOr<ResponseBody> server(RequestOptions options) =>
      switch (options.path) {
        '/user/notifications' => jsonBody({'success': true, 'data': userRows}),
        '/notifications' => jsonBody({'success': true, 'data': broadcastRows}),
        _ => jsonBody({'success': true}),
      };

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    userRows = [];
    broadcastRows = [];
    adapter = FixtureAdapter(server);
    PushNotificationService.clearAllForTesting();
    PushNotificationService.dioOverride = Dio(
      BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'),
    )..httpClientAdapter = adapter;
    SessionManager.currentToken = 'token';
    SessionManager.isLoggedIn.value = true;
  });

  tearDown(() {
    PushNotificationService.dioOverride = null;
    PushNotificationService.clearAllForTesting();
    SessionManager.currentToken = null;
    SessionManager.isLoggedIn.value = false;
  });

  Map<String, dynamic> userRow(int id, String? link, {String type = 'info'}) =>
      {
        'id': id,
        'type': type,
        'title': 'Pribadi $id',
        'body': 'Isi',
        'deep_link': link,
        'is_read': false,
        'read_at': null,
        'created_at': '2026-12-20T08:00:00Z',
      };

  Map<String, dynamic> broadcastRow(int id, String? target) => {
    'id': '$id',
    'title': 'Umum $id',
    'body': 'Isi',
    'target_url': target,
    'sent_at': '2026-12-21T08:00:00Z',
  };

  Iterable<String> posts() => adapter.requests
      .where((r) => r.method == 'POST')
      .map((r) => r.path);

  group('links open the matching page', () {
    Future<void> open(WidgetTester tester, String location) async {
      SessionManager.isLoggedIn.value = false;
      AppRouter.router.go(location);
      await tester.pumpWidget(
        MaterialApp.router(routerConfig: AppRouter.router),
      );
      for (var i = 0; i < 4; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    testWidgets('assignment, quiz, results, syllabus and info carry their ids', (
      tester,
    ) async {
      await open(tester, '/assignment?id=8&courseId=4');
      final assignment = tester.widget<AssignmentPage>(
        find.byType(AssignmentPage),
      );
      expect((assignment.assignmentId, assignment.courseId), (8, 4));

      await open(tester, '/quiz?id=7');
      expect(tester.widget<QuizPage>(find.byType(QuizPage)).quizId, 7);

      await open(tester, '/learning-results?courseId=4&quizId=7');
      expect(
        tester
            .widget<LearningResultsPage>(find.byType(LearningResultsPage))
            .courseId,
        4,
      );

      for (final link in ['/course-syllabus?courseId=4', '/course-syllabus?id=4']) {
        await open(tester, link);
        expect(
          tester
              .widget<CourseSyllabusPage>(find.byType(CourseSyllabusPage))
              .courseId,
          4,
        );
      }

      await open(tester, '/info/magang-1');
      expect(
        tester.widget<ForumDetailPage>(find.byType(ForumDetailPage)).slug,
        'magang-1',
      );
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a quiz link without an id says so', (tester) async {
      await open(tester, '/quiz');
      expect(find.text('Kuis tidak ditemukan'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  test('a personal and a broadcast item with the same number both show', () async {
    userRows = [userRow(5, null)];
    broadcastRows = [broadcastRow(5, null)];
    await PushNotificationService.fetchNotificationsFromBackend();
    expect(PushNotificationService.notifications.map((n) => n.id).toSet(), {
      'user:5',
      'broadcast:5',
    });
  });

  test('reading a personal item is sent to the server, a broadcast is not', () async {
    userRows = [userRow(5, null)];
    broadcastRows = [broadcastRow(5, null)];
    await PushNotificationService.fetchNotificationsFromBackend();

    await PushNotificationService.markAsRead('broadcast:5');
    await pumpEventQueue();
    expect(posts(), isEmpty);
    expect(PushNotificationService.unreadCount, 1);

    await PushNotificationService.markAsRead('user:5');
    await pumpEventQueue();
    expect(posts(), ['/user/notifications/5/read']);
    expect(PushNotificationService.unreadCount, 0);
  });

  test('mark all as read is sent once', () async {
    userRows = [userRow(5, null), userRow(6, null)];
    await PushNotificationService.fetchNotificationsFromBackend();
    await PushNotificationService.markAllAsRead();
    await pumpEventQueue();
    expect(posts(), ['/user/notifications/read-all']);
  });

  test('an item read on another device becomes read here', () async {
    userRows = [userRow(5, null)];
    await PushNotificationService.fetchNotificationsFromBackend();
    userRows = [userRow(5, null)..['is_read'] = true];
    await PushNotificationService.fetchNotificationsFromBackend();
    expect(PushNotificationService.unreadCount, 0);
  });

  test('personal items disappear with the account, late ones included', () async {
    userRows = [userRow(5, '/info/magang-1')];
    broadcastRows = [broadcastRow(5, null)];
    await PushNotificationService.fetchNotificationsFromBackend();
    PushNotificationService.clearMemory();
    expect(PushNotificationService.notifications.map((n) => n.id), [
      'broadcast:5',
    ]);

    final reply = Completer<ResponseBody>();
    adapter.respond = (options) => options.path == '/user/notifications'
        ? reply.future
        : server(options);
    final loading = PushNotificationService.fetchNotificationsFromBackend();
    await pumpEventQueue();
    SessionManager.dioFactoryOverride = (options) =>
        Dio(options)..httpClientAdapter = adapter;
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    reply.complete(jsonBody({'success': true, 'data': userRows}));
    await loading;
    expect(
      PushNotificationService.notifications.where((n) => n.id == 'user:5'),
      isEmpty,
    );
  });

  test('guest broadcasts go when a user signs in', () async {
    SessionManager.isLoggedIn.value = false;
    SessionManager.currentToken = null;
    broadcastRows = [broadcastRow(5, null)];
    await PushNotificationService.initialize();
    expect(PushNotificationService.notifications.map((n) => n.id), [
      'broadcast:5',
    ]);
    SessionManager.currentToken = 'token';
    SessionManager.isLoggedIn.value = true;
    expect(PushNotificationService.notifications, isEmpty);
  });

  testWidgets('each category lands under its own tab', (tester) async {
    const categories = {
      'transaksi': 'Transaksi',
      'pengingat_belajar': 'Pengingat Belajar',
      'forum': 'Informasi',
      'promo': 'Promo',
    };
    var id = 0;
    userRows = [
      for (final category in [...categories.keys, 'sistem'])
        userRow(++id, null)
          ..['title'] = 'Item $category'
          ..['category'] = category,
    ];
    await tester.pumpWidget(const MaterialApp(home: NotificationPage()));
    await tester.pumpAndSettle();
    for (final MapEntry(key: category, value: tab) in categories.entries) {
      await tester.tap(find.text(tab).first);
      await tester.pumpAndSettle();
      expect(find.textContaining('Item '), findsOneWidget, reason: tab);
      expect(find.text('Item $category'), findsOneWidget, reason: tab);
    }
    await tester.tap(find.text('Semua').first);
    await tester.pumpAndSettle();
    expect(find.text('Item sistem'), findsOneWidget);
  });

  group('tapping', () {
    late GoRouter router;
    final launched = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');

    setUp(() {
      launched.clear();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            launched.add(call.method);
            return true;
          });
    });
    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null),
    );

    Future<void> openInbox(WidgetTester tester) async {
      Widget page(GoRouterState state) => Text('di ${state.uri}');
      router = GoRouter(
        initialLocation: '/notification',
        routes: [
          GoRoute(
            path: '/notification',
            builder: (_, _) => const NotificationPage(),
          ),
          for (final path in [
            '/assignment',
            '/quiz',
            '/learning-results',
            '/info/:slug',
            '/main',
            '/subscription',
          ])
            GoRoute(path: path, builder: (_, state) => page(state)),
        ],
      );
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
    }

    testWidgets('an info link opens the info page, without the class check', (
      tester,
    ) async {
      userRows = [userRow(5, '/info/magang-1')];
      await openInbox(tester);
      await tester.tap(find.text('Pribadi 5'));
      await tester.pumpAndSettle();
      expect(find.text('di /info/magang-1'), findsOneWidget);
      expect(posts(), ['/user/notifications/5/read']);
    });

    testWidgets('payment, streak and info messages open their pages', (
      tester,
    ) async {
      final links = {
        'payment_settled': '/subscription',
        'access_expiring': '/subscription',
        'streak_reminder': '/main',
        'info_published': '/info/magang-1',
      };
      var id = 0;
      for (final MapEntry(key: type, value: link) in links.entries) {
        userRows = [userRow(++id, link, type: type)];
        SessionManager.currentTabIndex.value = 3;
        await openInbox(tester);
        await tester.tap(find.text('Pribadi $id'));
        await tester.pumpAndSettle();
        expect(find.text('di $link'), findsOneWidget, reason: type);
        if (link == '/main') {
          expect(SessionManager.currentTabIndex.value, 0);
        }
        PushNotificationService.clearAllForTesting();
      }
      expect(posts(), isNot(contains('/lms/notifications/resolve-deep-link')));
    });

    testWidgets('a class link opens what the server confirms', (tester) async {
      userRows = [
        userRow(
          5,
          '/assignment?id=8&courseId=999',
          type: 'assignment_returned',
        ),
      ];
      adapter.respond = (options) =>
          options.path == '/lms/notifications/resolve-deep-link'
          ? jsonBody({
              'success': true,
              'data': {
                'allowed': true,
                'route': '/assignment',
                'target_id': 8,
                'course_id': 4,
                'deep_link': '/assignment?id=8&courseId=4',
              },
            })
          : server(options);
      await openInbox(tester);
      await tester.tap(find.text('Pribadi 5'));
      await tester.pumpAndSettle();
      expect(find.text('di /assignment?id=8&courseId=4'), findsOneWidget);
    });

    testWidgets('a class link in a broadcast is checked too, and can be refused', (
      tester,
    ) async {
      broadcastRows = [broadcastRow(5, '/quiz?id=7')];
      adapter.respond = (options) =>
          options.path == '/lms/notifications/resolve-deep-link'
          ? jsonBody({'message': 'Hak akses telah berakhir.'}, 403)
          : server(options);
      await openInbox(tester);
      await tester.tap(find.text('Umum 5'));
      await tester.pumpAndSettle();
      expect(find.text('Hak akses telah berakhir.'), findsOneWidget);
      expect(find.textContaining('di /quiz'), findsNothing);
    });

    testWidgets('without a target nothing opens, also with the old server', (
      tester,
    ) async {
      userRows = [userRow(1, null), userRow(2, null, type: 'quiz_grade_revised')];
      broadcastRows = [
        broadcastRow(3, null),
        // What the server sent for "no target" before it returned null.
        broadcastRow(4, 'https://shopee.co.id'),
      ];
      await openInbox(tester);
      for (final title in ['Pribadi 1', 'Pribadi 2', 'Umum 3', 'Umum 4']) {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
        expect(find.byType(NotificationPage), findsOneWidget, reason: title);
        expect(find.byType(SnackBar), findsNothing, reason: title);
      }
      expect(launched, isEmpty);
      expect(posts(), isNot(contains('/lms/notifications/resolve-deep-link')));
    });

    testWidgets('the default "/shop" broadcast opens the shop tab', (
      tester,
    ) async {
      broadcastRows = [broadcastRow(5, '/shop')];
      await openInbox(tester);
      await tester.tap(find.text('Umum 5'));
      await tester.pumpAndSettle();
      expect(find.text('di /main'), findsOneWidget);
      expect(SessionManager.currentTabIndex.value, 1);
      SessionManager.currentTabIndex.value = 0;
    });

    testWidgets('an unknown path stays in the inbox', (tester) async {
      broadcastRows = [broadcastRow(5, '/tidak-ada')];
      await openInbox(tester);
      await tester.tap(find.text('Umum 5'));
      await tester.pumpAndSettle();
      expect(find.byType(NotificationPage), findsOneWidget);
    });
  });
}
