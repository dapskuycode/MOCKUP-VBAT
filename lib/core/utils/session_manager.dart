import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:vbat_ponsel/core/network/api_client.dart';
import 'package:vbat_ponsel/core/utils/app_config_store.dart';
import 'package:vbat_ponsel/core/utils/bookmark_helper.dart';
import 'package:vbat_ponsel/core/utils/firebase_push_bridge.dart';
import 'package:vbat_ponsel/core/utils/google_auth.dart';
import 'package:vbat_ponsel/core/utils/offline_media_manager.dart';
import 'package:vbat_ponsel/core/utils/push_notification_service.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/utils/wishlist_helper.dart';
import 'package:vbat_ponsel/features/profile/data/repositories/gamification_repository.dart';

class SessionManager {
  static final ValueNotifier<bool> isLoggedIn = ValueNotifier<bool>(false);

  /// True while the server grants active access to at least one paid class.
  static final ValueNotifier<bool> isPremium = ValueNotifier<bool>(false);
  static const _secureStorage = FlutterSecureStorage();
  static int _sessionVersion = 0;
  static int get sessionVersion => _sessionVersion;
  static Future<void> _storageWrites = Future.value();

  static Future<void> _writeToken(String? token, int version) {
    final operation = _storageWrites.then((_) async {
      if (version != _sessionVersion) return;
      if (token == null) {
        await _secureStorage.delete(key: _tokenKey);
      } else {
        await _secureStorage.write(key: _tokenKey, value: token);
      }
    });
    _storageWrites = operation.catchError((_) {});
    return operation;
  }

  @visibleForTesting
  static Dio Function(BaseOptions)? dioFactoryOverride;

  static Dio _client(BaseOptions options) =>
      dioFactoryOverride?.call(options) ?? Dio(options);
  static final ValueNotifier<int> currentTabIndex = ValueNotifier<int>(0);
  static final ValueNotifier<bool> showAppTour = ValueNotifier<bool>(false);

  // Storage Keys for persistent auth
  static const String _tokenKey = 'vbat_auth_token';
  static const String _userEmailKey = 'vbat_user_email';
  static const String _userNameKey = 'vbat_user_name';
  static const String _userIdKey = 'vbat_user_id';
  static const String _userRoleKey = 'vbat_user_role';

  static Future<void> _removeLegacyCredentials(SharedPreferences prefs) async {
    for (final key in [
      _tokenKey,
      _userNameKey,
      _userEmailKey,
      _userIdKey,
      _userRoleKey,
      'cached_token',
    ]) {
      await prefs.remove(key);
    }
  }

  // In-memory active session tokens & details
  static String? currentToken;

  /// Token read from storage at startup; kept while the server could not yet
  /// verify it, so the session can be restored later.
  static String? _storedToken;

  /// The verified token, or the one restored at startup that the server could
  /// not check yet.
  static String? get sessionToken => currentToken ?? _storedToken;

  static const _unexpected = 'Terjadi kesalahan. Coba lagi beberapa saat lagi.';

  /// The search page's history; one account must not see another's.
  static const _recentSearchesKey = 'vbat_recent_searches';
  static final ValueNotifier<String> userEmailNotifier = ValueNotifier<String>(
    "",
  );
  static String get userEmail => userEmailNotifier.value;
  static set userEmail(String? val) {
    userEmailNotifier.value = val ?? "";
  }

  static int? userId;
  static String? userRole;

  /// False for an account made with Google: deleting it needs a new Google
  /// sign-in instead of a password. Older servers do not send it.
  static bool hasPassword = true;

  // Demographic & Profile state for admin analytics
  static final ValueNotifier<String> userNameNotifier = ValueNotifier<String>(
    "",
  );
  static String get userName => userNameNotifier.value;
  static set userName(String? val) {
    if (val != null && val.isNotEmpty) {
      userNameNotifier.value = val;
    }
  }

  /// Address of the profile photo as the server sends it; empty without one.
  static final ValueNotifier<String> avatarUrlNotifier = ValueNotifier<String>(
    '',
  );

  static DateTime? birthDate;
  static String? gender;
  static String? phone;
  static String? whatsapp;
  static String? address;
  static String? province;
  static String? city;
  static String? district;
  static String? village;
  static String? instagram;
  static String? facebook;
  static String? tiktok;
  static String? youtube;

