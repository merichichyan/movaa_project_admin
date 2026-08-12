import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  static const String baseUrl = 'https://movaa-project-back.onrender.com/api';
  static const String _tokenKey = 'admin_auth_token';
  late final Dio dio;

  String? _token;

  ApiClient({String? initialBaseUrl}) {
    dio = Dio(
      BaseOptions(
        baseUrl: initialBaseUrl ?? baseUrl,
        connectTimeout: const Duration(seconds: 45),
        receiveTimeout: const Duration(seconds: 45),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (_token != null && _token!.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $_token';
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) async {
          // If 401 Unauthorized occurs, clear session
          if (e.response?.statusCode == 401) {
            clearToken();
          }

          // If connection or response times out (e.g. Render free tier cold start waking up), retry once automatically
          if ((e.type == DioExceptionType.connectionTimeout ||
                  e.type == DioExceptionType.receiveTimeout ||
                  e.type == DioExceptionType.connectionError) &&
              (e.requestOptions.extra['retried'] != true)) {
            e.requestOptions.extra['retried'] = true;
            await Future.delayed(const Duration(seconds: 3));
            try {
              final response = await dio.fetch(e.requestOptions);
              return handler.resolve(response);
            } catch (retryErr) {
              if (retryErr is DioException) {
                return handler.next(retryErr);
              }
            }
          }
          return handler.next(e);
        },
      ),
    );
  }

  Future<void> initSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _token = prefs.getString(_tokenKey);
    } catch (_) {}
  }

  Future<void> setToken(String token) async {
    _token = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
    } catch (_) {}
  }

  Future<void> clearToken() async {
    _token = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    } catch (_) {}
  }

  bool get isAuthenticated => _token != null && _token!.isNotEmpty;
}
