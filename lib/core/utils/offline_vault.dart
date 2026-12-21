import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Folder of the offline library. Every file is AES-256-GCM encrypted with a
/// key that only secure storage holds, so a changed byte fails to decrypt.
class OfflineVault {
  static const format = 3;
  static const _keyName = 'lms_offline_key_v3';
  static const _folder = 'lms-offline-v3';
  static const manifestName = 'manifest.enc';
  static const storage = FlutterSecureStorage();
  static final _cipher = DartAesGcm.with256bits();
  static Directory? root;
  static SecretKeyData? _key;

  /// Writes one file; tests replace it to simulate a full disk.
  @visibleForTesting
  static void Function(File file, List<int> bytes) writer = (file, bytes) =>
      file.writeAsBytesSync(bytes, flush: true);

  static String uuid() {
    final b = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  /// Finds the folder and removes the vault of the previous app format.
  static Future<Directory> open({Directory? override}) async {
    final dir =
        override ??
        Directory('${(await getApplicationSupportDirectory()).path}/$_folder');
    final legacy = Directory('${dir.parent.path}/lms-offline-v2');
    if (legacy.existsSync()) {
      legacy.deleteSync(recursive: true);
      await storage.delete(key: 'lms_offline_key_v2');
      await storage.delete(key: 'lms_device_id_v2');
    }
    dir.createSync(recursive: true);
    return root = dir;
  }

  /// Loads the key, or makes one when [create] is set; false when there is none.
  static Future<bool> loadKey({required bool create}) async {
    if (_key != null) return true;
    var raw = await storage.read(key: _keyName);
    if (raw == null && create) {
      raw = base64Encode(
        List<int>.generate(32, (_) => Random.secure().nextInt(256)),
      );
      await storage.write(key: _keyName, value: raw);
    }
    if (raw == null) return false;
    _key = SecretKeyData(base64Decode(raw));
    return true;
  }

  static File file(String name) {
    if (root == null || !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(name)) {
      throw StateError('offline_vault_unavailable');
    }
    return File('${root!.path}/$name');
  }

  static Uint8List encode(List<int> bytes) {
    final box = _cipher.encryptSync(bytes, secretKeyData: _key!);
    return Uint8List.fromList([
      ...box.nonce,
      ...box.mac.bytes,
      ...box.cipherText,
    ]);
  }

  static Uint8List decode(List<int> bytes) {
    if (_key == null || bytes.length < 28) {
      throw const FormatException('invalid_offline_file');
    }
    final box = SecretBox(
      bytes.sublist(28),
      nonce: bytes.sublist(0, 12),
      mac: Mac(bytes.sublist(12, 28)),
    );
    return Uint8List.fromList(_cipher.decryptSync(box, secretKeyData: _key!));
  }

  /// A crash leaves at most a `.part` file; the previous file stays whole.
  static void write(String name, List<int> plain) {
    final target = file(name);
    final part = File('${target.path}.part');
    try {
      writer(part, encode(plain));
      part.renameSync(target.path);
    } catch (_) {
      if (part.existsSync()) part.deleteSync();
      rethrow;
    }
  }

  static Uint8List read(String name) => decode(file(name).readAsBytesSync());

  static void writeManifest(Map<String, dynamic> data) =>
      write(manifestName, utf8.encode(jsonEncode({...data, 'v': format})));

  /// Null when there is none; throws when it was changed or has another format.
  static Map<String, dynamic>? readManifest() {
    if (!file(manifestName).existsSync()) return null;
    final data = jsonDecode(utf8.decode(read(manifestName)));
    if (data is! Map || data['v'] != format) {
      throw const FormatException('offline_vault_format');
    }
    return Map<String, dynamic>.from(data);
  }

  /// Deletes every file the manifest does not name, such as an interrupted download.
  static void sweep(Set<String> keep) {
    for (final entity in root?.listSync() ?? const <FileSystemEntity>[]) {
      final name = entity.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
      if (!keep.contains(name)) entity.deleteSync(recursive: true);
    }
  }

  static Future<void> clear() async {
    _key = null;
    final dir = root;
    if (dir != null && dir.existsSync()) dir.deleteSync(recursive: true);
    await storage.delete(key: _keyName);
  }
}
