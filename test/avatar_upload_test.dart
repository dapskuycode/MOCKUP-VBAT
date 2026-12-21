import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';
import 'package:vbat_ponsel/features/profile/presentation/pages/edit_profile_page.dart';

import 'auth_session_test.dart' show FixtureAdapter, jsonBody, profile;

void main() {
  late FixtureAdapter server;
  late ResponseBody Function() answer;
  const old = 'https://vbat.test/storage/avatars/lama.jpg';
  const fresh = 'https://vbat.test/storage/avatars/baru.jpg';
  final photo = SessionManager.avatarUrlNotifier;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    photo.value = old;
    answer = () => jsonBody({
      'success': true,
      'data': {'avatar_url': fresh},
    });
    server = FixtureAdapter(
      (o) => o.path == '/user/avatar' ? answer() : jsonBody({}, 404),
    );
  });
  tearDown(() => photo.value = '');

  Future<void> choose(
    WidgetTester tester, {
    String name = 'saya.jpg',
    int size = 1000,
    String option = 'Galeri',
  }) async {
    tester.view.physicalSize = const Size(393, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    server.requests.clear();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => EditProfilePage(
                apiClient: ApiClient(dio: Dio()..httpClientAdapter = server),
                pickPhoto: () async => (name: name, bytes: Uint8List(size)),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Ganti foto'));
    await tester.pumpAndSettle();
    expect(find.text('Kamera'), findsNothing);
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }

  testWidgets('a photo is sent as avatar and shown at once', (tester) async {
    await choose(tester);
    final sent = server.requests.single;
    expect(sent.method, 'POST');
    final file = (sent.data as FormData).files.single;
    expect(file.key, 'avatar');
    expect(file.value.filename, 'saya.jpg');
    expect(photo.value, fresh);
    expect(find.text('Foto profil diperbarui.'), findsOneWidget);
    final image = tester.widget<Image>(find.byType(Image)).image as ResizeImage;
    expect((image.imageProvider as NetworkImage).url, fresh);
  });

  testWidgets('a failed upload keeps the old photo and says why', (
    tester,
  ) async {
    for (final (response, message) in [
      (() => jsonBody({}, 404), 'Foto profil belum tersedia di server.'),
      (() => jsonBody({}, 413), 'Ukuran foto maksimal 2 MB.'),
      (
        () => jsonBody({
          'message': 'The given data was invalid.',
          'errors': {
            'avatar': ['Berkas harus berupa gambar.'],
          },
        }, 422),
        'Berkas harus berupa gambar.',
      ),
      (
        () => jsonBody({}, 500),
        'Foto belum dapat disimpan. Periksa koneksi dan coba lagi.',
      ),
      (
        () => jsonBody({'success': true}),
        'Foto belum dapat disimpan. Periksa koneksi dan coba lagi.',
      ),
    ]) {
      answer = response;
      await choose(tester);
      expect(find.text(message), findsOneWidget);
      expect(photo.value, old);
    }
  });

  testWidgets('a large file or another type is refused before sending', (
    tester,
  ) async {
    await choose(tester, size: 2 * 1024 * 1024 + 1);
    expect(find.text('Ukuran foto maksimal 2 MB.'), findsOneWidget);
    expect(server.requests, isEmpty);
    await choose(tester, name: 'gerak.gif');
    expect(find.text('Gunakan foto JPG, PNG, atau WEBP.'), findsOneWidget);
    expect(server.requests, isEmpty);
    expect(photo.value, old);
  });

  testWidgets('removing goes through the server first', (tester) async {
    answer = () => jsonBody({}, 500);
    await choose(tester, option: 'Hapus foto');
    expect(server.requests.single.method, 'DELETE');
    expect(photo.value, old);
    answer = () => jsonBody({'success': true});
    await choose(tester, option: 'Hapus foto');
    expect(photo.value, '');
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.text('Ganti foto'));
    await tester.pumpAndSettle();
    expect(find.text('Hapus foto'), findsNothing);
  });

  test('the photo comes with the profile and leaves with the session', () async {
    SessionManager.dioFactoryOverride = (options) => Dio(options)
      ..httpClientAdapter = FixtureAdapter((o) {
        final body = profile(7);
        (body['data'] as Map)['avatar_url'] = fresh;
        return jsonBody(body);
      });
    await SessionManager.saveSession(token: 'token7', name: '', email: '');
    expect(photo.value, fresh);
    await SessionManager.logout();
    expect(photo.value, '');
    SessionManager.dioFactoryOverride = null;
  });
}
