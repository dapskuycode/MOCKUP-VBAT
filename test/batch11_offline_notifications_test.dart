import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/notifikasi/presentation/pages/notification_page.dart';

class _FakeAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(
    RequestOptions options,
    Uint8List? requestStream,
  )
  handler;

  _FakeAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    Uint8List? bytes;
    if (requestStream != null) {
      final chunks = <int>[];
      await for (final chunk in requestStream) {
        chunks.addAll(chunk);
      }
      bytes = Uint8List.fromList(chunks);
    }
    return handler(options, bytes);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonResponse(
  Map<String, dynamic> body, {
  int statusCode = 200,
  Map<String, List<String>>? headers,
}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    statusCode,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
      'X-Request-Id': ['srv-req-123'],
      ...?headers,
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    tempDir = Directory.systemTemp.createTempSync('vbat_b11_test_');
    OfflineMediaManager.storageRootOverride = tempDir;
    OfflineMediaManager.currentDeviceId = 'device-alpha';
    OfflineMediaManager.clearMemory();
    PushNotificationService.clearAllForTesting();

    SessionManager.currentToken = 'test-token-student-1';
    SessionManager.userId = 101;
    SessionManager.userEmail = 'student1@vbat.test';
    SessionManager.isLoggedIn.value = true;
  });

  tearDown(() {
    OfflineMediaManager.dioOverride = null;
    PushNotificationService.dioOverride = null;
    SessionManager.dioFactoryOverride = null;
    OfflineMediaManager.clearMemory();
    OfflineMediaManager.storageRootOverride = null;
    PushNotificationService.clearAllForTesting();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('Batch B11 Mobile Verification (T11-01 .. T11-05)', () {
    test(
      'T11-01: Licensed PDF download verifies SHA-256 and rejects YouTube/assessments offline',
      () async {
        final pdfBytes = Uint8List.fromList(
          utf8.encode('%PDF-1.4 Fake Licensed Schematic Manual Content%'),
        );
        final expectedSha = sha256.convert(pdfBytes).toString();
        final serverNow = DateTime.now().toUtc();

        final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
        dio.httpClientAdapter = _FakeAdapter((options, _) async {
          if (options.path == '/lms/materials/501/offline-license' &&
              options.method == 'POST') {
            return _jsonResponse({
              'status': 'success',
              'data': {
                'license_id': '00000000-0000-4000-8000-000000000501',
                'user_id': 101,
                'device_id': 'device-alpha',
                'material_id': 501,
                'course_id': 10,
                'material_revision': 3,
                'source_hash': expectedSha,
                'size_bytes': pdfBytes.length,
                'issued_at': serverNow.toIso8601String(),
                'expires_at': serverNow
                    .add(const Duration(days: 7))
                    .toIso8601String(),
                'server_time': serverNow.toIso8601String(),
                'status': 'active',
                'download_url':
                    'https://api.vbat.test/api/v1/lms/offline/licenses/00000000-0000-4000-8000-000000000501/file',
              },
            });
          }
          if (options.path ==
              '/lms/offline/licenses/00000000-0000-4000-8000-000000000501/file') {
            return ResponseBody.fromBytes(
              pdfBytes,
              200,
              headers: {
                Headers.contentTypeHeader: ['application/pdf'],
                'X-LMS-SHA256': [expectedSha],
              },
            );
          }
          return _jsonResponse({'message': 'Not found'}, statusCode: 404);
        });
        OfflineMediaManager.dioOverride = dio;

        // 1. Download licensed PDF
        final license = await OfflineMediaManager.downloadLicensedPdf(
          materialId: 501,
        );
        expect(license.licenseId, '00000000-0000-4000-8000-000000000501');
        expect(license.contentRevision, 3);
        expect(license.localFilePath, isNotNull);
        expect(File(license.localFilePath!).existsSync(), isTrue);

        // 2. Open verified offline PDF bytes
        final opened = OfflineMediaManager.openOfflinePdfBytes(501);
        expect(opened, equals(pdfBytes));
        expect(OfflineMediaManager.canPlayOffline('501'), isTrue);

        // 3. YouTube material is strictly rejected for offline license
        await expectLater(
          () => OfflineMediaManager.downloadLicensedPdf(
            materialId: 502,
            materialType: 'youtube_video',
          ),
          throwsA(
            isA<OfflinePolicyException>().having(
              (e) => e.code,
              'code',
              'offline_youtube_not_allowed',
            ),
          ),
        );

        // 4. Quiz & assignment are rejected in offline mode
        expect(
          () => OfflineMediaManager.guardAssessmentOnlineOnly(isOffline: true),
          throwsA(
            isA<OfflinePolicyException>().having(
              (e) => e.code,
              'code',
              'offline_assessment_not_allowed',
            ),
          ),
        );

        // 5. Corrupted checksum on download is rejected
        final badDio = Dio(
          BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'),
        );
        badDio.httpClientAdapter = _FakeAdapter((options, _) async {
          if (options.path == '/lms/materials/503/offline-license') {
            return _jsonResponse({
              'status': 'success',
              'data': {
                'license_id': 'lic-503-bad',
                'user_id': 101,
                'device_id': 'device-alpha',
                'material_id': 503,
                'material_revision': 1,
                'source_hash': expectedSha,
                'size_bytes': pdfBytes.length,
                'issued_at': serverNow.toIso8601String(),
                'expires_at': serverNow
                    .add(const Duration(days: 7))
                    .toIso8601String(),
                'status': 'active',
              },
            });
          }
          return ResponseBody.fromBytes(
            Uint8List.fromList([1, 2, 3, 4]),
            200,
            headers: {
              Headers.contentTypeHeader: ['application/pdf'],
            },
          );
        });
        OfflineMediaManager.dioOverride = badDio;

        await expectLater(
          () => OfflineMediaManager.downloadLicensedPdf(materialId: 503),
          throwsA(
            isA<OfflinePolicyException>().having(
              (e) => e.code,
              'code',
              'checksum_mismatch',
            ),
          ),
        );
      },
    );

    test(
      'T11-02: Offline reading progress queue syncs per-event accepted and rejected statuses',
      () async {
        final pdfBytes = Uint8List.fromList(utf8.encode('%PDF-1.4 Sync Test%'));
        final expectedSha = sha256.convert(pdfBytes).toString();
        final serverNow = DateTime.now().toUtc();

        final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
        dio.httpClientAdapter = _FakeAdapter((options, bodyBytes) async {
          if (options.path == '/lms/materials/601/offline-license') {
            return _jsonResponse({
              'status': 'success',
              'data': {
                'license_id': '00000000-0000-4000-8000-000000000601',
                'user_id': 101,
                'device_id': 'device-alpha',
                'material_id': 601,
                'course_id': 12,
                'material_revision': 2,
                'source_hash': expectedSha,
                'size_bytes': pdfBytes.length,
                'issued_at': serverNow.toIso8601String(),
                'expires_at': serverNow
                    .add(const Duration(days: 7))
                    .toIso8601String(),
                'status': 'active',
              },
            });
          }
          if (options.path ==
              '/lms/offline/licenses/00000000-0000-4000-8000-000000000601/file') {
            return ResponseBody.fromBytes(pdfBytes, 200);
          }
          if (options.path == '/lms/offline/sync' && options.method == 'POST') {
            final decoded =
                jsonDecode(utf8.decode(bodyBytes ?? Uint8List(0)))
                    as Map<String, dynamic>;
            final events = decoded['events'] as List;
            expect(events.length, 2);
            return _jsonResponse({
              'status': 'success',
              'data': {
                'accepted_count': 1,
                'rejected_count': 1,
                'results': [
                  {
                    'event_id': events[0]['event_id'],
                    'status': 'accepted',
                    'reason_code': null,
                    'message': 'Progres baca berhasil disinkronkan.',
                  },
                  {
                    'event_id': events[1]['event_id'],
                    'status': 'rejected',
                    'reason_code': 'revision_mismatch',
                    'message':
                        'Revisi materi telah berubah di server. Unduh ulang materi.',
                  },
                ],
              },
            });
          }
          return _jsonResponse({'message': 'Not found'}, statusCode: 404);
        });
        OfflineMediaManager.dioOverride = dio;

        await OfflineMediaManager.downloadLicensedPdf(materialId: 601);

        final ev1 = OfflineMediaManager.queueReadingProgress(
          materialId: 601,
          pageNumber: 3,
          pageCount: 10,
          scrollRatio: 0.3,
          activeSecondsDelta: 45,
          eventId: 'evt-valid-1',
        );
        final ev2 = OfflineMediaManager.queueReadingProgress(
          materialId: 601,
          pageNumber: 8,
          pageCount: 10,
          scrollRatio: 0.8,
          activeSecondsDelta: 50,
          contentRevision: 1, // stale revision
          eventId: 'evt-stale-2',
        );

        expect(ev1.sequence, 1);
        expect(ev2.sequence, 2);
        expect(OfflineMediaManager.pendingEventsForCurrentUser.length, 2);

        final syncResult = await OfflineMediaManager.syncPendingEvents();
        expect(syncResult.acceptedCount, 1);
        expect(syncResult.rejectedCount, 1);
        expect(OfflineMediaManager.pendingEventsForCurrentUser, isEmpty);
        expect(OfflineMediaManager.rejectedEventsForCurrentUser.length, 1);
        expect(
          OfflineMediaManager.rejectedEventsForCurrentUser.first.reasonCode,
          'revision_mismatch',
        );
      },
    );

    test(
      'T11-03: Enforces account isolation, device binding, expiry, clock rollback, and logout wipe',
      () async {
        final pdfBytes = Uint8List.fromList(
          utf8.encode('%PDF-1.4 Security Isolation%'),
        );
        final expectedSha = sha256.convert(pdfBytes).toString();
        final serverNow = DateTime.utc(2026, 11, 13, 12, 0, 0);

        final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
        dio.httpClientAdapter = _FakeAdapter((options, _) async {
          if (options.path == '/lms/materials/701/offline-license') {
            return _jsonResponse({
              'status': 'success',
              'data': {
                'license_id': '00000000-0000-4000-8000-000000000701',
                'user_id': 101,
                'device_id': 'device-alpha',
                'material_id': 701,
                'material_revision': 1,
                'source_hash': expectedSha,
                'size_bytes': pdfBytes.length,
                'issued_at': serverNow.toIso8601String(),
                'expires_at': serverNow
                    .add(const Duration(days: 7))
                    .toIso8601String(),
                'server_time': serverNow.toIso8601String(),
                'status': 'active',
              },
            });
          }
          if (options.path ==
              '/lms/offline/licenses/00000000-0000-4000-8000-000000000701/file') {
            return ResponseBody.fromBytes(pdfBytes, 200);
          }
          return _jsonResponse({'status': 'success'});
        });
        OfflineMediaManager.dioOverride = dio;

        final license = await OfflineMediaManager.downloadLicensedPdf(
          materialId: 701,
        );
        final savedPath = license.localFilePath!;
        expect(File(savedPath).existsSync(), isTrue);

        // 1. Account mismatch rejected
        expect(
          () => OfflineMediaManager.openOfflinePdfBytes(
            701,
            expectedUserId: 202,
            now: serverNow.add(const Duration(hours: 1)),
          ),
          throwsA(
            isA<OfflinePolicyException>().having(
              (e) => e.code,
              'code',
              'account_mismatch',
            ),
          ),
        );

        // 2. Device mismatch rejected
        expect(
          () => OfflineMediaManager.openOfflinePdfBytes(
            701,
            expectedDeviceId: 'device-beta',
            now: serverNow.add(const Duration(hours: 1)),
          ),
          throwsA(
            isA<OfflinePolicyException>().having(
              (e) => e.code,
              'code',
              'device_mismatch',
            ),
          ),
        );

        // 3. Clock rollback beyond 5m tolerance rejected
        expect(
          () => OfflineMediaManager.openOfflinePdfBytes(
            701,
            now: serverNow.subtract(const Duration(minutes: 10)),
          ),
          throwsA(
            isA<OfflinePolicyException>().having(
              (e) => e.code,
              'code',
              'clock_rollback_detected',
            ),
          ),
        );

        // 4. Expired license rejected
        expect(
          () => OfflineMediaManager.openOfflinePdfBytes(
            701,
            now: serverNow.add(const Duration(days: 8)),
          ),
          throwsA(
            isA<OfflinePolicyException>().having(
              (e) => e.code,
              'code',
              'license_expired',
            ),
          ),
        );

        // 5. Logout immediately wipes licenses & deletes physical file on disk
        await SessionManager.logout(revoke: false);
        expect(File(savedPath).existsSync(), isFalse);
        expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
      },
    );

    testWidgets(
      'T11-04: NotificationPage loads real LMS inbox and enforces server-verified deep-link guard',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 1920);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        bool allowDeepLink = false;
        final dio = Dio(BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'));
        dio.httpClientAdapter = _FakeAdapter((options, _) async {
          if (options.path == '/user/notifications') {
            return _jsonResponse({
              'status': 'success',
              'data': [
                {
                  'id': 'lms-notif-1',
                  'event_type': 'quiz_grade_published',
                  'title': 'Hasil Kuis Tersedia',
                  'body':
                      'Nilai kuis Anda telah diperbarui. Buka aplikasi VBAT untuk melihat detailnya.',
                  'deep_link': 'vbat://lms/courses/10/quizzes/55/result',
                  'course_id': 10,
                  'target_id': 55,
                  'sent_at': '2026-11-13T08:00:00Z',
                },
              ],
            });
          }
          if (options.path == '/notifications') {
            return _jsonResponse({'status': 'success', 'data': []});
          }
          if (options.path == '/lms/notifications/resolve-deep-link') {
            if (!allowDeepLink) {
              return _jsonResponse({
                'status': 'error',
                'error_code': 'entitlement_inactive',
                'message':
                    'Masa akses kelas belum aktif atau telah kedaluwarsa.',
              }, statusCode: 403);
            }
            return _jsonResponse({
              'status': 'success',
              'data': {
                'allowed': true,
                'target_type': 'quiz_result',
                'course_id': 10,
                'target_id': 55,
                'route': '/belajar/courses/10/quizzes/55/result',
              },
            });
          }
          return _jsonResponse({'status': 'success'});
        });
        PushNotificationService.dioOverride = dio;

        await tester.pumpWidget(const MaterialApp(home: NotificationPage()));
        await tester.pumpAndSettle();

        // Filter by "Pengingat Belajar"
        await tester.tap(find.text('Pengingat Belajar'));
        await tester.pumpAndSettle();

        expect(find.text('Hasil Kuis Tersedia'), findsOneWidget);
        expect(
          find.textContaining('Nilai kuis Anda telah diperbarui'),
          findsOneWidget,
        );

        // Tap when entitlement is inactive -> blocked by server deep-link check
        await tester.tap(find.text('Hasil Kuis Tersedia'));
        await tester.pumpAndSettle();
        expect(
          find.text('Masa akses kelas belum aktif atau telah kedaluwarsa.'),
          findsOneWidget,
        );

        // Dismiss snackbar and allow deep link
        ScaffoldMessenger.of(
          tester.element(find.byType(NotificationPage)),
        ).clearSnackBars();
        await tester.pumpAndSettle();
        allowDeepLink = true;

        await tester.tap(find.text('Hasil Kuis Tersedia'));
        await tester.pumpAndSettle();
        expect(
          find.text('Membuka halaman: /belajar/courses/10/quizzes/55/result'),
          findsOneWidget,
        );
      },
    );

    test(
      'T11-05: ApiClient attaches X-Request-Id header and records server correlation ID',
      () async {
        String? capturedHeader;
        final dio = Dio();
        dio.httpClientAdapter = _FakeAdapter((options, _) async {
          capturedHeader = options.headers['X-Request-Id']?.toString();
          return _jsonResponse(
            {'status': 'ok'},
            headers: {
              'X-Request-Id': ['srv-correlated-999'],
            },
          );
        });

        final client = ApiClient(dio: dio);
        await client.get('/health');

        expect(capturedHeader, isNotNull);
        expect(capturedHeader, startsWith('vbat-m-'));
        expect(ApiClient.lastRequestId, 'srv-correlated-999');
      },
    );
  });
}
