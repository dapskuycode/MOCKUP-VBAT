import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';

/// The Google account the user just picked, with its new ID token.
typedef GoogleCredential = ({String idToken, String email});

/// Google cannot sign in on this phone; [message] is meant for the user.
class GoogleAuthException implements Exception {
  final String message;
  const GoogleAuthException(this.message);
}

/// Gets ID tokens from Google Sign-In (v7 API). The server verifies them.
class GoogleAuth {
  GoogleAuth._();

  @visibleForTesting
  static Future<GoogleCredential?> Function()? signInOverride;

  @visibleForTesting
  static Future<void> Function()? signOutOverride;

  static Future<void>? _ready;

  /// The plugin must be initialised exactly once before any other call.
  static Future<void> _init() => _ready ??= GoogleSignIn.instance
      .initialize(serverClientId: AppConfig.googleServerClientId)
      .catchError((Object e) {
        _ready = null;
        throw e;
      });

  /// Opens the account picker and returns a new ID token, or null when the
  /// user closed the picker.
  static Future<GoogleCredential?> signIn() async {
    final override = signInOverride;
    if (override != null) return override();
    try {
      await _init();
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.isEmpty) {
        throw const GoogleAuthException(_failed);
      }
      return (idToken: token, email: account.email);
    } on GoogleSignInException catch (e) {
      final message = messageFor(e.code);
      if (message == null) return null;
      throw GoogleAuthException(message);
    } on GoogleAuthException {
      rethrow;
    } catch (_) {
      throw const GoogleAuthException(_failed);
    }
  }

  /// What the user reads for a failed sign-in; null when they cancelled.
  @visibleForTesting
  static String? messageFor(GoogleSignInExceptionCode code) => switch (code) {
    GoogleSignInExceptionCode.canceled => null,
    // Credential Manager reports a phone without Google Play services so.
    GoogleSignInExceptionCode.providerConfigurationError ||
    GoogleSignInExceptionCode.uiUnavailable =>
      'Masuk dengan Google tidak tersedia di HP ini. Pastikan Layanan Google Play aktif, atau masuk dengan email dan kata sandi.',
    GoogleSignInExceptionCode.clientConfigurationError =>
      'Masuk dengan Google belum dapat dipakai di versi aplikasi ini. Gunakan email dan kata sandi.',
    _ => _failed,
  };

  static const _failed =
      'Masuk dengan Google gagal. Pastikan ada akun Google di HP ini, lalu coba lagi.';

  /// Forgets the chosen account so the next sign-in shows the picker again.
  /// Never throws: a local logout must not depend on Google.
  static Future<void> signOut() async {
    final override = signOutOverride;
    if (override != null) return override();
    if (AppConfig.googleServerClientId.isEmpty) return;
    try {
      await _init();
      await GoogleSignIn.instance.signOut();
    } catch (_) {}
  }
}