  static final ValueNotifier<bool> isProfileCompleteNotifier =
      ValueNotifier<bool>(false);

  static bool get isProfileComplete {
    final hasName = userName.trim().isNotEmpty;
    final hasBirth = birthDate != null;
    final hasGender = gender != null && gender!.trim().isNotEmpty;
    final hasPhone = phone != null && phone!.trim().isNotEmpty;
    final hasWa = whatsapp != null && whatsapp!.trim().isNotEmpty;
    final hasAddress = address != null && address!.trim().isNotEmpty;
    final hasProv = province != null && province!.trim().isNotEmpty;
    final hasCity = city != null && city!.trim().isNotEmpty;

    return hasName &&
        hasBirth &&
        hasGender &&
        hasPhone &&
        hasWa &&
        hasAddress &&
        hasProv &&
        hasCity;
  }

  static void checkAndNotifyProfileComplete() {
    isProfileCompleteNotifier.value = isProfileComplete;
  }

  static bool get profileCompleted => isProfileComplete;
  static set profileCompleted(bool val) {
    checkAndNotifyProfileComplete();
  }

  static int? get userAge {
    if (birthDate == null) return null;
    final now = DateTime.now();
    int age = now.year - birthDate!.year;
    if (now.month < birthDate!.month ||
        (now.month == birthDate!.month && now.day < birthDate!.day)) {
      age--;
    }
    return age;
  }

  static String get apiBaseUrl => AppConfig.apiBaseUrl;

  // Entitlements: 'free_class', 'android', 'iphone', 'bundling'
  static final ValueNotifier<Set<String>> activeEntitlements =
      ValueNotifier<Set<String>>({'free_class'});

  // Progress belajar keseluruhan (0.0 s/d 1.0) untuk unlock Hardware Solution (90%)
  static final ValueNotifier<double> learningProgress = ValueNotifier<double>(
    0.0,
  );

  // Role state (synced strictly from backend /auth/me)
  static final ValueNotifier<String> userRoleNotifier = ValueNotifier<String>(
    '',
  );
  static bool get isSuperAdmin =>
      isLoggedIn.value && userRoleNotifier.value == 'super_admin';

  // Membership & KTA state (Permanent upon purchasing Android/iPhone/Bundling)
  static final ValueNotifier<String> membershipNumberNotifier =
      ValueNotifier<String>('');
  static String get membershipNumber => membershipNumberNotifier.value;

  /// Whether the server says the card is valid now; the number alone does not.
  static final ValueNotifier<bool> isActiveMember = ValueNotifier<bool>(false);
  static bool get hasPermanentMembership =>
      isLoggedIn.value && isActiveMember.value && membershipNumber.isNotEmpty;

  // Gamification: Streak & Badges
  static final ValueNotifier<int> streakDaysNotifier = ValueNotifier<int>(0);
  static final ValueNotifier<Set<String>> unlockedBadgeCodes =
      ValueNotifier<Set<String>>({});

  /// Every badge as `/badges` names it; the same for every account.
  static final ValueNotifier<List<Map<String, dynamic>>> badgeCatalog =
      ValueNotifier<List<Map<String, dynamic>>>(const []);

  /// Counts the sessions the server ended; the app opens the login page for each.
  static final ValueNotifier<int> sessionExpired = ValueNotifier<int>(0);

  /// Ends the session whose request was refused with a 401. More refusals of
  /// the same token find it gone, so they cannot end a newer session.
  static void endRefusedSession(Object? authorization) {
    final token = currentToken;
    if (token == null ||
        !isLoggedIn.value ||
        authorization != 'Bearer $token') {
      return;
    }
    unawaited(logout(revoke: false));
    sessionExpired.value++;
  }

  /// Completes when the stored session was restored or given up at startup.
  static Future<void> started = Future.value();

  /// Inisialisasi sesi saat aplikasi startup (dari SharedPreferences / localStorage di Chrome)
  static Future<void> initSession() => started = _initSession();

