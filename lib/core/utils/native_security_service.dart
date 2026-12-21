import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Service untuk berinteraksi dengan Native Security Platform.
/// Android: FLAG_SECURE (screenshot, rekaman layar, dan pratinjau aplikasi terbaru hitam).
/// iOS: tidak ada API resmi untuk memblokir screenshot; konten ditutup saat
/// layar direkam atau aplikasi masuk latar belakang.
class NativeSecurityService {
  static const MethodChannel _channel = MethodChannel('id.nawa.vbat.vbat_ponsel/security');

  /// Protected pages open now; protection ends only when the last one closes.
  static int _holders = 0;
  static bool get isSecureActive => _holders > 0;

  /// Status perekaman layar / screen sharing aktif untuk pelindung materi E8.
  static final ValueNotifier<bool> isScreenRecording = ValueNotifier<bool>(false);
  static bool _listenerRegistered = false;

  /// Mendaftarkan handler event perekaman layar dari platform native.
  static void ensureRecordingListener() {
    if (_listenerRegistered || kIsWeb) return;
    _listenerRegistered = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onScreenRecordingChanged') {
        final args = call.arguments;
        final active = switch (args) {
          bool value => value,
          Map map => map['recording'] == true,
          _ => false,
        };
        isScreenRecording.value = active;
      }
    });
  }

  /// Called by [SecureScreenMixin] when a protected page opens.
  static void acquire() {
    if (_holders++ == 0) _send('enableSecureMode');
  }

  /// Called by [SecureScreenMixin] when a protected page closes.
  static void release() {
    if (_holders == 0) return;
    if (--_holders == 0) _send('disableSecureMode');
  }

  // Channel messages arrive in order, so an enable after a disable is never lost.
  static Future<void> _send(String method) async {
    if (kIsWeb) return;
    ensureRecordingListener();
    try {
      await _channel.invokeMethod<bool>(method);
    } on MissingPluginException {
      debugPrint('[NativeSecurityService] Security channel not implemented on this platform');
    } catch (e) {
      debugPrint('[NativeSecurityService] $method failed: $e');
    }
  }

  /// Cek apakah platform dapat memblokir screenshot (Android ya, iOS tidak).
  static Future<bool> isSecureModeSupported() async {
    if (kIsWeb) return false;
    try {
      final bool? result = await _channel.invokeMethod<bool>('isSecureModeSupported');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }
}

/// Protects the page from capture while it is open. Pages are counted, so
/// closing one never uncovers a protected page below it.
mixin SecureScreenMixin<T extends StatefulWidget> on State<T> {
  /// False for pages that may be captured, such as a free class.
  bool get secureScreen => true;
  bool _holding = false;

  @override
  void initState() {
    super.initState();
    if (secureScreen) {
      _holding = true;
      NativeSecurityService.acquire();
    }
  }

  @override
  void dispose() {
    if (_holding) NativeSecurityService.release();
    super.dispose();
  }
}
