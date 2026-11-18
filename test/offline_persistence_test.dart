import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/features/notifikasi/presentation/pages/notification_page.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/offline_library_page.dart';
import 'auth_session_test.dart' show FixtureAdapter, jsonBody;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late Uint8List bytes;
  late FixtureAdapter adapter;
  late Map<String, dynamic> licence;
  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({
      'vbat_auth_token': 'fixture-offline-token',
    });
    SharedPreferences.setMockInitialValues({});
    root = Directory.systemTemp.createTempSync('vbat-offline-v2-');
    OfflineMediaManager.clearMemory();
    OfflineMediaManager.storageRootOverride = root;
    OfflineMediaManager.currentDeviceId = 'device-fixture';
    SessionManager.currentToken = 'fixture-offline-token';
    SessionManager.userId = 101;
    SessionManager.isLoggedIn.value = true;
    bytes = File('test/fixtures/b08-reader.pdf').readAsBytesSync();
    licence = {
      'license_id': '11111111-1111-4111-8111-111111111111',
      'user_id': 101,
      'device_id': 'device-fixture',
      'material_id': 501,
      'source_hash': sha256.convert(bytes).toString(),
      'material_revision': 3,
      'size_bytes': bytes.length,
      'page_count': 2,
      'last_sequence': 0,
      'issued_at': DateTime.now().toUtc().toIso8601String(),
      'expires_at': DateTime.now()
          .toUtc()
          .add(const Duration(days: 7))
          .toIso8601String(),
      'status': 'active',
    };
    adapter = FixtureAdapter((r) {
      expect(r.headers['Authorization'], 'Bearer fixture-offline-token');
      if (r.path.endsWith('/offline-license')) {
        expect(
          (r.data as Map)['request_id'],
          matches(RegExp(r'^[0-9a-f-]{36}$')),
        );
        expect((r.data as Map)['platform'], 'unknown');
        return jsonBody({'success': true, 'data': licence});
      }
      if (r.path.endsWith('/file')) {
        expect(r.followRedirects, false);
        return ResponseBody.fromBytes(
          bytes,
          200,
          headers: {
            'x-lms-sha256': [licence['source_hash']],
          },
        );
      }
      if (r.path == '/lms/offline/sync') {
        final events = (r.data as Map)['events'] as List;
        for (final e in events) {
          expect(e['event_id'], matches(RegExp(r'^[0-9a-f-]{36}$')));
          expect(e['event_type'], 'reading_progress');
          expect(e['license_id'], licence['license_id']);
          expect(e['page'], 2);
          expect(e.containsKey('page_number'), false);
        }
        return jsonBody({
          'success': true,
          'data': {
            'results': events
                .map((e) => {'event_id': e['event_id'], 'status': 'accepted'})
                .toList(),
            'accepted_count': events.length,
            'rejected_count': 0,
          },
        });
      }
      if (r.path.endsWith('/renew')) return jsonBody({'success': false}, 503);
      return jsonBody({'success': false}, 404);
    });
    OfflineMediaManager.dioOverride = Dio(
      BaseOptions(baseUrl: 'https://api.vbat.test/api/v1'),
    )..httpClientAdapter = adapter;
  });
  tearDown(() async {
    OfflineMediaManager.clearMemory();
    if (await root.exists()) await root.delete(recursive: true);
    OfflineMediaManager.storageRootOverride = null;
    OfflineMediaManager.dioOverride = null;
    SessionManager.currentToken = null;
    SessionManager.userId = null;
    SessionManager.isLoggedIn.value = false;
  });
  Future<void> download() => OfflineMediaManager.downloadLicensedPdf(
    materialId: 501,
    title: 'Fixture PDF offline',
  );
  test(
    'canonical contract, encrypted bytes and queued events survive restart without granting API login',
    () async {
      await download();
      final path = OfflineMediaManager.getLicenseForMaterial(
        501,
      )!.localFilePath!;
      expect(
        File(path).readAsBytesSync().take(5).toList(),
        isNot(bytes.take(5).toList()),
      );
      OfflineMediaManager.queueReadingProgress(
        materialId: 501,
        pageNumber: 2,
        pageCount: 2,
        scrollRatio: 1,
        activeSecondsDelta: 0,
      );
      OfflineMediaManager.clearMemory();
      SessionManager.currentToken = null;
      SessionManager.userId = null;
      SessionManager.isLoggedIn.value = false;
      await OfflineMediaManager.init();
      expect(SessionManager.isLoggedIn.value, false);
      expect(
        OfflineMediaManager.activeLicensesForCurrentUser.single.title,
        'Fixture PDF offline',
      );
      expect(OfflineMediaManager.openOfflinePdfBytes(501), bytes);
      expect(
        OfflineMediaManager.pendingEventsForCurrentUser.single.sequence,
        1,
      );
      SessionManager.currentToken = 'fixture-offline-token';
      SessionManager.userId = 101;
      SessionManager.isLoggedIn.value = true;
      final result = await OfflineMediaManager.syncPendingEvents();
      expect(result.acceptedCount, 1);
      OfflineMediaManager.clearMemory();
      await OfflineMediaManager.init();
      expect(OfflineMediaManager.pendingEventsForCurrentUser, isEmpty);
    },
  );
  test(
    'foreign token cannot restore vault; logout clears encrypted files and metadata',
    () async {
      await download();
      OfflineMediaManager.clearMemory();
      FlutterSecureStorage.setMockInitialValues({
        'vbat_auth_token': 'different-token',
      });
      SessionManager.currentToken = 'different-token';
      SessionManager.userId = 202;
      await OfflineMediaManager.init();
      expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
      await OfflineMediaManager.clearForSession();
      expect(root.existsSync(), false);
    },
  );
  test(
    'download response arriving after logout cannot repopulate the vault',
    () async {
      final gate = Completer<ResponseBody>();
      final original = adapter.respond;
      adapter.respond = (r) =>
          r.path.endsWith('/file') ? gate.future : original(r);
      final pending = download();
      while (!adapter.requests.any((r) => r.path.endsWith('/file'))) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      await OfflineMediaManager.clearForSession();
      SessionManager.isLoggedIn.value = false;
      SessionManager.userId = null;
      gate.complete(ResponseBody.fromBytes(bytes, 200));
      await expectLater(pending, throwsA(isA<OfflinePolicyException>()));
      expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
    },
  );
  testWidgets(
    'offline reader queues end-page and explicit confirmation; library exposes actual download',
    (tester) async {
      await tester.runAsync(download);
      await tester.pumpWidget(
        MaterialApp(
          home: OfflinePdfPage(
            materialId: 501,
            viewerBuilder: (bytes, onPage) => TextButton(
              onPressed: () => onPage(2),
              child: const Text('Halaman terakhir fixture'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Halaman terakhir fixture'));
      await tester.pump();
      await tester.tap(find.text('Saya sudah selesai membaca'));
      await tester.pump();
      expect(
        OfflineMediaManager.pendingEventsForCurrentUser.last.confirmRead,
        true,
      );
      expect(find.text('Konfirmasi menunggu sinkronisasi.'), findsOneWidget);
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'offline library reflows in light and dark at 390 and 820 with large text; actions report failures and delete local file',
    (tester) async {
      final cfg = File('.dart_tool/package_config.json');
      final packages = jsonDecode(cfg.readAsStringSync())['packages'] as List;
      final rootUri = cfg.absolute.uri.resolve(
        packages.singleWhere((p) => p['name'] == 'flutter')['rootUri']
            as String,
      );
      for (final font in {
        'Roboto': 'Roboto-Regular.ttf',
        'MaterialIcons': 'MaterialIcons-Regular.otf',
      }.entries) {
        final f = File.fromUri(
          Uri.parse(
            '$rootUri/',
          ).resolve('../../bin/cache/artifacts/material_fonts/${font.value}'),
        );
        if (f.existsSync()) {
          await (FontLoader(font.key)..addFont(
                Future.value(ByteData.sublistView(f.readAsBytesSync())),
              ))
              .load();
        }
      }
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.runAsync(download);
      for (final dark in [false, true]) {
        for (final width in [390.0, 820.0]) {
          tester.view.physicalSize = Size(width, 1100);
          final key = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: key,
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
                home: OfflineLibraryPage(key: UniqueKey()),
              ),
            ),
          );
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pumpAndSettle();
          expect(find.text('Fixture PDF offline'), findsOneWidget);
          expect(tester.takeException(), null);
          if (width == 390) {
            await tester.runAsync(() async {
              final boundary =
                  key.currentContext!.findRenderObject()
                      as RenderRepaintBoundary;
              final image = await boundary.toImage();
              final raw = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              Directory('docs/lms/screenshots').createSync(recursive: true);
              File(
                'docs/lms/screenshots/B11-offline-${dark ? 'dark' : 'light'}.png',
              ).writeAsBytesSync(raw!.buffer.asUint8List());
              image.dispose();
            });
          }
        }
      }
      await tester.ensureVisible(find.text('Perbarui lisensi'));
      await tester.tap(find.text('Perbarui lisensi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Belum berhasil.'), findsOneWidget);
      await tester.ensureVisible(find.text('Hapus dari perangkat'));
      await tester.tap(find.text('Hapus dari perangkat'));
      await tester.pumpAndSettle();
      expect(find.text('Fixture PDF offline'), findsNothing);
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets(
    'push opt-in without Firebase configuration reports unavailable without inventing a token',
    (tester) async {
      PushNotificationService.dioOverride = OfflineMediaManager.dioOverride;
      await tester.pumpWidget(const MaterialApp(home: NotificationPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Aktifkan notifikasi push'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Push belum tersedia.'), findsOneWidget);
      expect(
        adapter.requests.where((r) => r.path.contains('/push-token')),
        isEmpty,
      );
      expect(tester.takeException(), null);
      await tester.pumpWidget(const SizedBox.shrink());
      PushNotificationService.dioOverride = null;
    },
  );
  test(
    'a rejected event does not force every future reading event out of sequence',
    () async {
      await download();
      OfflineMediaManager.queueReadingProgress(
        materialId: 501,
        pageNumber: 2,
        pageCount: 2,
        scrollRatio: 1,
        activeSecondsDelta: 0,
      );
      final original = adapter.respond;
      adapter.respond = (r) {
        if (r.path == '/lms/offline/sync') {
          final event = ((r.data as Map)['events'] as List).single;
          return jsonBody({
            'success': true,
            'data': {
              'results': [
                {
                  'event_id': event['event_id'],
                  'status': 'rejected',
                  'reason': 'clock_skew_exceeded',
                },
              ],
            },
          });
        }
        return original(r);
      };
      await OfflineMediaManager.syncPendingEvents();
      expect(OfflineMediaManager.rejectedEventsForCurrentUser.length, 1);
      final next = OfflineMediaManager.queueReadingProgress(
        materialId: 501,
        pageNumber: 2,
        pageCount: 2,
        scrollRatio: 1,
        activeSecondsDelta: 0,
      );
      expect(next.sequence, 1);
      adapter.respond = original;
      expect((await OfflineMediaManager.syncPendingEvents()).acceptedCount, 1);
    },
  );
  test(
    'small clock rollbacks cannot accumulate beyond the last observed time',
    () async {
      await download();
      final seen = DateTime.parse(
        licence['issued_at'] as String,
      ).add(const Duration(days: 3));
      OfflineMediaManager.openOfflinePdfBytes(501, now: seen);
      OfflineMediaManager.openOfflinePdfBytes(
        501,
        now: seen.subtract(const Duration(minutes: 4)),
      );
      expect(
        () => OfflineMediaManager.openOfflinePdfBytes(
          501,
          now: seen.subtract(const Duration(minutes: 8)),
        ),
        throwsA(
          isA<OfflinePolicyException>().having(
            (e) => e.code,
            'code',
            'clock_rollback_detected',
          ),
        ),
      );
    },
  );
  test(
    'a renewal response after logout cannot restore the previous account license',
    () async {
      await download();
      final gate = Completer<ResponseBody>();
      final original = adapter.respond;
      adapter.respond = (r) =>
          r.path.endsWith('/renew') ? gate.future : original(r);
      final pending = OfflineMediaManager.renewPdfLicense(501);
      while (!adapter.requests.any((r) => r.path.endsWith('/renew'))) {
        await Future<void>.delayed(const Duration(milliseconds: 1));
      }
      await OfflineMediaManager.clearForSession();
      SessionManager.isLoggedIn.value = false;
      SessionManager.userId = null;
      gate.complete(jsonBody({'success': true, 'data': licence}));
      await expectLater(
        pending,
        throwsA(
          isA<OfflinePolicyException>().having(
            (e) => e.code,
            'code',
            'session_changed',
          ),
        ),
      );
      expect(OfflineMediaManager.activeLicensesForCurrentUser, isEmpty);
    },
  );
}
