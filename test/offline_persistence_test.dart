import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/routes/app_router.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/offline_vault.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/offline_downloads_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

const _token = 'fixture-offline-token';
const _licenseId = '11111111-1111-4111-8111-111111111111';
const _keyName = 'lms_offline_key_v3';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late Directory root;
  late Uint8List pdf;
  late FixtureAdapter adapter;
  late Map<String, dynamic> license;
  late DateTime serverNow;
  var offline = false;
  final syncBodies = <Map>[];
  final storage = const FlutterSecureStorage();

  void loginAs(int? id, {String? token = _token}) {
    SessionManager.currentToken = token;
    SessionManager.userId = id;
    SessionManager.isLoggedIn.value = id != null;
  }

  /// Simulates an app restart: memory gone, the server not reachable.
  Future<void> restartOffline() async {
    OfflineMediaManager.clearMemory();
    loginAs(null, token: null);
    offline = true;
    await OfflineMediaManager.init();
  }

  List<String> files() =>
      root.existsSync()
          ? root.listSync().map((e) => e.uri.pathSegments.last).toList()
          : const [];

  String pdfFile() => files().singleWhere((f) => f.startsWith('pdf-'));

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({'vbat_auth_token': _token});
    SharedPreferences.setMockInitialValues({});
    temp = Directory.systemTemp.createTempSync('vbat-offline-');
    root = Directory('${temp.path}/lms-offline-v3');
    OfflineMediaManager.clearMemory();
    OfflineMediaManager.storageRootOverride = root;
    OfflineMediaManager.currentDeviceId = 'device-fixture';
    OfflineVault.writer = (f, b) => f.writeAsBytesSync(b, flush: true);
    await OfflineMediaManager.clearForSession(); // also forgets a cached key
    loginAs(101);
    offline = false;
    syncBodies.clear();
    pdf = File('test/fixtures/b08-reader.pdf').readAsBytesSync();
    serverNow = DateTime.now().toUtc();
    license = {
      'license_id': _licenseId,
      'user_id': 101,
      'device_id': 'device-fixture',
      'material_id': 501,
      'source_hash': sha256.convert(pdf).toString(),
      'material_revision': 3,
      'size_bytes': pdf.length,
      'page_count': 2,
      'last_sequence': 0,
      'issued_at': serverNow.toIso8601String(),
      'expires_at': serverNow.add(const Duration(days: 7)).toIso8601String(),
      'status': 'active',
    };
    adapter = FixtureAdapter((r) {
      if (offline) {
        throw DioException.connectionError(requestOptions: r, reason: 'offline');
      }
      expect(r.headers['Authorization'], 'Bearer ${SessionManager.currentToken}');
      if (r.path.endsWith('/offline-license')) {
        expect((r.data as Map)['request_id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
        expect(
          ['android', 'ios', 'macos', 'web', 'unknown'],
          contains((r.data as Map)['platform']),
        );
        return ResponseBody.fromString(
          jsonEncode({'success': true, 'data': license}),
          201,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
            'date': [HttpDate.format(serverNow)],
          },
        );
      }
      if (r.path.endsWith('/file')) {
        expect(r.followRedirects, false);
        return ResponseBody.fromBytes(
          pdf,
          200,
          headers: {
            'x-lms-sha256': [license['source_hash'] as String],
          },
        );
      }
      if (r.path == '/lms/offline/sync') {
        final body = r.data as Map;
        syncBodies.add(body);
        return jsonBody({
          'success': true,
          'data': {
            'server_time': DateTime.now().toUtc().toIso8601String(),
            'results': [
              for (final e in body['events'] as List)
                {'event_id': e['event_id'], 'status': 'accepted'},
            ],
          },
        });
      }
      return jsonBody({'success': true, 'data': {}});
    });
    OfflineMediaManager.dioOverride = Dio(
      BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'),
    )..httpClientAdapter = adapter;
  });

  tearDown(() async {
    OfflineMediaManager.clearMemory();
    OfflineMediaManager.storageRootOverride = null;
    OfflineMediaManager.dioOverride = null;
    loginAs(null, token: null);
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  Future<OfflinePdfLicense> download({int materialId = 501}) =>
      OfflineMediaManager.downloadLicensedPdf(
        materialId: materialId,
        title: 'Fixture PDF offline',
      );

  Matcher policy(String code) =>
      throwsA(isA<OfflinePolicyException>().having((e) => e.code, 'code', code));

  test('bytes on disk are encrypted, a changed byte is refused and the key is only in secure storage', () async {
    await download();
    final key = await storage.read(key: _keyName);
    expect(key, isNotNull);
    for (final name in files()) {
      final raw = File('${root.path}/$name').readAsBytesSync();
      expect(String.fromCharCodes(raw.take(5)), isNot('%PDF-'));
      expect(latin1.decode(raw, allowInvalid: true).contains(key!), isFalse);
      expect(latin1.decode(raw, allowInvalid: true).contains(_licenseId), isFalse);
    }

    final file = File('${root.path}/${pdfFile()}');
    final bytes = file.readAsBytesSync();
    bytes[bytes.length ~/ 2] ^= 1;
    file.writeAsBytesSync(bytes);
    expect(() => OfflineMediaManager.openOfflinePdfBytes(501), policy('checksum_mismatch'));

    // A changed manifest resets the library instead of trusting it.
    final manifest = File('${root.path}/manifest.enc');
    final m = manifest.readAsBytesSync();
    m[m.length - 1] ^= 1;
    manifest.writeAsBytesSync(m);
    OfflineMediaManager.clearMemory();
    await OfflineMediaManager.init();
    expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
    expect(files(), isEmpty);
    expect(await storage.read(key: _keyName), isNull);
  });

  test('after a restart without network the PDF opens, but nobody is logged in', () async {
    await download();
    await restartOffline();
    expect(SessionManager.isLoggedIn.value, isFalse);
    expect(OfflineMediaManager.activeLicensesForCurrentUser.single.title, 'Fixture PDF offline');
    expect(OfflineMediaManager.openOfflinePdfBytes(501), pdf);
    // Nothing else is allowed without a verified session.
    await expectLater(download(), policy('unauthenticated'));
    await expectLater(OfflineMediaManager.syncPendingEvents(), policy('unauthenticated'));
    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(
        501,
        now: serverNow.add(const Duration(days: 7, minutes: 1)),
      ),
      policy('license_expired'),
    );
  });

  test('moving the clock back never extends the license past the latest time seen', () async {
    await download();
    final seen = serverNow.add(const Duration(days: 3));
    OfflineMediaManager.openOfflinePdfBytes(501, now: seen);
    OfflineMediaManager.openOfflinePdfBytes(501, now: seen.subtract(const Duration(minutes: 4)));
    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(501, now: seen.subtract(const Duration(minutes: 8))),
      policy('clock_rollback_detected'),
    );
    // The latest time survives a restart.
    await restartOffline();
    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(501, now: seen.subtract(const Duration(hours: 1))),
      policy('clock_rollback_detected'),
    );
    final expiry = serverNow.add(const Duration(days: 7));
    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(501, now: expiry),
      policy('license_expired'),
    );
    // Once the phone saw the expiry, setting the clock back cannot reopen it.
    expect(
      () => OfflineMediaManager.checkLicense(501, now: expiry.subtract(const Duration(minutes: 3))),
      policy('license_expired'),
    );
    expect(
      () => OfflineMediaManager.checkLicense(501, now: expiry.subtract(const Duration(hours: 1))),
      policy('clock_rollback_detected'),
    );
    // A clock set before the server time of the download is refused too.
    OfflineMediaManager.clearMemory();
    await root.delete(recursive: true);
    loginAs(101);
    offline = false;
    await download();
    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(501, now: serverNow.subtract(const Duration(days: 1))),
      policy('clock_rollback_detected'),
    );
  });

  test('a clock that ran ahead is corrected by the next server time', () async {
    await download();
    final ahead = DateTime.now().toUtc().add(const Duration(days: 30));
    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(501, now: ahead),
      policy('license_expired'),
    );
    // The clock is set right again: everything looks rolled back.
    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(501),
      policy('clock_rollback_detected'),
    );
    final original = adapter.respond;
    adapter.respond = (r) => r.path == '/lms/offline/licenses'
        ? ResponseBody.fromString(
            jsonEncode({'success': true, 'data': {'licenses': []}}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
              'date': [HttpDate.format(DateTime.now().toUtc())],
            },
          )
        : original(r);
    // Opening Unduhan online asks the server.
    await OfflineMediaManager.reconcileWithServer();
    expect(OfflineMediaManager.openOfflinePdfBytes(501), pdf);
    // The correction is saved.
    await restartOffline();
    expect(OfflineMediaManager.openOfflinePdfBytes(501), pdf);
  });

  test('a temporary network failure deletes nothing', () async {
    await download();
    offline = true;
    final pending = OfflineMediaManager.queueReadingProgress(materialId: 501, pageNumber: 1, pageCount: 2);
    await expectLater(download(), policy('network'));
    await expectLater(OfflineMediaManager.syncPendingEvents(), policy('network'));
    expect(OfflineMediaManager.openOfflinePdfBytes(501), pdf);
    expect(OfflineMediaManager.pendingEventsForCurrentUser.single.eventId, pending.eventId);
    expect(await storage.read(key: _keyName), isNotNull);
  });

  test('logout deletes files, manifest and key', () async {
    await download();
    await SessionManager.logout(revoke: false);
    expect(files(), isEmpty);
    expect(await storage.read(key: _keyName), isNull);
    expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
  });

  test('logout asks the server to free the licenses of this phone without waiting', () async {
    await download();
    final revoked = <String>[];
    adapter.respond = (r) {
      revoked.add('${r.path} ${r.headers['Authorization']}');
      return Completer<ResponseBody>().future; // the server never answers
    };
    await SessionManager.logout(revoke: false).timeout(const Duration(seconds: 2));
    await pumpEventQueue();
    expect(revoked, ['/lms/offline/licenses/$_licenseId/revoke Bearer $_token']);
    expect(files(), isEmpty);
    expect(SessionManager.isLoggedIn.value, isFalse);
  });

  test('a 401 ends the session and deletes the library', () async {
    await download();
    adapter.respond = (r) => jsonBody({'message': 'Unauthenticated.'}, 401);
    await expectLater(download(), policy('unauthenticated'));
    for (var i = 0; i < 50 && files().isNotEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(files(), isEmpty);
    expect(await storage.read(key: _keyName), isNull);
    expect(SessionManager.isLoggedIn.value, isFalse);
  });

  test('another account on this phone cannot open the previous library', () async {
    await download();
    OfflineMediaManager.clearMemory();
    FlutterSecureStorage.setMockInitialValues({
      'vbat_auth_token': 'token-of-b',
      _keyName: (await storage.read(key: _keyName))!,
    });
    loginAs(202, token: 'token-of-b');
    await OfflineMediaManager.init();
    expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
    expect(() => OfflineMediaManager.openOfflinePdfBytes(501), policy('license_not_found'));
    expect(files(), isEmpty);
    expect(await storage.read(key: _keyName), isNull);
  });

  test('a download response after logout cannot fill the library again', () async {
    final gate = Completer<ResponseBody>();
    final original = adapter.respond;
    adapter.respond = (r) => r.path.endsWith('/file') ? gate.future : original(r);
    final pending = download();
    while (!adapter.requests.any((r) => r.path.endsWith('/file'))) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    await OfflineMediaManager.clearForSession();
    loginAs(null, token: null);
    gate.complete(ResponseBody.fromBytes(pdf, 200));
    await expectLater(pending, policy('session_changed'));
    expect(files(), isEmpty);
  });

  test('a killed download or manifest write leaves a working library and no leftovers', () async {
    await download();
    final kept = pdfFile();
    for (final leftover in ['pdf-501-deadbeef.enc.part', 'pdf-777-cafebabe.enc', 'manifest.enc.part']) {
      File('${root.path}/$leftover').writeAsBytesSync([1, 2, 3]);
    }
    await restartOffline();
    expect(files()..sort(), [kept, 'manifest.enc']..sort());
    expect(OfflineMediaManager.openOfflinePdfBytes(501), pdf);

    // The process dies in the middle of writing the new manifest.
    loginAs(101);
    offline = false;
    OfflineVault.writer = (f, b) {
      f.writeAsBytesSync(b.take(10).toList());
      if (f.path.contains('manifest')) {
        throw const FileSystemException('killed');
      }
      f.writeAsBytesSync(b, flush: true);
    };
    await expectLater(download(), policy('storage_failed'));
    OfflineVault.writer = (f, b) => f.writeAsBytesSync(b, flush: true);
    expect(files()..sort(), [kept, 'manifest.enc']..sort());
    await restartOffline();
    expect(OfflineMediaManager.openOfflinePdfBytes(501), pdf);
  });

  test('full storage, a file over 10 MiB, the quota and a third device each explain themselves', () async {
    OfflineVault.writer = (f, b) => throw FileSystemException(
      'write',
      f.path,
      const OSError('No space left on device', 28),
    );
    await expectLater(
      download(),
      throwsA(isA<OfflinePolicyException>()
          .having((e) => e.code, 'code', 'storage_full')
          .having((e) => e.message, 'message', contains('Penyimpanan perangkat penuh'))),
    );
    expect(files(), isEmpty);
    OfflineVault.writer = (f, b) => f.writeAsBytesSync(b, flush: true);

    license['size_bytes'] = 11 * 1024 * 1024;
    adapter.requests.clear();
    await expectLater(
      download(),
      throwsA(isA<OfflinePolicyException>()
          .having((e) => e.code, 'code', 'file_too_large')
          .having((e) => e.message, 'message', contains('10 MB'))),
    );
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(adapter.requests.where((r) => r.path.endsWith('/file')), isEmpty);
    expect(adapter.requests.where((r) => r.path.endsWith('/$_licenseId/revoke')), hasLength(1));

    const quota = 'Kuota penyimpanan offline perangkat telah penuh. Hapus materi offline lain terlebih dahulu.';
    const devices = 'Batas maksimal perangkat offline (2 perangkat) telah tercapai.';
    for (final (status, message) in [(422, quota), (409, devices)]) {
      adapter.respond = (r) => jsonBody({'message': message}, status);
      await expectLater(
        download(),
        throwsA(isA<OfflinePolicyException>().having((e) => e.message, 'message', message)),
      );
    }
  });

  test('reading events sync by themselves when the network returns, in order, once; rejections stay visible', () async {
    await download();
    offline = true;
    final queued = [
      for (final (page, confirm) in [(1, false), (2, false), (2, true)])
        OfflineMediaManager.queueReadingProgress(
          materialId: 501,
          pageNumber: page,
          pageCount: 2,
          confirmRead: confirm,
          occurredAt: DateTime(2027, 1, 5, 23, 59),
        ),
    ];
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(OfflineMediaManager.pendingEventsForCurrentUser, hasLength(3));
    expect(syncBodies, isEmpty);

    offline = false;
    adapter.respond = (r) {
      if (r.path != '/lms/offline/sync') return jsonBody({}, 404);
      final body = r.data as Map;
      syncBodies.add(body);
      final events = body['events'] as List;
      return jsonBody({
        'success': true,
        'data': {
          'results': [
            for (final e in events)
              e['sequence'] == 2
                  ? {
                      'event_id': e['event_id'],
                      'status': 'rejected',
                      'reason': 'invalid_page_or_completion_order',
                      'message': 'Nomor halaman bacaan melebihi jumlah halaman dokumen.',
                    }
                  : {'event_id': e['event_id'], 'status': 'accepted'},
          ],
        },
      });
    };
    // What login and resume call; two at once still send one request.
    await Future.wait([
      OfflineMediaManager.syncWhenOnline(),
      OfflineMediaManager.syncPendingEvents(),
    ]);
    expect(syncBodies, hasLength(1));
    final sent = syncBodies.single['events'] as List;
    expect(sent.map((e) => e['sequence']), [1, 2, 3]);
    expect(sent.map((e) => e['event_id']), queued.map((e) => e.eventId));
    expect(sent.map((e) => e['event_id']).toSet(), hasLength(3));
    for (final e in sent) {
      expect(e['event_type'], 'reading_progress');
      expect(e['license_id'], _licenseId);
      expect(e['event_id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
      expect(e['occurred_at'], endsWith('Z'));
      expect(
        DateTime.parse(e['occurred_at']).isAtSameMomentAs(DateTime(2027, 1, 5, 23, 59)),
        isTrue,
      );
    }
    expect(sent.last['confirm_read'], isTrue);
    expect(OfflineMediaManager.pendingEventsForCurrentUser, isEmpty);
    expect(
      OfflineMediaManager.rejectedEventsForCurrentUser.single.message,
      'Nomor halaman bacaan melebihi jumlah halaman dokumen.',
    );

    // A rejected event is never sent again, and the next one follows the accepted ones.
    await OfflineMediaManager.syncWhenOnline();
    expect(syncBodies, hasLength(1));
    final next = OfflineMediaManager.queueReadingProgress(materialId: 501, pageNumber: 1, pageCount: 2);
    expect(next.sequence, 4);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(syncBodies, hasLength(2));
    expect((syncBodies.last['events'] as List).single['event_id'], next.eventId);

    // A request the server refuses as a whole is shown as rejected, not retried.
    adapter.respond = (r) => jsonBody({'message': 'The events field is invalid.'}, 422);
    OfflineMediaManager.queueReadingProgress(materialId: 501, pageNumber: 2, pageCount: 2);
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(OfflineMediaManager.pendingEventsForCurrentUser, isEmpty);
    expect(OfflineMediaManager.rejectedEventsForCurrentUser, hasLength(2));
  });

  test('upgrading from the current app or an older vault starts clean', () async {
    SharedPreferences.setMockInitialValues({
      'lms_offline_pdf_licenses_v1': '[]',
      'encrypted_offline_manifests': '[]',
      'vbat_device_id': 'vbat-0123456789abcdef0123456789abcdef',
    });
    final legacy = Directory('${temp.path}/lms-offline-v2')..createSync();
    File('${legacy.path}/manifest.enc').writeAsBytesSync([9, 9, 9]);
    FlutterSecureStorage.setMockInitialValues({
      'vbat_auth_token': _token,
      'lms_offline_key_v2': base64Encode(List.filled(32, 7)),
    });
    OfflineMediaManager.currentDeviceId = 'vbat-device-default';
    await OfflineMediaManager.init();
    expect(OfflineMediaManager.currentDeviceId, 'vbat-0123456789abcdef0123456789abcdef');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('lms_offline_pdf_licenses_v1'), isNull);
    expect(legacy.existsSync(), isFalse);
    expect(await storage.read(key: 'lms_offline_key_v2'), isNull);

    // A manifest of another format in the current folder resets the library.
    OfflineMediaManager.currentDeviceId = 'device-fixture';
    await OfflineVault.loadKey(create: true);
    OfflineVault.write('manifest.enc', utf8.encode(jsonEncode({'v': 2, 'items': []})));
    await OfflineMediaManager.init();
    expect(files(), isEmpty);
    await download();
    expect(OfflineMediaManager.openOfflinePdfBytes(501), pdf);
  });

  testWidgets('the offline reader queues the last page and the confirmation', (tester) async {
    final stored = (await tester.runAsync(download))!;
    loginAs(null, token: null); // read offline, so nothing is sent
    final bytes = (await tester.runAsync(() async => OfflineMediaManager.openOfflinePdfBytes(501)))!;
    await tester.pumpWidget(
      MaterialApp(
        home: OfflinePdfReader(
          license: stored,
          bytes: bytes,
          viewerBuilder: (_, onPage) => TextButton(
            onPressed: () => onPage(2),
            child: const Text('Halaman terakhir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Halaman terakhir'));
    await tester.pump();
    await tester.tap(find.text('Saya sudah selesai membaca'));
    await tester.pump();
    final events = OfflineMediaManager.pendingEventsForCurrentUser;
    expect(events.map((e) => e.pageNumber), [2, 2]);
    expect(events.last.confirmRead, isTrue);
    expect(find.text('Konfirmasi tersimpan dan dikirim saat online.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Unduhan opens from the app without a verified session', (tester) async {
    await tester.runAsync(download);
    await tester.runAsync(restartOffline);
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // The login page, where a refused start ends, leads to the saved PDFs.
    AppRouter.router.go('/login');
    await tester.pumpWidget(MaterialApp.router(routerConfig: AppRouter.router));
    await tester.pump();
    await tester.ensureVisible(find.text('Buka bacaan offline'));
    await tester.tap(find.text('Buka bacaan offline'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(OfflineDownloadsPage), findsOneWidget);
    expect(find.textContaining('Fixture PDF offline'), findsOneWidget);
    expect(SessionManager.isLoggedIn.value, isFalse);
    // The bar measures against the server quota, and the 24-hour rule is told.
    expect(find.textContaining('dari 100 MB dipakai'), findsOneWidget);
    expect(find.textContaining('kembali online dalam 24 jam'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('going on as a guest warns before it deletes the downloads', (tester) async {
    await tester.runAsync(download);
    await tester.runAsync(restartOffline);
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    AppRouter.router.go('/login');
    await tester.pumpWidget(MaterialApp.router(routerConfig: AppRouter.router));
    await tester.pump();

    Future<void> tapGuest() async {
      await tester.ensureVisible(find.text('Masuk sebagai tamu'));
      await tester.tap(find.text('Masuk sebagai tamu'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    await tapGuest();
    expect(find.text('Hapus bacaan offline?'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(files(), isNotEmpty);
    expect(OfflineMediaManager.activeLicensesForCurrentUser, hasLength(1));

    await tapGuest();
    await tester.tap(find.text('Hapus dan lanjut'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    expect(files(), isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 30)); // timers of the home page
  });
}
