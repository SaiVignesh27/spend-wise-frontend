import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8080/api/v1',
);

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

class ApiClient {
  ApiClient()
      : _storage = const FlutterSecureStorage(),
        _dio = Dio(BaseOptions(
          baseUrl: apiBaseUrl,
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 20),
          headers: const {'Content-Type': 'application/json'},
        )) {
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await readAccessToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        if (kDebugMode) debugPrint('api ${options.method} ${options.path} auth=${token != null && token.isNotEmpty}');
        handler.next(options);
      },
      onError: (error, handler) async {
        // A 401 on a retried request means this endpoint refused a fresh token. The session is still valid,
        // so only the failing screen shows an error; signing out is reserved for a failed refresh below.
        final request = error.requestOptions;
        if (error.response?.statusCode != 401 ||
            request.extra['retried'] == true ||
            request.path.endsWith('/auth/login') ||
            request.path.endsWith('/auth/refresh')) {
          handler.next(error);
          return;
        }

        // Only the refresh itself may end the session. Its failure is the one sign-out path.
        final String? accessToken;
        try {
          accessToken = await _refreshAccessToken();
        } on DioException catch (refreshError) {
          if (refreshError.response?.statusCode == 401) {
            await clearTokens();
            onAuthenticationExpired?.call();
          }
          handler.next(error);
          return;
        } on FormatException {
          await clearTokens();
          onAuthenticationExpired?.call();
          handler.next(error);
          return;
        }
        if (accessToken == null) {
          await clearTokens();
          onAuthenticationExpired?.call();
          handler.next(error);
          return;
        }

        request
          ..headers['Authorization'] = 'Bearer $accessToken'
          ..extra['retried'] = true;
        try {
          handler.resolve(await _dio.fetch<dynamic>(request));
        } on DioException catch (retryError) {
          // The endpoint refused a fresh token: report it to this request only.
          handler.next(retryError);
        }
      },
    ));
  }

  static const _accessKey = 'spendwise.access';
  static const _refreshKey = 'spendwise.refresh';
  final FlutterSecureStorage _storage;
  final Dio _dio;
  // In-memory copy of the access token, so each request avoids a secure-storage read.
  // Storage stays the source of truth: it is written on every save and cleared on sign-out.
  String? _accessToken;
  String? _refreshToken;
  Future<String?>? _refreshFuture;
  void Function()? onAuthenticationExpired;

  Future<String?> _refreshAccessToken() {
    return _refreshFuture ??= _performRefresh().whenComplete(() {
      _refreshFuture = null;
    });
  }

  Future<String?> _performRefresh() async {
    final refreshToken = _refreshToken ??= await _storage.read(key: _refreshKey);
    if (refreshToken == null) return null;
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/refresh',
      data: {'refreshToken': refreshToken},
      options: Options(extra: {'retried': true}),
    );
    final data = response.data;
    if (data == null ||
        data['accessToken'] is! String ||
        data['refreshToken'] is! String) {
      throw const FormatException(
          'Refresh response did not contain valid tokens');
    }
    await _saveTokens(data);
    return data['accessToken'] as String;
  }

  Future<Map<String, dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      path,
      queryParameters: queryParameters,
    );
    return response.data ?? <String, dynamic>{};
  }

  Future<List<dynamic>> getList(
    String path, {
    Map<String, dynamic>? queryParameters,
  }) async {
    final response = await _dio.get<List<dynamic>>(
      path,
      queryParameters: queryParameters,
    );
    return response.data ?? <dynamic>[];
  }

  Future<Map<String, dynamic>> post(
    String path, {
    Object? data,
    Options? options,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      path,
      data: data,
      options: options,
    );
    return response.data ?? <String, dynamic>{};
  }

  Future<Map<String, dynamic>> put(String path, {Object? data}) async {
    final response = await _dio.put<Map<String, dynamic>>(path, data: data);
    return response.data ?? <String, dynamic>{};
  }

  Future<void> delete(String path) async {
    await _dio.delete<void>(path);
  }

  Future<void> _saveTokens(Map<String, dynamic> response) async {
    // Memory first: the session must keep working even if secure storage fails (it can on the web).
    // Storage only keeps the session across reloads, so a failed write must not break the request.
    _accessToken = response['accessToken'] as String?;
    _refreshToken = response['refreshToken'] as String?;
    try {
      await _storage.write(key: _accessKey, value: _accessToken);
      await _storage.write(key: _refreshKey, value: response['refreshToken'] as String?);
    } catch (error) {
      debugPrint('secure storage write failed; session kept in memory only: $error');
    }
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/login',
      data: {'email': email, 'password': password},
    );
    final data = response.data!;
    await _saveTokens(data);
    return data['user'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/auth/signup',
      data: {'fullName': fullName, 'email': email, 'password': password},
    );
    final data = response.data!;
    await _saveTokens(data);
    return data['user'] as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> currentUser() => get('/auth/me');

  Future<void> logout() async {
    final token = _refreshToken ??= await _storage.read(key: _refreshKey);
    try {
      if (token != null) {
        await _dio.post<void>('/auth/logout', data: {'refreshToken': token});
      }
    } finally {
      await clearTokens();
    }
  }

  Future<void> clearTokens() async {
    _accessToken = null;
    _refreshToken = null;
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
  }

  Future<String?> readAccessToken() async =>
      _accessToken ??= await _storage.read(key: _accessKey);
}
