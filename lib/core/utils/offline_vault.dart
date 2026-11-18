import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:cryptography/cryptography.dart';
import 'package:cryptography/dart.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';

class OfflineVault {
  static const storage = FlutterSecureStorage();
  static final cipher = DartAesGcm.with256bits();
  static Directory? root;
  static SecretKeyData? _key;

  static String uuid() {
    final b = List<int>.generate(16, (_) => Random.secure().nextInt(256));
    b[6] = (b[6] & 15) | 64;
    b[8] = (b[8] & 63) | 128;
    final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  static Future<String> init({Directory? override}) async {
    root =
        override ??
        Directory(
          '${(await getApplicationSupportDirectory()).path}/lms-offline-v2',
        );
    root!.createSync(recursive: true);
    var raw = await storage.read(key: 'lms_offline_key_v2');
    if (raw == null) {
      raw = base64Encode(
        List<int>.generate(32, (_) => Random.secure().nextInt(256)),
      );
      await storage.write(key: 'lms_offline_key_v2', value: raw);
    }
    _key = SecretKeyData(base64Decode(raw));
    var device = await storage.read(key: 'lms_device_id_v2');
    if (device == null) {
      device = uuid();
      await storage.write(key: 'lms_device_id_v2', value: device);
    }
    return device;
  }

  static File file(String name) {
    if (root == null || !RegExp(r'^[A-Za-z0-9_.-]+$').hasMatch(name)) {
      throw StateError('offline_vault_unavailable');
    }
    return File('${root!.path}/$name');
  }

  static Uint8List encode(List<int> bytes) {
    final box = cipher.encryptSync(bytes, secretKeyData: _key!);
    return Uint8List.fromList([
      ...box.nonce,
      ...box.mac.bytes,
      ...box.cipherText,
    ]);
  }

  static Uint8List decode(List<int> bytes) {
    if (bytes.length < 28) throw const FormatException('invalid_offline_file');
    final box = SecretBox(
      bytes.sublist(28),
      nonce: bytes.sublist(0, 12),
      mac: Mac(bytes.sublist(12, 28)),
    );
    return Uint8List.fromList(cipher.decryptSync(box, secretKeyData: _key!));
  }

  static void writeManifest(Map<String, dynamic> data) {
    final pending = file('manifest.pending');
    pending.writeAsBytesSync(
      encode(utf8.encode(jsonEncode(data))),
      flush: true,
    );
    pending.renameSync(file('manifest.enc').path);
  }

  static Map<String, dynamic>? readManifest() {
    final f = file('manifest.enc');
    if (!f.existsSync()) return null;
    return Map<String, dynamic>.from(
      jsonDecode(utf8.decode(decode(f.readAsBytesSync()))) as Map,
    );
  }

  static Future<void> clear() async {
    if (root?.existsSync() == true) root!.deleteSync(recursive: true);
    _key = null;
    await storage.delete(key: 'lms_offline_key_v2');
  }
}
