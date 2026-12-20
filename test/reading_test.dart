import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/reading_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/bloc/reading_controller.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/ebook_page.dart';
import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

final pdfBytes = Uint8List.fromList(
  File('test/fixtures/b08-reader.pdf').readAsBytesSync(),
);
Map<String, dynamic> readingJson({
  int sequence = 0,
  int page = 1,
  bool end = false,
  bool completed = false,
  String? url,
}) => {
  'success': true,
  'data': {
    'session_id': 'f095485f-d375-4b8d-a26a-89386c70b5a0',
    'source_hash': sha256.convert(pdfBytes).toString(),
    'sequence': sequence,
    'page_count': 2,
    'resume_page': page,
    'size_bytes': pdfBytes.length,
    'media_url':
        url ??
        '${AppConfig.apiBaseUrl}/media/serve/pdf/7?user=1&signature=fixture',
    'progress': {
      'available': true,
      'percent': end ? 100 : 0,
      'completed': completed,
      'reached_end': end,
    },
  },
};
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  late ReadingRepository repository;
  final controllers = <ReadingController>[];
  ReadingController controller() {
    final c = ReadingController(repository, 7);
    controllers.add(c);
    return c;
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
      (r) => r.path.contains('/media/serve/pdf/')
          ? ResponseBody.fromBytes(
              pdfBytes,
              200,
              headers: {
                Headers.contentTypeHeader: ['application/pdf'],
              },
            )
          : jsonBody(readingJson()),
    );
    repository = ReadingRepository(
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
    'private PDF download carries auth only to matching server and verifies checksum',
    () async {
      final c = controller();
      await c.load();
      expect(c.bytes, pdfBytes);
      expect(c.snapshot!.completed, false);
      expect(c.canConfirm, false);
      expect(
        adapter.requests.last.headers['Authorization'],
        'Bearer fixture-token',
      );
      expect(adapter.requests.last.followRedirects, false);
      adapter.respond = (_) =>
          jsonBody(readingJson(url: 'https://evil.test/steal'));
      final result = repository.start(7, 'new');
      await expectLater(result, throwsA(isA<ReadingFailure>()));
      expect(adapter.requests.where((r) => r.uri.host == 'evil.test'), isEmpty);
    },
  );
  test('changed PDF bytes never become a readable document', () async {
    adapter.respond = (r) => r.path.contains('/media/serve/pdf/')
        ? ResponseBody.fromBytes('%PDF-bad'.codeUnits, 200)
        : jsonBody(readingJson());
    final c = controller();
    await c.load();
    expect(c.bytes, null);
    expect(c.failure, isNotNull);
  });
  test(
    'rendered last page alone cannot complete without server acknowledgement',
    () async {
      final c = controller();
      await c.load();
      adapter.respond = (r) {
        final body = r.data as Map;
        return jsonBody(
          readingJson(
            sequence: body['sequence'] as int,
            page: body['page'] as int,
            end: body['page'] == 2,
            completed: body['confirm_read'] == true,
          ),
        );
      };
      c.rendered = true;
      await c.reportPage(2);
      expect(c.canConfirm, true);
      expect(c.snapshot!.completed, false);
      await c.confirm();
      expect(c.snapshot!.completed, true);
      expect((adapter.requests.last.data as Map)['confirm_read'], true);
    },
  );
  test(
    'lost confirmation acknowledgement retries the exact event rather than local completion',
    () async {
      final c = controller();
      await c.load();
      c.rendered = true;
      adapter.respond = (_) =>
          jsonBody(readingJson(sequence: 1, page: 2, end: true));
      await c.reportPage(2);
      adapter.respond = (_) => jsonBody({'success': false}, 503);
      await c.confirm();
      final pending = Map.from(adapter.requests.last.data as Map);
      expect(c.snapshot!.completed, false);
      expect(c.pending, true);
      expect(c.canConfirm, false);
      adapter.respond = (_) => jsonBody(
        readingJson(sequence: 2, page: 2, end: true, completed: true),
      );
      await c.retry();
      expect(adapter.requests.last.data, pending);
      expect(c.snapshot!.completed, true);
    },
  );
  test(
    'page changes during save drain in order; foreign acknowledgement is rejected',
    () async {
      final c = controller();
      await c.load();
      c.rendered = true;
      final entered = Completer<void>();
      final gate = Completer<ResponseBody>();
      var calls = 0;
      adapter.respond = (_) {
        if (++calls == 1) {
          entered.complete();
          return gate.future;
        }
        return jsonBody(readingJson(sequence: 2, page: 2, end: true));
      };
      final saving = c.reportPage(1);
      await entered.future;
      await c.reportPage(2);
      gate.complete(jsonBody(readingJson(sequence: 1)));
      await saving;
      expect(c.snapshot!.resumePage, 2);
      expect(calls, 2);
      adapter.respond = (_) => jsonBody(readingJson(sequence: 99));
      await c.reportPage(1);
      expect(c.failure!.retryable, false);
      expect(c.bytes, null);
    },
  );
  test('logout discards delayed bytes and 401 clears the session', () async {
    final entered = Completer<void>();
    final gate = Completer<ResponseBody>();
    adapter.respond = (_) {
      entered.complete();
      return gate.future;
    };
    final c = controller();
    final opening = c.load();
    await entered.future;
    await SessionManager.logout(revoke: false);
    gate.complete(jsonBody(readingJson()));
    await opening;
    expect(c.bytes, null);
    expect(c.snapshot, null);
  });
  test('server 401 removes the verified session', () async {
    adapter.respond = (_) => jsonBody({'success': false}, 401);
    final c = controller();
    await c.load();
    expect(SessionManager.isLoggedIn.value, false);
    expect(c.bytes, null);
  });
  testWidgets('legacy reader has no dummy URL and no automatic completion', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: EbookPage(isFreeClass: true)),
    );
    expect(find.text('Belum ada bacaan dibuka'), findsOneWidget);
    expect(adapter.requests, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('reader last-page confirmation and layouts use server state', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    for (final dark in [false, true]) {
      for (final width in [390.0, 820.0]) {
        tester.view.physicalSize = Size(width, 1000);
        adapter.respond = (r) {
          if (r.path.contains('/media/serve/pdf/')) {
            return ResponseBody.fromBytes(pdfBytes, 200);
          }
          if (r.path.endsWith('/events')) {
            final body = r.data as Map;
            return jsonBody(
              readingJson(
                sequence: body['sequence'] as int,
                page: body['page'] as int,
                end: body['page'] == 2,
                completed: body['confirm_read'] == true,
              ),
            );
          }
          return jsonBody(readingJson());
        };
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(
              brightness: dark ? Brightness.dark : Brightness.light,
            ),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
            home: EbookPage(
              key: UniqueKey(),
              materialId: 7,
              isFreeClass: true,
              repository: repository,
              viewerBuilder: (context, bytes, page, onPage, ready) => Center(
                child: FilledButton(
                  onPressed: () {
                    ready(2);
                    onPage(2);
                  },
                  child: const Text('Fixture: halaman terakhir'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Bacaan selesai · dikonfirmasi server'), findsNothing);
        await tester.tap(find.text('Fixture: halaman terakhir'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Saya sudah selesai membaca'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Saya sudah selesai membaca'));
        await tester.pumpAndSettle();
        expect(
          find.text('Bacaan selesai · dikonfirmasi server'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
