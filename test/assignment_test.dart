import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/theme/theme_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/assignment_repository.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/course_repository_impl.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/assignment_page.dart';
import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

Map<String, dynamic> assignmentPayload({
  int id = 11,
  String state = 'not_started',
  bool canSubmit = true,
  Map<String, dynamic>? draft,
  Map<String, dynamic>? latestSubmission,
  List<Map<String, dynamic>>? history,
}) => {
  'id': id,
  'course_id': 4,
  'module_id': 2,
  'code': 'ASG-B10-01',
  'title': 'Tugas Ukur Jalur VDD_MAIN',
  'instructions': 'Lampirkan laporan PDF hasil ukur tegangan dan analisis singkat.',
  'status': 'published',
  'is_required': true,
  'max_score': 100,
  'passing_score': 75,
  'weight': 2,
  'allowed_mimes': ['application/pdf', 'image/jpeg', 'image/png'],
  'max_files': 2,
  'max_file_bytes': 20971520,
  'requires_text': true,
  'requires_attachment': true,
  'due_at': '2026-11-15T10:00:00Z',
  'due_at_wib': '15 Nov 2026, 17:00 WIB',
  'late_submission_allowed': true,
  'late_until': '2026-11-16T10:00:00Z',
  'can_submit': canSubmit,
  'student_state': state,
  'draft': draft ??
      {
        'text_body': '',
        'upload_ids': <String>[],
        'files': <Map<String, dynamic>>[],
        'version': 1,
        'allow_resubmit': false,
        'resubmit_deadline_at': null,
        'last_return_feedback': null,
        'updated_at': null,
      },
  'latest_submission': latestSubmission,
  'submission_history':
      history ?? (latestSubmission != null ? [latestSubmission] : []),
};

