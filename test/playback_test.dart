import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/playback_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/bloc/playback_tracker.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/video_player_page.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;
import 'student_courses_test.dart' show syllabusJson;

Map<String, dynamic> playbackJson({
  int sequence = 0,
  String? eventId,
  double percent = 0,
  double resume = 20,
  bool resync = false,
}) => {
  'success': true,
  'data': {
    'session_id': 'f095485f-d375-4b8d-a26a-89386c70b5a0',
    if (sequence == 0) 'video_id': 'dQw4w9WgXcQ',
    'sequence': sequence,
    'duration_seconds': 100,
    'resume_position': resume,
    'event_id': ?eventId,
    'needs_resync': resync,
    'progress': {
      'available': true,
      'percent': percent,
      'completed': percent >= 95,
    },
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  late PlaybackRepository repository;
  final trackers = <PlaybackTracker>[];
  PlaybackTracker tracker() {
    final value = PlaybackTracker(repository, 7);
    trackers.add(value);
    return value;
  }

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final auth = FixtureAdapter(
      (r) => jsonBody(
        r.path == '/auth/me' ? profile(1) : {'success': true, 'data': {}},
      ),
    );
    SessionManager.dioFactoryOverride = (options) =>
        Dio(options)..httpClientAdapter = auth;
    await SessionManager.saveSession(
      token: 'fixture-token',
      name: '',
      email: '',
    );
    adapter = FixtureAdapter((r) => jsonBody(playbackJson()));
    repository = PlaybackRepository(
      ApiClient(dio: Dio()..httpClientAdapter = adapter),
    );
  });
  tearDown(() async {
    for (final value in trackers) {
      value.dispose();
    }
    trackers.clear();
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });

  test(
    'start resumes only server position using the current auth token',
    () async {
      final value = tracker();
      await value.start();
      expect(value.snapshot!.resume, 20);
      expect(value.snapshot!.completed, false);
      expect(adapter.requests.single.path, '/lms/materials/7/playback');
      expect(
        adapter.requests.single.headers['Authorization'],
        'Bearer fixture-token',
      );
      expect((adapter.requests.single.data as Map).keys, ['request_id']);
    },
  );

  test(
    'lost acknowledgement retains identical event and pauses new reports until retry',
    () async {
      final value = tracker();
      await value.start();
      adapter.respond = (_) => jsonBody({'success': false}, 503);
      await value.report(25, 'playing');
      expect(value.canPlay, false);
      expect(value.hasPending, true);
      expect(value.failure!.retryable, true);
      expect(value.snapshot!.percent, 0);
      final pending = Map.from(adapter.requests.last.data as Map);
      final count = adapter.requests.length;
      await value.report(90, 'ended');
      expect(adapter.requests.length, count);
      adapter.respond = (r) => jsonBody(
        playbackJson(
          sequence: 1,
          eventId: (r.data as Map)['event_id'] as String,
          percent: 25,
          resume: 25,
        ),
      );
      await value.retry();
      expect(adapter.requests.last.data, pending);
      expect(value.snapshot!.percent, 25);
      expect(value.snapshot!.sequence, 1);
      expect(value.hasPending, false);
      expect(value.canPlay, true);
    },
  );

  test(
    'concurrent heartbeat is serialized and server seek correction is authoritative',
    () async {
      final value = tracker();
      await value.start();
      final gate = Completer<ResponseBody>();
      final entered = Completer<void>();
      adapter.respond = (_) {
        entered.complete();
        return gate.future;
      };
      final report = value.report(100, 'ended');
      await entered.future;
      await value.report(100, 'playing');
      expect(adapter.requests.length, 2);
      final request = adapter.requests.last.data as Map;
      gate.complete(
        jsonBody(
          playbackJson(
            sequence: 1,
            eventId: request['event_id'] as String,
            percent: 0,
            resume: 20,
            resync: true,
          ),
        ),
      );
      await report;
      expect(value.snapshot!.resume, 20);
      expect(value.snapshot!.needsResync, true);
      expect(value.snapshot!.completed, false);
    },
  );

  test(
    'expired/replaced session cannot be marked completed by local playback',
    () async {
      final value = tracker();
      await value.start();
      adapter.respond = (_) => jsonBody({'success': false}, 409);
      await value.report(100, 'ended');
      expect(value.failure!.retryable, false);
      expect(value.canPlay, false);
      expect(value.snapshot!.completed, false);
    },
  );

  test('logout drops delayed progress acknowledgement', () async {
    final value = tracker();
    await value.start();
    final gate = Completer<ResponseBody>();
    final entered = Completer<void>();
    adapter.respond = (_) {
      entered.complete();
      return gate.future;
    };
    final report = value.report(95, 'playing');
    await entered.future;
    final request = adapter.requests.last.data as Map;
    await SessionManager.logout(revoke: false);
    gate.complete(
      jsonBody(
        playbackJson(
          sequence: 1,
          eventId: request['event_id'] as String,
          percent: 95,
        ),
      ),
    );
    await report;
    expect(value.snapshot!.completed, false);
    expect(value.canPlay, false);
  });

  test(
    '401 clears the session and malformed acknowledgement cannot grant completion',
    () async {
      final value = tracker();
      await value.start();
      adapter.respond = (_) =>
          jsonBody(playbackJson(sequence: 2, eventId: 'wrong', percent: 100));
      await value.report(95, 'playing');
      expect(value.failure!.retryable, false);
      expect(value.snapshot!.completed, false);
      adapter.respond = (_) => jsonBody({'success': false}, 401);
      await value.retry();
      expect(SessionManager.isLoggedIn.value, false);
    },
  );

  test(
    'syllabus next reference and activity progress stay scoped to actual parents',
    () async {
      final json = syllabusJson();
      final data = json['data'] as Map;
      final activity =
          ((data['modules'] as List).single['activities'] as List).first as Map;
      activity['progress'] = {
        'available': true,
        'percent': 95,
        'completed': true,
      };
      data['next_unit'] = {
        'kind': 'material',
        'id': 7,
        'course_id': 1,
        'module_id': 10,
      };
      adapter.respond = (_) => jsonBody(json);
      final courses = CourseRepositoryImpl(apiClient: repository.api);
      final result = await courses.getSyllabus(1);
      result.fold((_) => fail('Expected syllabus'), (s) {
        expect(s.nextUnit!.completed, true);
        expect(s.nextUnit!.progressPercent, 95);
      });
      (data['next_unit'] as Map)['module_id'] = 999;
      expect((await courses.getSyllabus(1)).isLeft(), true);
    },
  );

  testWidgets(
    'player start failure shows retry without a false completion at large text',
    (tester) async {
      adapter.respond = (_) => jsonBody({'success': false}, 503);
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: VideoPlayerPage(
              materialId: 7,
              isFreeClass: true,
              repository: repository,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Buka sesi baru'), findsOneWidget);
      expect(find.textContaining('Video dijeda'), findsOneWidget);
      expect(find.textContaining('Video selesai'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
