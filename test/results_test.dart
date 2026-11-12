import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/results_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/learning_results_page.dart';
import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

Map<String, dynamic> courseResult() => {
  'course': {'id': 4, 'title': 'Fixture B09 Pengukuran'},
  'progress': {'percent': 100, 'completed': true},
  'access': {'has_access': true, 'reason': 'active'},
  'hardware': {
    'has_access': false,
    'reason': 'premium_required',
    'courses': [],
  },
  'can_issue_certificate': true,
  'certificate_id': null,
};
Map<String, dynamic> credential() => {
  'id': 9,
  'title': 'Fixture B09 Sertifikat',
  'number': 'VBAT-FIXTURE',
  'learner_name': 'Siswa fixture',
  'type': 'course_completion',
  'issued_at': '2026-11-11T10:00:00Z',
  'status': 'valid',
  'is_valid': true,
  'is_public': false,
  'has_document': true,
  'verification_url': null,
};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  late ResultsRepository repository;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    SessionManager.dioFactoryOverride = (o) =>
        Dio(o)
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
    adapter = FixtureAdapter(
      (r) => jsonBody({
        'success': true,
        'data': {
          'courses': [courseResult()],
          'page': 1,
          'last_page': 1,
        },
      }),
    );
    repository = ResultsRepository(
      ApiClient(dio: Dio()..httpClientAdapter = adapter),
    );
  });
  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });
  test(
    'dashboard uses server state and authenticated account, hardware checks requested ID',
    () async {
      final data = await repository.load('dashboard', 1);
      expect(data.items.single['certificate_id'], null);
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer fixture-token',
      );
      adapter.respond = (_) =>
          jsonBody({'success': true, 'data': courseResult()});
      expect(
        (await repository.load(
          'hardware',
          1,
          courseId: 4,
        )).items.single['hardware']['has_access'],
        false,
      );
      await expectLater(
        repository.load('hardware', 1, courseId: 5),
        throwsA(isA<ResultsFailure>()),
      );
    },
  );
  test(
    'pending history rejects provisional scores and foreign verification URLs',
    () async {
      final pending = <String, dynamic>{
        'id': 2,
        'quiz_id': 7,
        'title': 'Studi kasus',
        'grade_status': 'pending_review',
        'score': 80,
        'passed': true,
        'feedback': [],
      };
      adapter.respond = (_) => jsonBody({
        'success': true,
        'data': {
          'items': [pending],
          'page': 1,
          'last_page': 1,
        },
      });
      await expectLater(
        repository.load('history', 1),
        throwsA(isA<ResultsFailure>()),
      );
      pending['score'] = null;
      pending['passed'] = false;
      expect((await repository.load('history', 1)).items.single['score'], null);
      final cert = credential()
        ..['verification_url'] = 'https://outside.invalid/verify/fixture';
      adapter.respond = (_) => jsonBody({
        'success': true,
        'data': {
          'items': [cert],
          'page': 1,
          'last_page': 1,
        },
      });
      await expectLater(
        repository.load('credentials', 1),
        throwsA(isA<ResultsFailure>()),
      );
    },
  );
  test(
    'issuance and privacy mutations use canonical routes without client identity',
    () async {
      adapter.respond = (_) =>
          jsonBody({'success': true, 'data': credential()});
      await repository.issue(4);
      expect(adapter.requests.last.path, '/lms/courses/4/certificate');
      await repository.visibility(9, true);
      expect(adapter.requests.last.data, {'is_public': true});
    },
  );
  test(
    'logout discards delayed results and unauthenticated requests never start',
    () async {
      final gate = Completer<ResponseBody>();
      adapter.respond = (_) => gate.future;
      final pending = repository.load('dashboard', 1);
      await Future<void>.delayed(Duration.zero);
      await SessionManager.logout(revoke: false);
      gate.complete(
        jsonBody({
          'success': true,
          'data': {
            'courses': [courseResult()],
            'page': 1,
            'last_page': 1,
          },
        }),
      );
      await expectLater(pending, throwsA(isA<ResultsFailure>()));
      final before = adapter.requests.length;
      await expectLater(
        repository.load('dashboard', 1),
        throwsA(isA<ResultsFailure>()),
      );
      expect(adapter.requests.length, before);
    },
  );
  testWidgets(
    'phone dashboard shows gated HS, server actions and clears on logout',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(home: LearningResultsPage(repository: repository)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Fixture B09 Pengukuran'), findsOneWidget);
      expect(find.text('HS terkunci: premium belum aktif.'), findsOneWidget);
      expect(find.text('Terbitkan sertifikat'), findsOneWidget);
      expect(tester.takeException(), null);
      await tester.runAsync(() => SessionManager.logout(revoke: false));
      await tester.pumpAndSettle();
      expect(find.text('Fixture B09 Pengukuran'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('private credentials permit privacy changes without a fake QR', (
    tester,
  ) async {
    adapter.respond = (_) => jsonBody({
      'success': true,
      'data': {
        'items': [credential()],
        'page': 1,
        'last_page': 1,
      },
    });
    await tester.pumpWidget(
      MaterialApp(
        home: LearningResultsPage(
          section: 'credentials',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('VBAT-FIXTURE'), findsOneWidget);
    expect(find.byType(SwitchListTile), findsOneWidget);
    adapter.respond = (_) =>
        jsonBody({'success': true, 'data': credential()..['is_public'] = true});
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    expect(
      adapter.requests.any((r) => r.path == '/lms/credentials/9/visibility'),
      true,
    );
    expect(tester.takeException(), null);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets(
    'results pages reflow at 390 and 820, light and dark, with 200 percent text',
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
      for (final section in [
        'dashboard',
        'history',
        'credentials',
        'hardware',
      ]) {
        for (final dark in [false, true]) {
          for (final width in [390.0, 820.0]) {
            tester.view.physicalSize = Size(width, 1100);
            adapter.respond = (_) => jsonBody({
              'success': true,
              'data': {
                'courses': [courseResult()],
                'items': section == 'credentials'
                    ? [credential()]
                    : [
                        {
                          'id': 2,
                          'quiz_id': 7,
                          'title': 'Fixture studi kasus',
                          'grade_status': 'pending_review',
                          'score': null,
                          'passed': false,
                          'feedback': [],
                        },
                      ],
                'page': 1,
                'last_page': 1,
              },
            });
            final capture = GlobalKey();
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
                  home: LearningResultsPage(
                    key: UniqueKey(),
                    section: section,
                    repository: repository,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), null);
            if (width == 390) {
              await tester.runAsync(() async {
                final boundary =
                    capture.currentContext!.findRenderObject()
                        as RenderRepaintBoundary;
                final image = await boundary.toImage();
                final bytes = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                Directory('docs/lms/screenshots').createSync(recursive: true);
                File(
                  'docs/lms/screenshots/B09-$section-${dark ? 'dark' : 'light'}.png',
                ).writeAsBytesSync(bytes!.buffer.asUint8List());
                image.dispose();
              });
            }
            await tester.drag(
              find.byType(ListView).first,
              const Offset(0, -600),
            );
            await tester.pumpAndSettle();
            expect(tester.takeException(), null);
          }
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