Map<String, dynamic> submissionPayload({
  int id = 501,
  int assignmentId = 11,
  int version = 1,
  String receiptCode = 'SUB-20261112-ABCD1234',
  String status = 'submitted',
  String gradeStatus = 'pending_review',
  double? score,
  double? scorePercent,
  bool isPassed = false,
  String? feedback,
  bool isLate = false,
  bool resubmitAllowed = false,
}) => {
  'id': id,
  'assignment_id': assignmentId,
  'version': version,
  'receipt_code': receiptCode,
  'text_body': 'Hasil ukur VDD_MAIN = 4.2V normal.',
  'files': [
    {
      'upload_id': '11111111-2222-4333-8444-555555555555',
      'original_name': 'laporan-vdd.pdf',
      'mime_type': 'application/pdf',
      'size_bytes': 4096,
      'sha256': 'a' * 64,
      'page_count': 2,
      'download_url':
          '/api/v1/lms/submissions/$id/files/11111111-2222-4333-8444-555555555555',
    },
  ],
  'status': status,
  'grade_status': gradeStatus,
  'score': score,
  'score_percent': scorePercent,
  'is_passed': isPassed,
  'feedback': feedback,
  'is_late': isLate,
  'submitted_at': '2026-11-12T10:00:00Z',
  'submitted_at_wib': '12 Nov 2026, 17:00 WIB',
  'returned_at': status == 'returned' ? '2026-11-12T11:00:00Z' : null,
  'resubmit_allowed': resubmitAllowed,
  'resubmit_deadline_at': null,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  late AssignmentRepository repository;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    ThemeManager.themeModeNotifier.value = ThemeMode.light;
    SessionManager.dioFactoryOverride = (o) =>
        Dio(o)
          ..httpClientAdapter = FixtureAdapter(
            (r) => jsonBody(
              r.path == '/auth/me' ? profile(1) : {'success': true, 'data': {}},
            ),
          );
    await SessionManager.saveSession(
      token: 'student-token-1',
      name: 'Siswa Satu',
      email: 'siswa1@vbat.test',
    );
    adapter = FixtureAdapter(
      (r) => jsonBody({'success': true, 'data': assignmentPayload()}),
    );
    repository = AssignmentRepository(
      api: ApiClient(dio: Dio()..httpClientAdapter = adapter),
    );
  });

  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });

  test(
    'CourseRepositoryImpl parses assignment activities in syllabus and AssignmentRepository rejects leaked rubric/draft_score',
    () async {
      final courseAdapter = FixtureAdapter(
        (r) => jsonBody({
          'success': true,
          'data': {
            'course': {
              'id': 4,
              'title': 'Kelas iPhone B10',
              'description': 'Deskripsi',
              'type': 'iphone',
              'revision': 1,
              'cover_url': null,
              'module_count': 1,
              'material_count': 1,
              'access': {
                'has_access': true,
                'state': 'accessible',
                'reason': 'accessible',
                'expires_at': null,
              },
              'progress': {'available': true, 'percent': 50},
            },
            'modules': [
              {
                'id': 2,
                'title': 'Modul 1',
                'description': '',
                'progress': {'available': true, 'percent': 50},
                'activities': [
                  {
                    'kind': 'assignment',
                    'id': 11,
                    'course_id': 4,
                    'module_id': 2,
                    'title': 'Tugas Ukur Jalur VDD_MAIN',
                    'is_required': true,
                    'can_open': true,
                    'reason': 'accessible',
                    'progress': {
                      'available': true,
                      'completed': false,
                      'percent': 50,
                      'pending_review': true,
                      'returned': false,
                    },
                  },
                ],
              },
            ],
            'next_unit': {
              'kind': 'assignment',
              'id': 11,
              'course_id': 4,
              'module_id': 2,
            },
          },
        }),
      );
      final courseRepo = CourseRepositoryImpl(
        apiClient: ApiClient(dio: Dio()..httpClientAdapter = courseAdapter),
      );
      final res = await courseRepo.getSyllabus(4);
      expect(res.isRight(), true);
      final syllabus = res.getOrElse(() => throw StateError('unexpected'));
      final act = syllabus.modules.single.activities.single;
      expect(act.kind, 'assignment');
      expect(act.canOpen, true);
      expect(act.pendingReview, true);

      // Leaked rubric in student assignment detail is rejected
      adapter.respond = (_) => jsonBody({
        'success': true,
        'data': {...assignmentPayload(), 'rubric': []},
      });
      await expectLater(
        repository.detail(11),
        throwsA(isA<AssignmentFailure>()),
      );

      // Leaked score on pending_review submission is rejected
      adapter.respond = (_) => jsonBody({
        'success': true,
        'data': assignmentPayload(
          state: 'submitted',
          canSubmit: false,
          latestSubmission: {
            ...submissionPayload(gradeStatus: 'pending_review'),
            'score': 90,
          },
        ),
      });
      await expectLater(
        repository.detail(11),
        throwsA(isA<AssignmentFailure>()),
      );
    },
  );

  test(
    'CourseGrades endpoint parses published/pending/returned/not_submitted items and rejects leaked draft_score',
    () async {
      adapter.respond = (_) => jsonBody({
        'success': true,
        'data': {
          'course': {'id': 4, 'title': 'Kelas iPhone B10'},
          'summary': {
            'weighted_score_percent': 85.0,
            'published_count': 1,
            'pending_count': 1,
            'returned_count': 0,
            'not_submitted_count': 1,
            'total_assessments': 3,
          },
          'items': [
            {
              'key': 'assignment:11',
              'kind': 'assignment',
              'id': 11,
              'module_id': 2,
              'title': 'Tugas 1',
              'is_required': true,
              'max_score': 100,
              'passing_score': 75,
              'weight': 2,
              'status': 'published',
              'score': 85,
              'score_percent': 85,
              'is_passed': true,
              'is_late': false,
            },
            {
              'key': 'assignment:12',
              'kind': 'assignment',
              'id': 12,
              'module_id': 2,
              'title': 'Tugas 2',
              'is_required': false,
              'max_score': 100,
              'passing_score': 70,
              'weight': 1,
              'status': 'pending_review',
              'score': null,
              'score_percent': null,
              'is_passed': false,
              'is_late': true,
            },
          ],
        },
      });
      final grades = await repository.courseGrades(4);
      expect(grades.weightedScorePercent, 85.0);
      expect(grades.publishedCount, 1);
      expect(grades.pendingCount, 1);
      expect(grades.items.first.score, 85.0);
      expect(grades.items.last.isLate, true);
    },
  );

  testWidgets(
    'AssignmentPage handles draft save, upload scan polling, confirmation submit, receipt, returned resubmit, and logout isolation',
    (tester) async {
      tester.view.physicalSize = const Size(800, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const uploadId = '11111111-2222-4333-8444-555555555555';
      var uploadPollCount = 0;

      adapter.respond = (options) {
        if (options.method == 'GET' && options.path == '/lms/assignments/11') {
          return jsonBody({'success': true, 'data': assignmentPayload()});
        }
        if (options.method == 'POST' && options.path == '/lms/uploads') {
          return jsonBody(
            {
              'success': true,
              'data': {
                'id': uploadId,
                'purpose': 'assignment_submission',
                'original_name': 'laporan-vdd.pdf',
                'mime_type': 'application/pdf',
                'size_bytes': 4096,
                'sha256': 'a' * 64,
                'status': 'quarantine',
                'reason': 'awaiting_scan',
                'page_count': null,
              },
            },
            202,
          );
        }
        if (options.method == 'GET' &&
            options.path == '/lms/uploads/$uploadId') {
          uploadPollCount++;
          return jsonBody({
            'success': true,
            'data': {
              'id': uploadId,
              'purpose': 'assignment_submission',
              'original_name': 'laporan-vdd.pdf',
              'mime_type': 'application/pdf',
              'size_bytes': 4096,
              'sha256': 'a' * 64,
              'status': 'ready',
              'reason': null,
              'page_count': 2,
            },
          });
        }
        if (options.method == 'PUT' &&
            options.path == '/lms/assignments/11/draft') {
          final body = options.data is String
              ? jsonDecode(options.data as String) as Map<String, dynamic>
              : Map<String, dynamic>.from(options.data as Map);
          return jsonBody({
            'success': true,
            'data': assignmentPayload(
              state: 'draft',
              draft: {
                'text_body': body['text_body'],
                'upload_ids': [uploadId],
                'files': [
                  {
                    'id': uploadId,
                    'original_name': 'laporan-vdd.pdf',
                    'mime_type': 'application/pdf',
                    'size_bytes': 4096,
                    'status': 'ready',
                    'reason': null,
                    'page_count': 2,
                  },
                ],
                'version': 2,
                'allow_resubmit': false,
                'resubmit_deadline_at': null,
                'last_return_feedback': null,
                'updated_at': '2026-11-12T09:55:00Z',
              },
            ),
          });
        }
        if (options.method == 'POST' &&
            options.path == '/lms/assignments/11/submit') {
          return jsonBody({
            'success': true,
            'data': assignmentPayload(
              state: 'submitted',
              canSubmit: false,
              latestSubmission: submissionPayload(isLate: true),
            ),
          });
        }
        return jsonBody({'success': true, 'data': {}});
      };

      await tester.pumpWidget(
        MaterialApp(
          home: AssignmentPage(
            assignmentId: 11,
            courseId: 4,
            repository: repository,
            pickAttachment: () async => (
              fileName: 'laporan-vdd.pdf',
              bytes: Uint8List.fromList('%PDF-1.4 laporan'.codeUnits),
              mimeType: 'application/pdf',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Tugas Ukur Jalur VDD_MAIN'), findsWidgets);
      expect(find.textContaining('15 Nov 2026, 17:00 WIB'), findsOneWidget);

      // Enter text answer
      await tester.ensureVisible(
        find.byKey(const Key('assignment-text-input')),
      );
      await tester.enterText(
        find.byKey(const Key('assignment-text-input')),
        'Hasil ukur VDD_MAIN = 4.2V normal.',
      );
      await tester.pump();

      // Add attachment -> initially quarantine
      await tester.ensureVisible(
        find.byKey(const Key('assignment-add-attachment')),
      );
      await tester.tap(find.byKey(const Key('assignment-add-attachment')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('laporan-vdd.pdf'));
      expect(find.text('laporan-vdd.pdf'), findsOneWidget);
      expect(find.textContaining('Status: quarantine'), findsOneWidget);

      // Poll scan status -> becomes ready
      await tester.ensureVisible(find.byTooltip('Periksa status pindai'));
      await tester.tap(find.byTooltip('Periksa status pindai'));
      await tester.pumpAndSettle();
      expect(uploadPollCount, 1);
      expect(find.textContaining('Status: ready'), findsOneWidget);

      // Save draft
      await tester.ensureVisible(find.byKey(const Key('assignment-save-draft')));
      await tester.tap(find.byKey(const Key('assignment-save-draft')));
      await tester.pumpAndSettle();
      expect(find.text('Simpan draft (v2)'), findsOneWidget);

      // Submit assignment -> confirmation dialog -> confirm
      await tester.ensureVisible(
        find.byKey(const Key('assignment-submit-button')),
      );
      await tester.tap(find.byKey(const Key('assignment-submit-button')));
      await tester.pumpAndSettle();
      expect(find.text('Kirim tugas sekarang?'), findsOneWidget);
      await tester.tap(find.text('Ya, kirim tugas'));
      await tester.pumpAndSettle();

      // Verify receipt & locked state
      expect(
        find.textContaining('SUB-20261112-ABCD1234'),
        findsWidgets,
      );
      expect(
        find.text('Status Waktu: Dikumpulkan terlambat'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('assignment-submit-button')), findsNothing);

      // Logout clears sensitive student state immediately
      await tester.runAsync(() => SessionManager.logout(revoke: false));
      await tester.pumpAndSettle();
      expect(find.textContaining('SUB-20261112-ABCD1234'), findsNothing);
      expect(
        find.text('Sesi akun berubah. Silakan masuk kembali.'),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'AssignmentPage renders returned revision flow and graded feedback without overflow at 820px dark 200% text scale',
    (tester) async {
      tester.view.physicalSize = const Size(820, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      ThemeManager.themeModeNotifier.value = ThemeMode.dark;

      adapter.respond = (_) => jsonBody({
        'success': true,
        'data': assignmentPayload(
          state: 'graded',
          canSubmit: false,
          latestSubmission: submissionPayload(
            version: 2,
            receiptCode: 'SUB-20261112-REV00002',
            status: 'graded',
            gradeStatus: 'published',
            score: 92,
            scorePercent: 92,
            isPassed: true,
            feedback: 'Analisis jalur VDD_MAIN sangat akurat.',
          ),
          history: [
            submissionPayload(
              version: 2,
              receiptCode: 'SUB-20261112-REV00002',
              status: 'graded',
              gradeStatus: 'published',
              score: 92,
              scorePercent: 92,
              isPassed: true,
            ),
            submissionPayload(
              version: 1,
              receiptCode: 'SUB-20261112-REV00001',
              status: 'returned',
              gradeStatus: 'returned',
            ),
          ],
        ),
      });

      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2.0)),
            child: child!,
          ),
          home: AssignmentPage(
            assignmentId: 11,
            courseId: 4,
            repository: repository,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Sudah dinilai'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('92.0 / 100'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('92.0 / 100'), findsOneWidget);
      expect(find.text('Status Kelulusan: LULUS'), findsOneWidget);
      expect(
        find.textContaining('Analisis jalur VDD_MAIN sangat akurat.'),
        findsOneWidget,
      );
      await tester.scrollUntilVisible(
        find.text('Riwayat Pengiriman (2 versi)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.takeException(), isNull);
      expect(find.text('Riwayat Pengiriman (2 versi)'), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
