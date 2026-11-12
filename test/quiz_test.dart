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
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/quiz_repository.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/presentation/bloc/quiz_controller.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/quiz_page.dart';
import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;
import 'student_courses_test.dart' show syllabusJson;

Map<String, dynamic> attemptJson({
  int version = 0,
  String status = 'active',
  Map<String, dynamic> answers = const {},
  int? score,
  String? deadline,
  List<int> flagged = const [],
}) => {
  'id': 31,
  'quiz_id': 7,
  'title': 'Fixture B07: pengukuran tegangan',
  'status': status,
  'version': version,
  'server_time': '2026-11-10T10:00:00Z',
  'deadline_at': deadline,
  'passing_score': 70,
  'grading_policy': 'highest',
  'max_attempts': 0,
  'time_limit_minutes': deadline == null ? null : 1,
  'answers': answers,
  'flagged_question_ids': flagged,
  'score': score,
  'passed': score != null && score >= 70,
  'questions': [
    {
      'id': 101,
      'question_text':
          'Pilih prosedur sebelum mengukur tegangan pada papan ponsel.',
      'options': [
        {'label': 'Periksa mode dan rentang multimeter', 'value': 'a'},
        {'label': 'Hubungkan probe tanpa memeriksa mode', 'value': 'b'},
      ],
      'points': 1,
    },
  ],
};
Map<String, dynamic> overviewJson({Map<String, dynamic>? attempt}) => {
  'quiz': {
    'id': 7,
    'title': 'Fixture B07: pengukuran tegangan',
    'passing_score': 70,
    'max_attempts': 0,
    'time_limit_minutes': null,
    'grading_policy': 'highest',
  },
  'remaining_attempts': null,
  'best_score': null,
  'passed': false,
  'can_start': true,
  'attempt': attempt,
};
ResponseBody quizResponse(Object data) =>
    jsonBody({'success': true, 'data': data});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  late QuizRepository repository;
  final controllers = <QuizController>[];
  QuizController controller() {
    final result = QuizController(repository, 7);
    controllers.add(result);
    return result;
  }

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final auth = FixtureAdapter(
      (r) => jsonBody(
        r.path == '/auth/me' ? profile(1) : {'success': true, 'data': {}},
      ),
    );
    SessionManager.dioFactoryOverride = (o) => Dio(o)..httpClientAdapter = auth;
    await SessionManager.saveSession(
      token: 'fixture-token',
      name: '',
      email: '',
    );
    adapter = FixtureAdapter(
      (r) => quizResponse(
        r.path.endsWith('/attempts') ? attemptJson() : overviewJson(),
      ),
    );
    repository = QuizRepository(
      ApiClient(dio: Dio()..httpClientAdapter = adapter),
    );
  });
  tearDown(() async {
    for (final c in controllers) {
      c.dispose();
    }
    controllers.clear();
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });

  test(
    'typed text answers persist and pending review never exposes provisional score',
    () async {
      final active = attemptJson();
      final question = (active['questions'] as List).single as Map;
      question['question_type'] = 'case_study';
      question['options'] = [];
      adapter.respond = (r) =>
          quizResponse(r.path.endsWith('/attempts') ? active : overviewJson());
      final c = controller();
      await c.load();
      await c.start();
      c.choose(101, 'Pengukuran jalur VBAT');
      expect(c.selected[101], 'Pengukuran jalur VBAT');
      final saved = {
        ...active,
        'version': 1,
        'answers': {'101': 'Pengukuran jalur VBAT'},
      };
      adapter.respond = (_) => quizResponse(saved);
      await c.flush();
      expect((adapter.requests.last.data as Map)['answers'], [
        {'question_id': 101, 'value': 'Pengukuran jalur VBAT'},
      ]);
      final pending = {
        ...saved,
        'version': 2,
        'status': 'submitted',
        'grade_status': 'pending_review',
        'score': null,
        'passed': false,
        'feedback': [],
      };
      adapter.respond = (_) => quizResponse(pending);
      await c.submit();
      expect(c.attempt!.gradeStatus, 'pending_review');
      expect(c.attempt!.score, null);
      adapter.respond = (_) => quizResponse({...pending, 'score': 85});
      await expectLater(repository.read(7, 31), throwsA(isA<QuizFailure>()));
    },
  );

  test('start and resume use real IDs and authenticated ApiClient', () async {
    final c = controller();
    await c.load();
    await c.start();
    expect(c.attempt!.id, 31);
    expect(c.attempt!.score, null);
    expect(c.attempt!.deadline, null);
    expect(adapter.requests.last.path, '/lms/quizzes/7/attempts');
    expect(
      adapter.requests.last.headers['Authorization'],
      'Bearer fixture-token',
    );
    expect((adapter.requests.last.data as Map).keys, ['request_id']);
    adapter.respond = (_) => quizResponse(
      overviewJson(attempt: attemptJson(version: 2, answers: {'101': 'b'})),
    );
    await c.load();
    expect(c.selected[101], 'b');
    expect(c.attempt!.version, 2);
  });

  test('review flags are saved and restored with server answers', () async {
    final c = controller();
    await c.load();
    await c.start();
    c.toggleFlag(101);
    expect(c.dirty, true);
    adapter.respond = (_) =>
        quizResponse(attemptJson(version: 1, flagged: [101]));
    await c.flush();
    expect((adapter.requests.last.data as Map)['flagged_question_ids'], [101]);
    expect(c.dirty, false);
    adapter.respond = (_) => quizResponse(
      overviewJson(attempt: attemptJson(version: 1, flagged: [101])),
    );
    await c.load();
    expect(c.flagged, {101});
  });

  test(
    'lost save acknowledgement retains same event/version and never claims saved',
    () async {
      final c = controller();
      await c.load();
      await c.start();
      c.choose(101, 'a');
      adapter.respond = (_) => jsonBody({'success': false}, 503);
      await c.flush();
      final pending = Map.from(adapter.requests.last.data as Map);
      expect(c.dirty, true);
      expect(c.canAnswer, false);
      expect(c.attempt!.score, null);
      adapter.respond = (_) =>
          quizResponse(attemptJson(version: 1, answers: {'101': 'a'}));
      await c.retry();
      expect(adapter.requests.last.data, pending);
      expect(c.dirty, false);
      expect(c.hasPending, false);
      expect(c.canAnswer, true);
    },
  );

  test(
    'answer changed during an in-flight save is drained after its acknowledgement',
    () async {
      final c = controller();
      await c.load();
      await c.start();
      c.choose(101, 'a');
      final entered = Completer<void>();
      final gate = Completer<ResponseBody>();
      var requests = 0;
      adapter.respond = (_) {
        requests++;
        if (requests == 1) {
          entered.complete();
          return gate.future;
        }
        return quizResponse(attemptJson(version: 2, answers: {'101': 'b'}));
      };
      final saving = c.flush();
      await entered.future;
      c.choose(101, 'b');
      gate.complete(
        quizResponse(attemptJson(version: 1, answers: {'101': 'a'})),
      );
      await saving;
      expect(requests, 2);
      expect(c.selected[101], 'b');
      expect(c.attempt!.answers[101], 'b');
      expect(c.dirty, false);
    },
  );

  test(
    'submit flushes the answer first and retries the identical submission',
    () async {
      final c = controller();
      await c.load();
      await c.start();
      c.choose(101, 'a');
      adapter.respond = (r) => r.path.endsWith('/answers')
          ? quizResponse(attemptJson(version: 1, answers: {'101': 'a'}))
          : jsonBody({'success': false}, 503);
      await c.submit();
      final pending = Map.from(adapter.requests.last.data as Map);
      expect(adapter.requests[2].path, '/lms/attempts/31/answers');
      expect(adapter.requests[3].path, '/lms/attempts/31/submit');
      expect(c.attempt!.score, null);
      expect(c.canAnswer, false);
      adapter.respond = (_) => quizResponse(
        attemptJson(
          version: 2,
          status: 'submitted',
          score: 100,
          answers: {'101': 'a'},
        ),
      );
      await c.retry();
      expect(adapter.requests.last.data, pending);
      expect(c.attempt!.passed, true);
      expect(c.attempt!.active, false);
      expect(c.overview, null);
    },
  );

  test(
    'server deadline finalization discards local-only answer without awarding local points',
    () async {
      adapter.respond = (_) => quizResponse(
        overviewJson(attempt: attemptJson(deadline: '2026-11-10T10:00:10Z')),
      );
      final c = controller();
      await c.load();
      c.choose(101, 'a');
      adapter.respond = (_) => quizResponse(
        attemptJson(
          version: 1,
          status: 'expired',
          score: 0,
          deadline: '2026-11-10T10:00:10Z',
        ),
      );
      await c.flush();
      expect(c.attempt!.status, 'expired');
      expect(c.attempt!.score, 0);
      expect(c.selected, isEmpty);
      expect(c.canAnswer, false);
    },
  );

  test(
    'malformed/foreign or concurrently advanced acknowledgement cannot grant completion',
    () async {
      final c = controller();
      await c.load();
      await c.start();
      c.choose(101, 'a');
      adapter.respond = (_) =>
          quizResponse(attemptJson(version: 4, answers: {'101': 'a'}));
      await c.flush();
      expect(c.failure!.retryable, false);
      expect(c.attempt!.version, 0);
      expect(c.dirty, true);
      final wrong = attemptJson()..['quiz_id'] = 999;
      adapter.respond = (_) => quizResponse(overviewJson(attempt: wrong));
      await c.load();
      expect(c.failure, isNotNull);
    },
  );

  test('logout drops delayed result and 401 clears verified session', () async {
    final c = controller();
    await c.load();
    await c.start();
    c.choose(101, 'a');
    final entered = Completer<void>();
    final gate = Completer<ResponseBody>();
    adapter.respond = (_) {
      entered.complete();
      return gate.future;
    };
    final saving = c.flush();
    await entered.future;
    await SessionManager.logout(revoke: false);
    gate.complete(
      quizResponse(attemptJson(version: 1, status: 'submitted', score: 100)),
    );
    await saving;
    expect(c.attempt, null);
    expect(c.selected, isEmpty);
    expect(c.current, false);
  });

  test(
    '401 clears session and quiz kind can open only under accessible course',
    () async {
      adapter.respond = (_) => jsonBody({'success': false}, 401);
      final c = controller();
      await c.load();
      expect(SessionManager.isLoggedIn.value, false);
      expect(c.attempt, null);
    },
  );

  test(
    'syllabus keeps quiz routing separate from colliding material ID',
    () async {
      final fixture = syllabusJson();
      final data = fixture['data'] as Map;
      final quiz =
          ((data['modules'] as List).single['activities'] as List).last as Map;
      quiz['can_open'] = true;
      quiz['reason'] = 'accessible';
      data['next_unit'] = {
        'kind': 'quiz',
        'id': 7,
        'course_id': 1,
        'module_id': 10,
      };
      adapter.respond = (_) => jsonBody(fixture);
      final courses = CourseRepositoryImpl(apiClient: repository.api);
      (await courses.getSyllabus(1)).fold((_) => fail('Expected syllabus'), (
        s,
      ) {
        expect(s.nextUnit!.kind, 'quiz');
        expect(s.nextUnit!.canOpen, true);
      });
      (data['course'] as Map)['access'] = {
        'has_access': false,
        'state': 'expired',
        'reason': 'expired',
        'expires_at': null,
      };
      (await courses.getSyllabus(1)).fold(
        (_) => fail('Expected locked syllabus'),
        (s) => expect(s.nextUnit!.canOpen, false),
      );
    },
  );

  testWidgets('legacy link cannot start a mock quiz', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: QuizPage()));
    expect(find.textContaining('ID yang valid'), findsOneWidget);
    expect(find.text('Mulai kuis'), findsNothing);
    expect(adapter.requests, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'student can start, select, recover save failure and submit server result',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(home: QuizPage(quizId: 7, repository: repository)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mulai kuis'));
      await tester.pumpAndSettle();
      adapter.respond = (_) => jsonBody({'success': false}, 503);
      await tester.tap(find.text('Periksa mode dan rentang multimeter'));
      await tester.pump();
      await tester.ensureVisible(find.text('Simpan sekarang'));
      await tester.tap(find.text('Simpan sekarang'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Ada jawaban belum tersimpan'),
        findsOneWidget,
      );
      expect(find.text('Kuis lulus'), findsNothing);
      adapter.respond = (_) =>
          quizResponse(attemptJson(version: 1, answers: {'101': 'a'}));
      await tester.ensureVisible(find.text('Coba sinkronkan lagi'));
      await tester.tap(find.text('Coba sinkronkan lagi'));
      await tester.pumpAndSettle();
      adapter.respond = (_) => quizResponse(
        attemptJson(
          version: 2,
          status: 'submitted',
          score: 100,
          answers: {'101': 'a'},
        ),
      );
      await tester.ensureVisible(find.text('Kumpulkan jawaban'));
      await tester.tap(find.text('Kumpulkan jawaban'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kumpulkan'));
      await tester.pumpAndSettle();
      expect(find.text('Kuis lulus'), findsOneWidget);
      expect(find.textContaining('Nilai: 100/100'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'quiz reflows in light/dark at 390/820 and 200% text; export fixture renders',
    (tester) async {
      final config = File('.dart_tool/package_config.json');
      final packages =
          jsonDecode(config.readAsStringSync())['packages'] as List;
      final root = config.absolute.uri.resolve(
        packages.singleWhere((p) => p['name'] == 'flutter')['rootUri']
            as String,
      );
      for (final font in {
        'Roboto': 'Roboto-Regular.ttf',
        'MaterialIcons': 'MaterialIcons-Regular.otf',
      }.entries) {
        final file = File.fromUri(
          Uri.parse(
            '$root/',
          ).resolve('../../bin/cache/artifacts/material_fonts/${font.value}'),
        );
        if (file.existsSync()) {
          final loader = FontLoader(font.key)
            ..addFont(
              Future.value(ByteData.sublistView(file.readAsBytesSync())),
            );
          await loader.load();
        }
      }
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final capture = GlobalKey();
      final output = Directory('docs/lms/screenshots')
        ..createSync(recursive: true);
      for (final dark in [false, true]) {
        for (final width in [390.0, 820.0]) {
          tester.view.physicalSize = Size(width, 1000);
          adapter.respond = (_) => quizResponse(
            overviewJson(attempt: attemptJson(answers: {'101': 'a'})),
          );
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
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(2)),
                  child: child!,
                ),
                home: QuizPage(
                  key: UniqueKey(),
                  quizId: 7,
                  repository: repository,
                ),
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
              final img = await boundary.toImage();
              final bytes = await img.toByteData(
                format: ui.ImageByteFormat.png,
              );
              File(
                '${output.path}/B07-quiz-${dark ? 'dark' : 'light'}.png',
              ).writeAsBytesSync(bytes!.buffer.asUint8List());
              img.dispose();
            });
          }
          await tester.scrollUntilVisible(find.text('Kumpulkan jawaban'), 200);
          await tester.pumpAndSettle();
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
