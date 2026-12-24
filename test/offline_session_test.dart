import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/offline_vault.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

const _device = 'device-fixture';

/// A server that counts active licenses per device against a quota, like
/// `LmsOfflineService::issueLicense`, and refuses tokens it revoked.
class _Server {
  final Uint8List pdf;
  final int quota;
  final active = <String, int>{}; // license id -> material id
  final owners = <String, int>{}; // license id -> user id
  final refused = <String>{};
  final revoked = <String>{}; // license ids an admin revoked
  final syncedEvents = <Map>[];
  final users = <String, int>{}; // token -> user id
  var offline = false;

  _Server(this.pdf, this.quota);

  String id(int material) =>
      '00000000-0000-4000-8000-${material.toString().padLeft(12, '0')}';

  FutureOr<ResponseBody> respond(RequestOptions r) {
    if (offline) {
      throw DioException.connectionError(requestOptions: r, reason: 'offline');
    }
    final token = r.headers['Authorization'].toString().replaceFirst('Bearer ', '');
    if (refused.contains(token) || !users.containsKey(token)) {
      return jsonBody({'message': 'Unauthenticated.'}, 401);
    }
    final user = users[token]!;
    if (r.path == '/auth/me') return jsonBody(profile(user));
    final issue = RegExp(r'^/lms/materials/(\d+)/offline-license$').firstMatch(r.path);
    if (issue != null) {
      final material = int.parse(issue.group(1)!);
      if ((active.length + 1) * pdf.length > quota) {
        return jsonBody({
          'message': 'Kuota penyimpanan offline perangkat telah penuh. Hapus materi offline lain terlebih dahulu.',
        }, 422);
      }
      active[id(material)] = material;
      owners[id(material)] = user;
      final now = DateTime.now().toUtc();
      return jsonBody({
        'success': true,
        'data': {
          'license_id': id(material),
          'user_id': user,
          'device_id': _device,
          'material_id': material,
          'source_hash': sha256.convert(pdf).toString(),
          'material_revision': 1,
          'size_bytes': pdf.length,
          'page_count': 2,
          'last_sequence': 0,
          'issued_at': now.toIso8601String(),
          'expires_at': now.add(const Duration(days: 7)).toIso8601String(),
          'status': 'active',
        },
      }, 201);
    }
    if (r.path.endsWith('/file')) return ResponseBody.fromBytes(pdf, 200);
    final revoke = RegExp(r'^/lms/offline/licenses/([0-9a-f-]+)/revoke$').firstMatch(r.path);
    if (revoke != null) {
      active.remove(revoke.group(1));
      return jsonBody({'success': true, 'data': {}});
    }
    if (r.path == '/lms/offline/licenses') {
      expect(r.queryParameters['device_id'], _device);
      return jsonBody({
        'success': true,
        'data': {
          'quota_bytes': quota,
          'licenses': [
            for (final e in active.entries)
              if (owners[e.key] == user)
              {
                'license_id': e.key,
                'device_id': _device,
                'material_id': e.value,
                'status': revoked.contains(e.key) ? 'revoked' : 'active',
              },
          ],
        },
      });
    }
    if (r.path == '/lms/offline/sync') {
      final events = (r.data as Map)['events'] as List;
      syncedEvents.addAll(events.cast<Map>());
      return jsonBody({
        'success': true,
        'data': {
          'results': [
            for (final e in events) {'event_id': e['event_id'], 'status': 'accepted'},
          ],
        },
      });
    }
    return jsonBody({'success': true, 'data': {}});
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late _Server server;
  late FixtureAdapter adapter;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({'vbat_auth_token': 'token-a'});
    SharedPreferences.setMockInitialValues({});
    temp = Directory.systemTemp.createTempSync('vbat-offline-session-');
    OfflineMediaManager.storageRootOverride = Directory('${temp.path}/lms-offline-v3');
    OfflineMediaManager.currentDeviceId = _device;
    OfflineVault.writer = (f, b) => f.writeAsBytesSync(b, flush: true);
    final pdf = File('test/fixtures/b08-reader.pdf').readAsBytesSync();
    // Room for 9 downloads, like 9 PDFs of about 10 MB in 100 MiB.
    server = _Server(pdf, pdf.length * 9 + pdf.length ~/ 2);
    server.users['token-a'] = 101;
    adapter = FixtureAdapter(server.respond);
    Dio dio(BaseOptions options) => Dio(options)..httpClientAdapter = adapter;
    SessionManager.dioFactoryOverride = dio;
    OfflineMediaManager.dioOverride = dio(
      BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'),
    );
    await OfflineMediaManager.clearForSession();
    await SessionManager.initSession();
    expect(SessionManager.userId, 101);
  });

  tearDown(() async {
    server.offline = true;
    await SessionManager.logout(revoke: false);
    OfflineMediaManager.clearMemory();
    OfflineMediaManager.storageRootOverride = null;
    OfflineMediaManager.dioOverride = null;
    SessionManager.dioFactoryOverride = null;
    if (temp.existsSync()) temp.deleteSync(recursive: true);
  });

  Future<void> download(int material) => OfflineMediaManager.downloadLicensedPdf(
    materialId: material,
    title: 'PDF $material',
  );

  /// The app starts without a signal: the session stays unverified and only
  /// the offline library is readable.
  Future<void> restartWithoutSignal() async {
    OfflineMediaManager.clearMemory();
    server.offline = true;
    await SessionManager.initSession();
    await OfflineMediaManager.init();
    expect(SessionManager.isLoggedIn.value, isFalse);
    server.offline = false;
  }

  Future<bool> signIn(String token) =>
      SessionManager.saveSession(token: token, name: '', email: '');

  Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 50));

  test('the same account signing in again keeps its downloads and sends its unsent reading', () async {
    for (final m in [1, 2]) {
      await download(m);
    }
    await restartWithoutSignal();
    OfflineMediaManager.queueReadingProgress(materialId: 1, pageNumber: 2, pageCount: 2);

    server.users['token-a2'] = 101;
    expect(await signIn('token-a2'), isTrue);
    await settle();

    expect(OfflineMediaManager.activeLicensesForCurrentUser.map((l) => l.materialId), unorderedEquals([1, 2]));
    expect(OfflineMediaManager.openOfflinePdfBytes(1), server.pdf);
    expect(server.syncedEvents, hasLength(1));
    expect(OfflineMediaManager.pendingEventsForCurrentUser, isEmpty);
    expect(server.active, hasLength(2));

    // The library now belongs to the new token, also after another restart.
    await restartWithoutSignal();
    expect(OfflineMediaManager.openOfflinePdfBytes(2), server.pdf);
  });

  test('another account frees the previous licenses with the old token and drops its reading', () async {
    for (final m in [1, 2]) {
      await download(m);
    }
    await restartWithoutSignal();
    OfflineMediaManager.queueReadingProgress(materialId: 1, pageNumber: 2, pageCount: 2);

    server.users['token-b'] = 202;
    expect(await signIn('token-b'), isTrue);
    await settle();

    expect(server.active, isEmpty);
    final revokes = adapter.requests.where((r) => r.path.endsWith('/revoke'));
    expect(revokes.map((r) => r.headers['Authorization']).toSet(), {'Bearer token-a'});
    expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
    expect(server.syncedEvents, isEmpty);
    expect(OfflineMediaManager.pendingEventsForCurrentUser, isEmpty);
  });

  test('going on as a guest from an unverified start frees the licenses', () async {
    for (final m in [1, 2]) {
      await download(m);
    }
    await restartWithoutSignal();
    await SessionManager.logout();
    await settle();
    expect(server.active, isEmpty);
    expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
  });

  test('sign-in does not wait for the license check, and a late answer touches no other account', () async {
    for (final m in [1, 2]) {
      await download(m);
    }
    // The phone lost its copy of material 2; the server still counts it.
    final lost = server.id(2);
    final gate = Completer<void>();
    adapter.respond = (r) async {
      if (r.path == '/lms/offline/licenses') await gate.future;
      return server.respond(r);
    };
    server.refused.add('token-a');
    await expectLater(download(3), throwsA(isA<OfflinePolicyException>()));
    await settle();
    server.refused.remove('token-a');

    // The server is slow to list the licenses, but the sign-in is done.
    server.users['token-a2'] = 101;
    expect(await signIn('token-a2').timeout(const Duration(seconds: 2)), isTrue);
    expect(server.active, contains(lost));

    // The account changes before the slow answer arrives.
    await SessionManager.logout(revoke: false);
    server.users['token-b'] = 202;
    expect(await signIn('token-b'), isTrue);
    await settle();
    final before = adapter.requests.where((r) => r.path.endsWith('/revoke')).length;
    gate.complete();
    await settle();
    // The answer meant for the previous session revokes nothing for this one.
    expect(adapter.requests.where((r) => r.path.endsWith('/revoke')).length, before);
  });

  test('after a 401 the next sign-in frees the lost licenses, so the quota allows a new download', () async {
    for (var m = 1; m <= 9; m++) {
      await download(m);
    }
    // The quota is full, as on the server.
    await expectLater(
      download(10),
      throwsA(isA<OfflinePolicyException>().having((e) => e.message, 'message', contains('Kuota'))),
    );

    // The session is revoked elsewhere; the next request is refused.
    server.refused.add('token-a');
    await expectLater(download(10), throwsA(isA<OfflinePolicyException>()));
    await settle();
    expect(SessionManager.isLoggedIn.value, isFalse);
    expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
    expect(server.active, hasLength(9)); // a refused token cannot free them

    server.users['token-a2'] = 101;
    expect(await signIn('token-a2'), isTrue);
    await settle();
    expect(server.active, isEmpty);
    await download(10);
    expect(server.active, hasLength(1));
    expect(OfflineMediaManager.activeLicensesForCurrentUser.single.materialId, 10);
  });

  test('a license the server revoked stops opening once the phone hears of it', () async {
    for (final m in [1, 2]) {
      await download(m);
    }
    // An admin removes this phone's access to material 1, as
    // `LmsOfflineService::revokeDevice` or `revokeLicense` do.
    server.revoked.add(server.id(1));

    // Opening Unduhan online asks the server for the list.
    await OfflineMediaManager.reconcileWithServer();

    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(1),
      throwsA(isA<OfflinePolicyException>()),
    );
    expect(OfflineMediaManager.activeLicensesForCurrentUser.map((l) => l.materialId), [2]);
    expect(OfflineMediaManager.openOfflinePdfBytes(2), server.pdf);
    // A revoked license is not revoked again.
    expect(adapter.requests.where((r) => r.path.endsWith('/revoke')), isEmpty);

    // It stays closed after a restart without a signal.
    await restartWithoutSignal();
    expect(
      () => OfflineMediaManager.openOfflinePdfBytes(1),
      throwsA(isA<OfflinePolicyException>()),
    );
    expect(OfflineMediaManager.openOfflinePdfBytes(2), server.pdf);
  });
}