  static Future<void> _initSession() async {
    unawaited(retryPendingRevoke());
    _sessionVersion++;
    final version = _sessionVersion;
    _clearMemory();
    try {
      final prefs = await SharedPreferences.getInstance();
      final legacyToken = prefs.getString(_tokenKey);
      final token = await _secureStorage.read(key: _tokenKey) ?? legacyToken;
      if (version != _sessionVersion) return;
      if (token == null || token.isEmpty) {
        await _removeLegacyCredentials(prefs);
        return;
      }
      await _writeToken(token, version);
      await _removeLegacyCredentials(prefs);
      if (version != _sessionVersion) return;
      currentToken = _storedToken = token;
      await fetchProfileFromBackend();
    } catch (_) {
      if (version == _sessionVersion) _clearMemory();
    }
  }

  @visibleForTesting
  static DateTime? lastResumeRefresh;

  /// Keeps the profile and access current whenever the user returns to the app.
  static AppLifecycleListener refreshOnResume() =>
      AppLifecycleListener(onResume: _refreshAfterResume);

  static Future<void> _refreshAfterResume() async {
    unawaited(retryPendingRevoke());
    final restoring = !isLoggedIn.value;
    final token = restoring ? _storedToken : currentToken;
    final now = DateTime.now();
    final last = lastResumeRefresh;
    if (token == null ||
        (last != null &&
            now.difference(last).abs() < const Duration(minutes: 1))) {
      return;
    }
    lastResumeRefresh = now;
    currentToken = token;
    if (await fetchProfileFromBackend() && restoring) WishlistHelper.init();
  }

  static Future<bool> saveSession({
    required String token,
    required String name,
    required String email,
    int? id,
    String? role,
  }) async {
    final previousToken = sessionToken;
    _sessionVersion++;
    final version = _sessionVersion;
    _clearMemory();
    currentToken = token;
    try {
      await _writeToken(null, version);
      if (version != _sessionVersion) return false;
      if (token.trim().isEmpty || !await fetchProfileFromBackend()) {
        return false;
      }
      if (version != _sessionVersion) return false;
      await _writeToken(token, version);
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
      await prefs.remove('cached_token');
      await prefs.remove(_userNameKey);
      await prefs.remove(_userEmailKey);
      await prefs.remove(_userIdKey);
      await prefs.remove(_userRoleKey);
      await prefs.remove(_recentSearchesKey);
      await BookmarkHelper.resetForSession();
      await OfflineMediaManager.adoptSession(previousToken: previousToken);
      final signedIn = version == _sessionVersion && isLoggedIn.value;
      if (signedIn) unawaited(WishlistHelper.loadForCurrentUser());
      return signedIn;
    } catch (_) {
      if (version == _sessionVersion) {
        _clearMemory();
        await _writeToken(null, version);
      }
      return false;
    }
  }

  static void _clearMemory({bool keepOffline = false}) {
    currentToken = _storedToken = null;
    _accessRequest++;
    isLoggedIn.value = false;
    _applyAccess(const {});
    showAppTour.value = false;
    userEmail = null;
    userId = null;
    userRole = null;
    hasPassword = true;
    userRoleNotifier.value = '';
    userNameNotifier.value = '';
    avatarUrlNotifier.value = '';
    membershipNumberNotifier.value = '';
    isActiveMember.value = false;
    learningProgress.value = 0;
    streakDaysNotifier.value = 0;
    unlockedBadgeCodes.value = {};
    AppConfigStore.clearMemory();
    WishlistHelper.clear();
    BookmarkHelper.clearMemory();
    if (!keepOffline) OfflineMediaManager.clearMemory();
    PushNotificationService.clearMemory();
    ApiClient.forgetCompletions();
    birthDate = null;
    gender = phone = whatsapp = address = province = city = district = village =
        null;
    instagram = facebook = tiktok = youtube = null;
    checkAndNotifyProfileComplete();
  }

  /// Login resmi menembak REST API Laravel (POST /api/v1/auth/login)
  static Future<Map<String, dynamic>> loginWithApi(
    String email,
    String password,
  ) => _signIn('/auth/login', {
    'email': email.trim(),
    'password': password,
  }, email);

  /// Signs in with a Google ID token that the server verifies
  /// (POST /api/v1/auth/oauth/callback). A closed account picker returns
  /// `cancelled: true` without a message. A 409 returns `code`
  /// `ACCOUNT_LINK_REQUIRED` and the Google `email`, so the password login can
  /// take over.
  static Future<Map<String, dynamic>> loginWithGoogle() async {
    final GoogleCredential? credential;
    try {
      credential = await GoogleAuth.signIn();
    } on GoogleAuthException catch (e) {
      return {'success': false, 'message': e.message};
    }
    if (credential == null) return {'success': false, 'cancelled': true};
    final result = await _signIn('/auth/oauth/callback', {
      'provider': 'google',
      'id_token': credential.idToken,
    }, credential.email);
    if (result['success'] != true) {
      await GoogleAuth.signOut();
      result['email'] = credential.email;
    }
    return result;
  }

