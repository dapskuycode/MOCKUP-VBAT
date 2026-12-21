import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_page.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/presentation/bloc/course_cubit.dart';
import 'package:vbat_ponsel/features/belajar/presentation/bloc/course_state.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_page.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/course_syllabus_page.dart';import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

Map<String, dynamic> courseJson({int id = 1, String state = 'accessible'}) => {
  'id': id,
  'title': 'Fixture B05: kelas $id',
  'description': 'Data uji kelas dari server',
  'type': 'android',
  'revision': 2,
  'cover_url': null,
  'module_count': 1,
  'material_count': 1,
  'access': {
    'has_access': state == 'accessible',
    'state': state,
    'reason': state,
    'expires_at': null,
  },
  'progress': {'available': false, 'percent': null},
};
Map<String, dynamic> pageJson(
  List<dynamic> courses, {
  String scope = 'mine',
  int page = 1,
  int lastPage = 1,
}) => {
  'success': true,
  'data': courses,
  'meta': {'scope': scope, 'current_page': page, 'last_page': lastPage},
};
Map<String, dynamic> syllabusJson({
  String state = 'accessible',
  int parent = 10,
}) => {
  'success': true,
  'data': {
    'course': courseJson(state: state),
    'modules': [
      {
        'id': 10,
        'title': 'Modul pengukuran',
        'description': 'Modul fixture',
        'activities': [
          {
            'kind': 'material',
            'id': 7,
            'course_id': 1,
            'module_id': parent,
            'title': 'Video pengukuran',
            'material_type': 'youtube_video',
            'can_open': true,
            'reason': state,
            'is_required': true,
          },
          {
            'kind': 'quiz',
            'id': 7,
            'course_id': 1,
            'module_id': 10,
            'material_id': 7,
            'title': 'Kuis pengukuran',
            'can_open': false,
            'reason': 'quiz_attempt_unavailable',
          },
        ],
      },
    ],
    'next_unit': null,
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  late CourseRepositoryImpl repository;
  final cubits = <CourseCubit>[];
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.system;
    final sessionAdapter = FixtureAdapter(
      (r) => jsonBody(
        r.path == '/auth/me'
            ? profile(7)
            : {
                'success': true,
                'data': {
                  'server_time': DateTime.now().toIso8601String(),
                  'access': {},
                },
              },
      ),
    );
    SessionManager.dioFactoryOverride = (options) =>
        Dio(options)..httpClientAdapter = sessionAdapter;
    await SessionManager.saveSession(
      token: 'fixture-token',
      name: '',
      email: '',
    );
    adapter = FixtureAdapter((r) => jsonBody(pageJson([])));
    repository = CourseRepositoryImpl(
      apiClient: ApiClient(dio: Dio()..httpClientAdapter = adapter),
    );
  });
  tearDown(() async {
    for (final cubit in cubits) {
      await cubit.close();
    }
    cubits.clear();
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
    ThemeManager.themeModeNotifier.value = ThemeMode.system;
  });

  test('empty stays empty and requests use authenticated ApiClient', () async {
    final result = await repository.getCourses();
    expect(result.isRight(), isTrue);
    result.fold(
      (_) => fail('Expected success'),
      (page) => expect(page.courses, isEmpty),
    );
    expect(adapter.requests.single.path, '/lms/courses');
    expect(adapter.requests.single.queryParameters, {
      'scope': 'mine',
      'page': 1,
      'per_page': 20,
    });
    expect(
      adapter.requests.single.headers['Authorization'],
      'Bearer fixture-token',
    );
    expect(adapter.requests.single.headers['Accept'], 'application/json');
  });

  test(
    'malformed IDs and inconsistent access never become demo courses',
    () async {
      final malformed = courseJson()..['id'] = 'c1';
      adapter.respond = (_) => jsonBody(pageJson([malformed]));
      expect((await repository.getCourses()).isLeft(), isTrue);
      final forged = courseJson(state: 'expired');
      (forged['access'] as Map)['has_access'] = true;
      adapter.respond = (_) => jsonBody(pageJson([forged]));
      expect((await repository.getCourses()).isLeft(), isTrue);
    },
  );

  test(
    'syllabus preserves kind and actual IDs and rejects another parent',
    () async {
      adapter.respond = (_) => jsonBody(syllabusJson());
      final result = await repository.getSyllabus(1);
      result.fold((_) => fail('Expected syllabus'), (syllabus) {
        expect(syllabus.modules.single.id, 10);
        expect(
          syllabus.modules.single.activities.map((a) => '${a.kind}:${a.id}'),
          ['material:7', 'quiz:7'],
        );
        expect(syllabus.modules.single.activities.last.canOpen, isFalse);
      });
      adapter.respond = (_) => jsonBody(syllabusJson(parent: 11));
      expect((await repository.getSyllabus(1)).isLeft(), isTrue);
    },
  );

  test(
    'expired course cannot open a material even if activity flag says true',
    () async {
      adapter.respond = (_) => jsonBody(syllabusJson(state: 'expired'));
      final result = await repository.getSyllabus(1);
      result.fold((_) => fail('Expected locked syllabus'), (syllabus) {
        expect(syllabus.course.access.state, 'expired');
        expect(syllabus.modules.single.activities.first.canOpen, isFalse);
        expect(syllabus.course.progressPercent, isNull);
      });
    },
  );

  test('late response after logout cannot restore a course list', () async {
    final pending = Completer<ResponseBody>();
    adapter.respond = (_) => pending.future;
    final cubit = CourseCubit(repository: repository);
    cubits.add(cubit);
    final request = cubit.fetchCourses();
    await Future<void>.delayed(Duration.zero);
    await SessionManager.logout(revoke: false);
    pending.complete(jsonBody(pageJson([courseJson()])));
    await request;
    expect(cubit.state, isA<CourseSignedOut>());
  });

  test('newer scope wins and pages are requested explicitly', () async {
    final older = Completer<ResponseBody>();
    adapter.respond = (r) => r.queryParameters['scope'] == 'mine'
        ? older.future
        : jsonBody(
            pageJson(
              [courseJson(id: 2)],
              scope: 'catalog',
              page: 2,
              lastPage: 3,
            ),
          );
    final cubit = CourseCubit(repository: repository);
    cubits.add(cubit);
    final request = cubit.fetchCourses();
    await Future<void>.delayed(Duration.zero);
    await cubit.fetchCourses(scope: 'catalog', page: 2);
    older.complete(jsonBody(pageJson([courseJson()])));
    await request;
    final state = cubit.state as CourseLoaded;
    expect(state.result.scope, 'catalog');
    expect(state.result.page, 2);
    expect(state.result.courses.single.id, 2);
  });

  test(
    '401 clears the old session and never substitutes local content',
    () async {
      adapter.respond = (_) => jsonBody({'message': 'Unauthorized'}, 401);
      final cubit = CourseCubit(repository: repository);
      cubits.add(cubit);
      await cubit.fetchCourses();
      expect(cubit.state, isA<CourseSignedOut>());
      expect(SessionManager.currentToken, isNull);
    },
  );

  test('a response from before switching accounts is discarded', () async {
    final pending = Completer<ResponseBody>();
    adapter.respond = (_) => pending.future;
    final request = repository.getCourses();
    await Future<void>.delayed(Duration.zero);
    final other = FixtureAdapter(
      (r) => jsonBody(
        r.path == '/auth/me'
            ? profile(8)
            : {
                'success': true,
                'data': {
                  'server_time': DateTime.now().toIso8601String(),
                  'access': {},
                },
              },
      ),
    );
    SessionManager.dioFactoryOverride = (options) =>
        Dio(options)..httpClientAdapter = other;
    await SessionManager.saveSession(token: 'other-token', name: '', email: '');
    expect(SessionManager.userId, 8);
    pending.complete(jsonBody(pageJson([courseJson()])));
    expect((await request).isLeft(), isTrue);
  });

  testWidgets('a link with only a material id opens that kind of material', (
    tester,
  ) async {
    final syllabus = syllabusJson();
    final material = syllabus['data']['modules'][0]['activities'][0] as Map;
    material['material_type'] = 'pdf_document';
    adapter.respond = (_) => jsonBody(syllabus);
    Widget page(int id) => MaterialApp(
      home: CourseSyllabusPage(
        key: ValueKey(id),
        courseId: 1,
        materialId: id,
        repository: repository,
      ),
    );
    await tester.pumpWidget(page(7));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(EbookPage), findsOneWidget);

    await tester.pumpWidget(page(99));
    await tester.pumpAndSettle();
    expect(find.textContaining('Materi tidak tersedia'), findsOneWidget);

    AppRouter.router.go('/courses/1?materialId=7');
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: AppRouter.router),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester
          .widget<CourseSyllabusPage>(find.byType(CourseSyllabusPage))
          .materialId,
      7,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a class of an unconfirmed alumnus says what it waits for', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(393, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final syllabus = syllabusJson(state: 'locked_entitlement');
    final access = syllabus['data']['course']['access'] as Map;
    access['reason'] = 'email_unverified';
    adapter.respond = (_) => jsonBody(syllabus);
    await tester.pumpWidget(
      MaterialApp(home: CourseSyllabusPage(courseId: 1, repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Akun alumni Anda menunggu konfirmasi admin'),
      findsOneWidget,
    );
    expect(find.text('Hubungi admin'), findsOneWidget);
  });

  testWidgets('empty, catalog, error and retry are distinct visible states', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: LearningPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Belum ada kelas pada akun ini'),
      findsOneWidget,
    );
    adapter.respond = (_) =>
        jsonBody(pageJson([courseJson()], scope: 'catalog'));
    await tester.tap(find.text('Jelajahi'));
    await tester.pumpAndSettle();
    expect(find.text('Fixture B05: kelas 1'), findsOneWidget);
    adapter.respond = (_) => jsonBody({'message': 'Unavailable'}, 503);
    await tester.tap(find.text('Kelas Saya'));
    await tester.pumpAndSettle();
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.text('Fixture B05: kelas 1'), findsNothing);
    adapter.respond = (_) => jsonBody(pageJson([]));
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Belum ada kelas pada akun ini'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('missing course ID shows an error without guessing a category', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: CourseSyllabusPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Tautan kelas belum memiliki ID'),
      findsOneWidget,
    );
    expect(adapter.requests, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('locked syllabus never enables video or quiz navigation', (
    tester,
  ) async {
    adapter.respond = (_) => jsonBody(syllabusJson(state: 'revoked'));
    await tester.pumpWidget(
      MaterialApp(
        home: CourseSyllabusPage(
          courseId: 1,
          moduleId: 10,
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Akses dicabut'), findsWidgets);
    final row = find.ancestor(
      of: find.text('Video pengukuran'),
      matching: find.byType(ListTile),
    );
    expect(tester.widget<ListTile>(row).onTap, isNull);
    expect(
      find.textContaining('Progres terverifikasi belum tersedia'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  Map<String, dynamic> textAndLinkSyllabus() {
    final json = syllabusJson();
    (((json['data'] as Map)['modules'] as List).single as Map)['activities'] = [
      for (final (id, type, title, required) in [
        (8, 'text_content', 'Bacaan teks', true),
        (9, 'external_link', 'Tautan referensi', false),
      ])
        {
          'kind': 'material',
          'id': id,
          'course_id': 1,
          'module_id': 10,
          'title': title,
          'material_type': type,
          'can_open': true,
          'reason': 'accessible',
          'is_required': required,
        },
    ];
    return json;
  }

  test('text_and_link_materials_are_openable', () async {
    adapter.respond = (_) => jsonBody(textAndLinkSyllabus());
    final result = await repository.getSyllabus(1);
    result.fold(
      (_) => fail('Expected syllabus'),
      (s) => expect(s.modules.single.activities.map((a) => a.canOpen), [
        true,
        true,
      ]),
    );
  });

  testWidgets('text and link tiles are tappable with their labels', (
    tester,
  ) async {
    adapter.respond = (_) => jsonBody(textAndLinkSyllabus());
    await tester.pumpWidget(
      MaterialApp(
        home: CourseSyllabusPage(
          courseId: 1,
          moduleId: 10,
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final title in ['Bacaan teks', 'Tautan referensi']) {
      final row = find.ancestor(
        of: find.text(title),
        matching: find.byType(ListTile),
      );
      expect(tester.widget<ListTile>(row).onTap, isNotNull);
    }
    expect(find.text('Bacaan teks · wajib'), findsOneWidget);
    expect(find.text('Tautan eksternal · opsional'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('class list paginates without filling missing results', (
    tester,
  ) async {
    adapter.respond = (r) {
      final page = r.queryParameters['page'] as int;
      return jsonBody(
        pageJson([courseJson(id: page)], page: page, lastPage: 2),
      );
    };
    await tester.pumpWidget(
      MaterialApp(home: LearningPage(repository: repository)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(find.text('Fixture B05: kelas 2'), findsOneWidget);
    expect(find.text('Fixture B05: kelas 1'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'list and syllabus reflow across themes and large text; save fixture renders',
    (tester) async {
      final config = File('.dart_tool/package_config.json');
      final packages =
          jsonDecode(config.readAsStringSync())['packages'] as List;
      final root = Uri.parse(
        packages.singleWhere((p) => p['name'] == 'flutter')['rootUri']
            as String,
      );
      final font = File.fromUri(
        Uri.parse('${config.absolute.uri.resolveUri(root)}/').resolve(
          '../../bin/cache/artifacts/material_fonts/Roboto-Regular.ttf',
        ),
      );
      if (font.existsSync()) {
        final loader = FontLoader('Roboto')
          ..addFont(Future.value(ByteData.sublistView(font.readAsBytesSync())));
        await loader.load();
      }
      final iconFont = File.fromUri(
        Uri.parse('${config.absolute.uri.resolveUri(root)}/').resolve(
          '../../bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        ),
      );
      if (iconFont.existsSync()) {
        final loader = FontLoader('MaterialIcons')
          ..addFont(
            Future.value(ByteData.sublistView(iconFont.readAsBytesSync())),
          );
        await loader.load();
      }
      final capture = GlobalKey();
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final output = Directory('docs/lms/screenshots')
        ..createSync(recursive: true);
      for (final dark in [false, true]) {
        ThemeManager.themeModeNotifier.value = dark
            ? ThemeMode.dark
            : ThemeMode.light;
        for (final width in [390.0, 820.0]) {
          tester.view.physicalSize = Size(width, 1000);
          adapter.respond = (_) =>
              jsonBody(pageJson([courseJson(state: 'expired')]));
          await tester.pumpWidget(
            RepaintBoundary(
              key: capture,
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: ThemeData(
                  fontFamily: 'Roboto',
                  brightness: dark ? Brightness.dark : Brightness.light,
                  colorSchemeSeed: const Color(0xFF1B4F9B),
                ),
                home: LearningPage(key: UniqueKey(), repository: repository),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          if (width == 390) {
            await tester.runAsync(() async {
              final boundary =
                  capture.currentContext!.findRenderObject()
                      as RenderRepaintBoundary;
              final image = await boundary.toImage();
              final bytes = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              File(
                '${output.path}/B05-courses-${dark ? 'dark' : 'light'}.png',
              ).writeAsBytesSync(bytes!.buffer.asUint8List());
              image.dispose();
            });
          }
          adapter.respond = (_) => jsonBody(syllabusJson(state: 'expired'));
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(
                fontFamily: 'Roboto',
                brightness: dark ? Brightness.dark : Brightness.light,
              ),
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(2)),
                child: child!,
              ),
              home: CourseSyllabusPage(
                key: UniqueKey(),
                courseId: 1,
                moduleId: 10,
                repository: repository,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
