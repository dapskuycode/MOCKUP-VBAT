import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/belajar/data/repositories/material_completion_repository.dart';
import 'package:vbat_ponsel/features/belajar/presentation/pages/material_text_page.dart';
import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

final hash = 'a' * 64;
const link = 'https://example.com/referensi';
final longText = List.generate(
  120,
  (i) => 'Paragraf $i: langkah pengukuran tegangan baterai.',
).join('\n\n');

Map<String, dynamic> materialJson({
  String type = 'text_content',
  String text = 'Bacaan pendek.',
  bool end = false,
  bool done = false,
}) => {
  'success': true,
  'data': {
    'id': 7,
    'material_type': type,
    'title': 'Materi fixture',
    'content_text': type == 'text_content' ? text : null,
    'external_url': type == 'external_link' ? link : null,
    'source_hash': hash,
    'progress': {'reached_end': end, 'completed': done},
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FixtureAdapter adapter;
  late MaterialCompletionRepository repository;

  // Fake server: content GET returns fixture, complete POST echoes the step.
  void serve({String type = 'text_content', String text = 'Bacaan pendek.'}) {
    adapter.respond = (r) {
      if (r.method == 'GET') {
        return jsonBody(materialJson(type: type, text: text));
      }
      final step = (r.data as Map)['step'];
      final body = materialJson(type: type, end: true, done: step == 'confirm');
      final data = body['data'] as Map;
      data.remove('content_text');
      data.remove('external_url');
      return jsonBody(body);
    };
  }

  List<Map> marks() => adapter.requests
      .where((r) => r.method == 'POST')
      .map((r) => r.data as Map)
      .toList();

  FilledButton button(WidgetTester tester, String label) =>
      tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));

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
    adapter = FixtureAdapter((_) => jsonBody(materialJson()));
    repository = MaterialCompletionRepository(
      ApiClient(dio: Dio()..httpClientAdapter = adapter),
    );
  });
  tearDown(() async {
    await SessionManager.logout(revoke: false);
    SessionManager.dioFactoryOverride = null;
  });

  Future<void> open(
    WidgetTester tester, {
    Future<bool> Function(Uri)? launcher,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MaterialTextPage(
          courseId: 1,
          materialId: 7,
          repository: repository,
          launcher: launcher,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('completion_button_disabled_until_scrolled_to_end', (
    tester,
  ) async {
    serve(text: longText);
    await open(tester);
    expect(adapter.requests.first.path, '/lms/materials/7/content');
    expect(
      adapter.requests.first.headers['Authorization'],
      'Bearer fixture-token',
    );
    expect(button(tester, 'Tandai selesai').onPressed, isNull);
    expect(marks(), isEmpty);

    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -100000),
    );
    await tester.pumpAndSettle();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -500),
    );
    await tester.pumpAndSettle();
    expect(marks(), [
      {'step': 'reached_end', 'source_hash': hash},
    ]);
    expect(adapter.requests.last.path, '/lms/materials/7/complete');
    expect(button(tester, 'Tandai selesai').onPressed, isNotNull);

    await tester.tap(find.text('Tandai selesai'));
    await tester.pumpAndSettle();
    expect(marks().last, {'step': 'confirm', 'source_hash': hash});
    expect(find.text('Materi selesai'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('short text that fits one screen sends reached_end on display', (
    tester,
  ) async {
    serve();
    await open(tester);
    expect(marks(), [
      {'step': 'reached_end', 'source_hash': hash},
    ]);
    expect(button(tester, 'Tandai selesai').onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('link_open_marks_reached_end_then_confirm_completes', (
    tester,
  ) async {
    serve(type: 'external_link');
    final launched = <Uri>[];
    await open(
      tester,
      launcher: (uri) async {
        launched.add(uri);
        return true;
      },
    );
    expect(marks(), isEmpty);
    expect(button(tester, 'Saya sudah selesai membaca').onPressed, isNull);
    await tester.tap(find.text('Buka tautan'));
    await tester.pumpAndSettle();
    expect(launched, [Uri.parse(link)]);
    expect(marks(), [
      {'step': 'reached_end', 'source_hash': hash},
    ]);
    await tester.tap(find.text('Saya sudah selesai membaca'));
    await tester.pumpAndSettle();
    expect(marks().last, {'step': 'confirm', 'source_hash': hash});
    expect(find.text('Materi selesai'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('stale source hash 409 asks to reload and reload refetches', (
    tester,
  ) async {
    adapter.respond = (r) => r.method == 'GET'
        ? jsonBody(materialJson())
        : jsonBody({'message': 'Materi sudah diperbarui, muat ulang.'}, 409);
    await open(tester);
    expect(find.text('Materi sudah diperbarui, muat ulang.'), findsOneWidget);
    expect(button(tester, 'Tandai selesai').onPressed, isNull);
    final gets = adapter.requests.where((r) => r.method == 'GET').length;
    serve();
    await tester.tap(find.text('Muat ulang'));
    await tester.pumpAndSettle();
    expect(adapter.requests.where((r) => r.method == 'GET').length, gets + 1);
    expect(find.text('Materi sudah diperbarui, muat ulang.'), findsNothing);
    expect(button(tester, 'Tandai selesai').onPressed, isNotNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('non-http external URL is rejected as invalid data', () async {
    final body = materialJson(type: 'external_link');
    (body['data'] as Map)['external_url'] = 'javascript:alert(1)';
    adapter.respond = (_) => jsonBody(body);
    await expectLater(repository.fetch(7), throwsA(isA<MaterialFailure>()));
  });
}