  static Future<Map<String, dynamic>> _signIn(
    String path,
    Map<String, dynamic> body,
    String email,
  ) async {
    final version = _sessionVersion;
    try {
      final dio = _client(
        BaseOptions(
          baseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );

      final response = await dio.post(path, data: body);

      if (version != _sessionVersion) {
        return {
          'success': false,
          'message': 'Permintaan masuk telah dibatalkan.',
        };
      }

      if (response.statusCode == 200 && response.data['success'] == true) {
        final data = response.data['data'];
        final token = data['token'] as String;
        final user = data['user'] as Map<String, dynamic>;
        final String name = user['name'] ?? email.split('@').first;
        final int? id = user['id'];
        final String? role = user['role'];

        final saved = await saveSession(
          token: token,
          name: name,
          email: email,
          id: id,
          role: role,
        );

        return {
          'success': saved,
          'message': saved
              ? null
              : 'Sesi belum dapat diverifikasi. Coba masuk kembali.',
          'name': name,
          'token': token,
        };
      }

      return {
        'success': false,
        'message': response.data['message'] ?? 'Login gagal',
      };
    } on DioException catch (e) {
      String errorMsg = 'Gagal terhubung ke server backend';
      final data = e.response?.data;
      if (e.response?.statusCode == 429) {
        // Laravel's throttle answers in English.
        errorMsg =
            'Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.';
      } else if (data is Map && data.containsKey('message')) {
        errorMsg = data['message'];
      } else if (data is Map && data.containsKey('errors')) {
        final errors = data['errors'] as Map;
        errorMsg = errors.values.first is List
            ? errors.values.first.first
            : errors.values.first.toString();
      }
      final error = data is Map ? data['error'] : null;
      return {
        'success': false,
        'message': errorMsg,
        if (error is Map && error['code'] is String) 'code': error['code'],
      };
    } catch (_) {
      // The text of an exception is not for users.
      return {'success': false, 'message': _unexpected};
    }
  }

  /// Registrasi akun baru menembak REST API Laravel (POST /api/v1/auth/register)
  static Future<Map<String, dynamic>> registerWithApi({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
  }) async {
    final version = _sessionVersion;
    try {
      final dio = _client(
        BaseOptions(
          baseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );

      final response = await dio.post(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
      );

      if (version != _sessionVersion) {
        return {
          'success': false,
          'message': 'Permintaan sesi telah dibatalkan.',
        };
      }

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data['success'] == true) {
        final data = response.data['data'];
        final token = data['token'] as String;
        final user = data['user'] as Map<String, dynamic>;
        final String registeredName = user['name'] ?? name;
        final int? id = user['id'];
        final String? role = user['role'];

        final saved = await saveSession(
          token: token,
          name: registeredName,
          email: email,
          id: id,
          role: role,
        );

        return {
          'success': saved,
          'message': saved
              ? null
              : 'Akun dibuat, tetapi sesi belum dapat diverifikasi. Silakan masuk kembali.',
          'name': registeredName,
          'token': token,
        };
      }

      return {
        'success': false,
        'message': response.data['message'] ?? 'Registrasi gagal',
      };
    } on DioException catch (e) {
      String errorMsg = 'Gagal terhubung ke server backend';
      if (e.response?.statusCode == 429) {
        // Laravel's throttle answers in English.
        errorMsg =
            'Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.';
      } else if (e.response != null && e.response?.data != null) {
        final data = e.response?.data;
        if (data is Map && data.containsKey('message')) {
          errorMsg = data['message'];
        } else if (data is Map && data.containsKey('errors')) {
          final errors = data['errors'] as Map;
          errorMsg = errors.values.first is List
              ? errors.values.first.first
              : errors.values.first.toString();
        }
      }
      return {'success': false, 'message': errorMsg};
    } catch (_) {
      // The text of an exception is not for users.
      return {'success': false, 'message': _unexpected};
    }
  }

  /// Minta kode reset kata sandi (POST /api/v1/auth/forgot-password).
  /// Server selalu membalas pesan generik agar email terdaftar tidak bocor.
  static Future<Map<String, dynamic>> forgotPasswordWithApi(String email) =>
      _passwordPost('/auth/forgot-password', {'email': email.trim()});

  /// Pra-verifikasi kode 6 digit sebelum layar reset password (POST /api/v1/auth/verify-reset-code).
  static Future<Map<String, dynamic>> verifyResetCodeWithApi({
    required String email,
    required String code,
  }) => _passwordPost('/auth/verify-reset-code', {
    'email': email.trim(),
    'code': code.trim(),
  });

  /// Setel kata sandi baru dengan kode 6 digit (POST /api/v1/auth/reset-password).
  static Future<Map<String, dynamic>> resetPasswordWithApi({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) => _passwordPost('/auth/reset-password', {
    'email': email.trim(),
    'code': code,
    'password': password,
    'password_confirmation': passwordConfirmation,
  });

  static Future<Map<String, dynamic>> _passwordPost(
    String path,
    Map<String, dynamic> body,
  ) async {
    try {
      final response = await _client(
        BaseOptions(
          baseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      ).post(path, data: body);
      final data = response.data;
      return {
        'success': data is Map && data['success'] == true,
        'message': data is Map ? data['message']?.toString() : null,
      };
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final data = e.response?.data;
      String message = 'Gagal terhubung ke server backend';
      if (status == 429) {
        message =
            'Terlalu banyak percobaan. Tunggu beberapa menit lalu coba lagi.';
      } else if (data is Map) {
        // Laravel 422: pesan per field lebih jelas daripada "The given data was invalid".
        final errors = data['errors'];
        final first = errors is Map && errors.isNotEmpty
            ? errors.values.first
            : null;
        message =
            (first is List && first.isNotEmpty ? first.first : first)
                ?.toString() ??
            data['message']?.toString() ??
            message;
      }
      return {'success': false, 'message': message};
    } catch (_) {
      // The text of an exception is not for users.
      return {'success': false, 'message': _unexpected};
    }
  }

  /// Granted class types with their server end date; null never ends.
  static Map<String, DateTime?> _verifiedAccess = {};
  static int _accessRequest = 0;
  static Timer? _expiryTimer;

  static bool _isRunning(DateTime? end) =>
      end == null || DateTime.now().isBefore(end);

  static void _applyAccess(Map<String, DateTime?> grants) {
    final running = {
      for (final MapEntry(key: type, value: end) in grants.entries)
        if (_isRunning(end)) type: end,
    };
    _verifiedAccess = running;
    activeEntitlements.value = {'free_class', ...running.keys};
    isPremium.value = running.isNotEmpty;
    _expiryTimer?.cancel();
    final ends = running.values.nonNulls.toList()..sort();
    if (ends.isNotEmpty) _recheckAt(ends.first);
  }

  /// Ends access on its date, then asks the server whether it was extended.
  /// Waits one minute at most per step because timers stand still while the
  /// phone sleeps.
  static void _recheckAt(DateTime endsAt) {
    final left = endsAt.difference(DateTime.now());
    if (left <= Duration.zero) {
      _applyAccess(_verifiedAccess);
      refreshAccess();
      return;
    }
    const step = Duration(minutes: 1);
    _expiryTimer = Timer(left < step ? left : step, () => _recheckAt(endsAt));
  }

  static bool canAccessCourse(String courseType) {
    if (courseType == 'free_class') return true;
    return isLoggedIn.value &&
        _verifiedAccess.containsKey(courseType) &&
        _isRunning(_verifiedAccess[courseType]);
  }

  static bool get isHardwareSolutionUnlocked =>
      canAccessCourse('hardware_solution');

  static Dio _authorizedClient(String token) => _client(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
      followRedirects: false,
      headers: {'Accept': 'application/json', 'Authorization': 'Bearer $token'},
    ),
  );

  static Future<bool> refreshAccess() async {
    final token = currentToken;
    final version = _sessionVersion;
    final request = ++_accessRequest;
    if (token == null || !isLoggedIn.value) return false;
    try {
      final response = await _authorizedClient(
        token,
      ).get('/entitlements/access');
      if (version != _sessionVersion ||
          token != currentToken ||
          request != _accessRequest) {
        return false;
      }
      final data = response.data['data'] as Map;
      final serverTime = DateTime.parse(data['server_time'] as String);
      final access = data['access'] as Map;
      final grants = <String, DateTime?>{};
      final localNow = DateTime.now();
      for (final type in ['android', 'iphone', 'hardware_solution']) {
        final value = access[type];
        if (value is! Map || value['has_access'] != true) continue;
        final expiresAt = value['expires_at'] as String?;
        grants[type] = expiresAt == null
            ? null
            : localNow.add(DateTime.parse(expiresAt).difference(serverTime));
      }
      _applyAccess(grants);
      return true;
    } catch (e) {
      final status = e is DioException ? e.response?.statusCode : null;
      if ((status == 401 || status == 403) &&
          version == _sessionVersion &&
          token == currentToken &&
          request == _accessRequest) {
        _applyAccess(const {});
      }
      return false;
    }
  }

  static Future<String?> authorizedVideoId(int materialId) async {
    final token = currentToken;
    final version = _sessionVersion;
    if (token == null || !isLoggedIn.value || materialId <= 0) return null;
    try {
      final client = _authorizedClient(token);
      final check = await client.post(
        '/media/access-check',
        data: {
          'material_ids': [materialId],
        },
      );
      if (version != _sessionVersion || token != currentToken) return null;
      final result = check.data['results'][materialId.toString()];
      if (result['access'] != true || result['media_url'] is! String) {
        return null;
      }
      final url = Uri.parse(result['media_url'] as String);
      final base = Uri.parse(apiBaseUrl);
      if (url.origin != base.origin ||
          url.path != '${base.path}/media/serve/video/$materialId' ||
          !url.queryParameters.containsKey('signature')) {
        return null;
      }
      final response = await client.getUri(url);
      if (version != _sessionVersion || token != currentToken) return null;
      final id = response.data['video_id'];
      return id is String && RegExp(r'^[a-zA-Z0-9_-]{11}$').hasMatch(id)
          ? id
          : null;
    } catch (_) {
      return null;
    }
  }

  /// Logout: hapus token dari SharedPreferences dan reset status login
  static Future<void> logout({bool revoke = true}) async {
    // A session restored without a signal is not verified, but its token may
    // still work, so it is revoked too.
    final token = sessionToken;
    // Started before the session is cleared, because the revoke request needs its token.
    final pushRemoval = Future.wait([
      // The next person on this phone must be able to pick another account.
      GoogleAuth.signOut(),
      FirebasePushBridge.deleteToken(),
    ]);
    OfflineMediaManager.revokeOnLogout(token);
    _sessionVersion++;
    final version = _sessionVersion;
    _clearMemory();
    final prefs = await SharedPreferences.getInstance();
    await _writeToken(null, version);
    for (final key in [
      _tokenKey,
      _userNameKey,
      _userEmailKey,
      _userIdKey,
      _userRoleKey,
      'cached_token',
      _recentSearchesKey,
    ]) {
      await prefs.remove(key);
    }
    await BookmarkHelper.resetForSession();
    await OfflineMediaManager.clearForSession();
    await pushRemoval.timeout(
      const Duration(seconds: 4),
      onTimeout: () => const [],
    );
    // Local logout holds without a signal; the server is told later.
    if (revoke && token != null && !await _revokeOnServer(token)) {
      try {
        await _secureStorage.write(key: _pendingRevokeKey, value: token);
      } catch (_) {}
    }
  }

  static const _pendingRevokeKey = 'vbat_pending_revoke';

  /// Until the server hears of a logout, it keeps sending the old account's
  /// pushes to this phone. Called at startup and on resume.
  static Future<void> retryPendingRevoke() async {
    try {
      final token = await _secureStorage.read(key: _pendingRevokeKey);
      if (token != null && await _revokeOnServer(token)) {
        await _secureStorage.delete(key: _pendingRevokeKey);
      }
    } catch (_) {}
  }

  /// Push token first, while the session token still works. True only when the
  /// server accepted both, or refused the token (401), which nothing can fix.
  static Future<bool> _revokeOnServer(String token) async {
    // At startup the device id may still be loading; the placeholder would
    // revoke nothing on the server.
    final deviceId = await OfflineMediaManager.ensureDeviceId();
    final dio = _client(
      BaseOptions(
        baseUrl: apiBaseUrl,
        connectTimeout: const Duration(seconds: 3),
        receiveTimeout: const Duration(seconds: 3),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ),
    );
    for (final (path, data) in [
      (
        '/lms/notifications/push-token/revoke',
        {'device_id': deviceId},
      ),
      ('/auth/logout', null),
    ]) {
      try {
        await dio.post(path, data: data);
      } on DioException catch (e) {
        if (e.response?.statusCode == 401) return true;
        return false;
      } catch (_) {
        return false;
      }
    }
    return true;
  }

  static int _profileRequest = 0;
  static int _appliedProfile = 0;

  static Future<bool> fetchProfileFromBackend() async {
    final token = currentToken;
    final version = _sessionVersion;
    final request = ++_profileRequest;
    if (token == null || token.isEmpty) return false;
    try {
      final res = await _client(
        BaseOptions(
          baseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ),
      ).get('/auth/me');
      if (version != _sessionVersion || currentToken != token) return false;
      if (res.statusCode != 200 ||
          res.data is! Map ||
          res.data['success'] != true) {
        _dropUnverifiedSession();
        return false;
      }
      final data = Map<String, dynamic>.from(res.data['data'] as Map);
      if (data['id'] is! int || data['email'] is! String) {
        _dropUnverifiedSession();
        return false;
      }
      // A slow reply must not overwrite what a later request already brought.
      if (request < _appliedProfile) return isLoggedIn.value;
      _appliedProfile = request;
      userId = data['id'] as int;
      userRole = data['role'] as String?;
      hasPassword = data['has_password'] != false;
      userRoleNotifier.value = userRole ?? '';
      userName = data['name'] as String?;
      userEmail = data['email'] as String;
      avatarUrlNotifier.value = data['avatar_url']?.toString() ?? '';
      birthDate = DateTime.tryParse(data['birth_date']?.toString() ?? '');
      gender = data['gender'] as String?;
      phone = data['phone'] as String?;
      whatsapp = data['whatsapp'] as String?;
      address = data['address'] as String?;
      province = data['province'] as String?;
      city = data['city'] as String?;
      district = data['district'] as String?;
      village = data['village'] as String?;
      instagram = data['instagram'] as String?;
      facebook = data['facebook'] as String?;
      tiktok = data['tiktok'] as String?;
      youtube = data['youtube'] as String?;
      membershipNumberNotifier.value = data['membership']?.toString() ?? '';
      isActiveMember.value = data['is_active_member'] == true;
      if (!isLoggedIn.value) {
        await BookmarkHelper.resetForSession();
        if (version != _sessionVersion || currentToken != token) return false;
      }
      // Membership identity does not imply a purchased Android entitlement.
      isLoggedIn.value = true;
      checkAndNotifyProfileComplete();
      await refreshAccess();
      AppConfigStore.ensureLoaded(force: true);
      syncGamificationFromBackend();
      return version == _sessionVersion && currentToken == token;
    } on DioException catch (e) {
      if (version != _sessionVersion || currentToken != token) return false;
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        final wasActive = isLoggedIn.value;
        _clearMemory();
        if (wasActive) sessionExpired.value++;
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_tokenKey);
        await _writeToken(null, version);
        await OfflineMediaManager.clearForSession();
      } else {
        _dropUnverifiedSession();
      }
      return false;
    } catch (_) {
      if (version == _sessionVersion && currentToken == token) {
        _dropUnverifiedSession();
      }
      return false;
    }
  }

