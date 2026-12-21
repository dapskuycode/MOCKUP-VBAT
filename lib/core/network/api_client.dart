import 'package:dio/dio.dart';
import 'package:vbat_ponsel/core/config/app_config.dart';
import 'package:vbat_ponsel/core/utils/session_manager.dart';

class ApiClient {
  final Dio dio;
  static int _requestCounter = 0;
  static String? lastRequestId;

  static String nextRequestId() {
    _requestCounter++;
    final id =
        'vbat-m-${DateTime.now().millisecondsSinceEpoch}-$_requestCounter';
    lastRequestId = id;
    return id;
  }

  ApiClient({required this.dio}) {
    dio.options.baseUrl = AppConfig.apiBaseUrl;
    dio.options.connectTimeout = const Duration(seconds: 10);
    dio.options.receiveTimeout = const Duration(seconds: 10);

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers.remove('Authorization');
          options.headers['Accept'] = 'application/json';
          if (options.headers['X-Request-Id'] == null ||
              options.headers['X-Request-Id'].toString().trim().isEmpty) {
            options.headers['X-Request-Id'] = nextRequestId();
          } else {
            lastRequestId = options.headers['X-Request-Id'].toString().trim();
          }
          final token = SessionManager.currentToken;
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          final serverReqId = response.headers.value('X-Request-Id');
          if (serverReqId != null && serverReqId.isNotEmpty) {
            lastRequestId = serverReqId;
          }
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          final serverReqId = e.response?.headers.value('X-Request-Id');
          if (serverReqId != null && serverReqId.isNotEmpty) {
            lastRequestId = serverReqId;
          }
          // A 401 from the login itself means wrong credentials.
          if (e.response?.statusCode == 401 &&
              e.requestOptions.path != '/auth/login') {
            SessionManager.endRefusedSession(
              e.requestOptions.headers['Authorization'],
            );
          }
          return handler.next(e);
        },
      ),
    );
  }

  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    return await dio.get(path, queryParameters: queryParameters);
  }

  Future<Response> post(String path, {dynamic data}) async {
    return await dio.post(path, data: data);
  }

  Future<Response> put(String path, {dynamic data}) async {
    return await dio.put(path, data: data);
  }
}