  /// A failed profile request proves nothing about a session the server already
  /// verified, but a cached token that was never verified is not a login.
  static void _dropUnverifiedSession() {
    if (isLoggedIn.value) return;
    final stored = _storedToken;
    // The offline library belongs to the stored token and stays readable.
    _clearMemory(keepOffline: true);
    _storedToken = stored;
  }

  /// Deletes an account without a password after a new Google sign-in, which
  /// the server accepts for 5 minutes. A closed picker returns `cancelled`.
  static Future<Map<String, dynamic>> deleteAccountWithGoogle() async {
    final GoogleCredential? credential;
    try {
      credential = await GoogleAuth.signIn();
    } on GoogleAuthException catch (e) {
      return {'success': false, 'message': e.message};
    }
    if (credential == null) return {'success': false, 'cancelled': true};
    return deleteAccountWithApi(googleIdToken: credential.idToken);
  }

  /// Hapus akun sendiri (DELETE /api/v1/auth/account) dengan verifikasi kata
  /// sandi saat ini, atau token Google baru untuk akun tanpa kata sandi.
  static Future<Map<String, dynamic>> deleteAccountWithApi({
    String? currentPassword,
    String? googleIdToken,
    Dio? dioOverride,
  }) async {
    final token = currentToken;
    if (token == null || token.isEmpty) {
      return {'success': false, 'message': 'Sesi tidak aktif.'};
    }
    try {
      final dio =
          dioOverride ??
          _client(
            BaseOptions(
              baseUrl: apiBaseUrl,
              connectTimeout: const Duration(seconds: 8),
              receiveTimeout: const Duration(seconds: 8),
              headers: {
                'Accept': 'application/json',
                'Content-Type': 'application/json',
                'Authorization': 'Bearer $token',
              },
            ),
          );
      final res = await dio.delete(
        '/auth/account',
        data: googleIdToken != null
            ? {'id_token': googleIdToken}
            : {'current_password': currentPassword},
      );
      if (res.statusCode == 200) {
        await logout();
        return {
          'success': true,
          'message':
              (res.data is Map && res.data['message'] is String)
                  ? res.data['message']
                  : 'Akun berhasil dihapus.',
        };
      }
      return {'success': false, 'message': 'Gagal menghapus akun.'};
    } on DioException catch (e) {
      final raw = e.response?.data;
      String msg = 'Kata sandi tidak sesuai atau gagal menghapus akun.';
      if (raw is Map && raw['message'] is String) {
        msg = raw['message'] as String;
      }
      return {'success': false, 'message': msg};
    } catch (_) {
      return {'success': false, 'message': 'Terjadi kesalahan jaringan.'};
    }
  }

  /// Sinkronisasi streak & badge dari endpoint gamifikasi server (/streaks & /achievements).
  static Future<void> syncGamificationFromBackend({
    GamificationRepository? repository,
  }) async {
    if (!isLoggedIn.value) return;
    final version = _sessionVersion;
    try {
      final repo = repository ?? GamificationRepository();
      final snap = await repo.fetchUserGamification();
      if (version != _sessionVersion || !isLoggedIn.value) return;
      if (snap.streakDays != null) streakDaysNotifier.value = snap.streakDays!;
      if (snap.unlockedBadgeCodes != null) {
        unlockedBadgeCodes.value = snap.unlockedBadgeCodes!;
      }
      if (snap.badges != null) badgeCatalog.value = snap.badges!;
    } catch (_) {}
  }

  /// Sync data profil lengkap ke Laravel Web Database (POST /api/v1/user/demographics)
  static Future<bool> syncProfileToBackend({
    String? name,
    DateTime? birthDate,
    String? gender,
    String? phone,
    String? whatsapp,
    String? address,
    String? province,
    String? city,
    String? district,
    String? village,
    String? instagram,
    String? facebook,
    String? tiktok,
    String? youtube,
  }) {
    final dateStr = birthDate != null
        ? "${birthDate.year.toString().padLeft(4, '0')}-${birthDate.month.toString().padLeft(2, '0')}-${birthDate.day.toString().padLeft(2, '0')}"
        : null;

    return _postProfile({
      'name': name ?? userName,
      'birth_date': dateStr,
      'gender': gender,
      'phone': phone,
      'whatsapp': whatsapp,
      'address': address,
      'province_name': province,
      'city_name': city,
      'district': district,
      'village': village,
      'instagram': instagram,
      'facebook': facebook,
      'tiktok': tiktok,
      'youtube': youtube,
    });
  }

  /// Changes the name only; [syncProfileToBackend] would erase every field it
  /// is not given, because the server stores the nulls it receives.
  static Future<bool> syncNameToBackend(String name) =>
      _postProfile({'name': name});

  static Future<bool> _postProfile(Map<String, dynamic> payload) async {
    try {
      final dio = _client(
        BaseOptions(
          baseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 8),
          receiveTimeout: const Duration(seconds: 8),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (currentToken != null) 'Authorization': 'Bearer $currentToken',
          },
        ),
      );

      final res = await dio.post('/user/demographics', data: payload);
      if (res.data is! Map || res.data['status'] != 'success') return false;
      return await fetchProfileFromBackend();
    } catch (e) {
      debugPrint("[SessionManager] Profile sync notice: $e");
      return false;
    }
  }
}
