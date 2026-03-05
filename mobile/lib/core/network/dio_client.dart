import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';

/// Storage keys — must match keys used in AuthRepositoryImpl.
const _kAccessToken = 'access_token';
const _kRefreshToken = 'refresh_token';
const _kRefreshEndpoint = '/auth/refresh';

/// Auth endpoints that must NOT trigger the 401 → refresh retry logic.
const _kAuthEndpoints = ['/auth/login', '/auth/refresh', '/auth/logout'];

/// Singleton Dio client with automatic JWT attach and refresh-on-401.
///
/// Initialization flow:
/// 1. Every outgoing request gets `Authorization: Bearer {access_token}`.
/// 2. On HTTP 401, the interceptor calls the refresh endpoint with the stored
///    refresh_token.
/// 3. On success, both tokens are updated in secure storage and the original
///    request is retried transparently.
/// 4. On refresh failure, [onSessionExpired] is called so the app can
///    navigate to the login screen.
class DioClient {
  late final Dio _dio;
  final FlutterSecureStorage _storage;
  final Logger _logger;
  final String baseUrl;

  /// Called when both access and refresh tokens have expired.
  /// Typically navigates to /login and clears app state.
  final void Function()? onSessionExpired;

  DioClient({
    required this.baseUrl,
    required FlutterSecureStorage storage,
    Logger? logger,
    this.onSessionExpired,
  })  : _storage = storage,
        _logger = logger ?? Logger() {
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'X-App-Version': '1.0.0',
        'X-Platform': 'flutter',
      },
    ));

    _dio.interceptors.add(_buildAuthInterceptor());
    _dio.interceptors.add(_buildLoggingInterceptor());
  }

  Dio get dio => _dio;

  // ---------------------------------------------------------------------------
  // Auth interceptor
  // ---------------------------------------------------------------------------

  QueuedInterceptorsWrapper _buildAuthInterceptor() {
    return QueuedInterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await _storage.read(key: _kAccessToken);
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (DioException error, handler) async {
        // Only intercept 401 for protected endpoints.
        // Auth endpoints (login, refresh, logout) must pass 401 through directly.
        final path = error.requestOptions.path;
        final isAuthEndpoint =
            _kAuthEndpoints.any((e) => path.contains(e));
        if (error.response?.statusCode != 401 || isAuthEndpoint) {
          return handler.next(error);
        }

        _logger.w('DioClient: 401 received — attempting token refresh.');

        try {
          final refreshed = await _tryRefreshToken();
          if (!refreshed) {
            _logger.w('DioClient: token refresh failed — session expired.');
            onSessionExpired?.call();
            return handler.reject(error);
          }

          // Retry original request with new token
          final newToken = await _storage.read(key: _kAccessToken);
          final retryOptions = error.requestOptions;
          retryOptions.headers['Authorization'] = 'Bearer $newToken';

          final response = await _dio.fetch(retryOptions);
          return handler.resolve(response);
        } catch (e) {
          _logger.e('DioClient: error during token refresh retry.', error: e);
          onSessionExpired?.call();
          return handler.reject(error);
        }
      },
    );
  }

  /// Calls the refresh endpoint. Returns true on success, false on failure.
  Future<bool> _tryRefreshToken() async {
    final refreshToken = await _storage.read(key: _kRefreshToken);
    if (refreshToken == null || refreshToken.isEmpty) return false;

    try {
      // Use a fresh Dio instance to avoid re-triggering the auth interceptor
      final refreshDio = Dio(BaseOptions(baseUrl: baseUrl));
      final response = await refreshDio.post(
        _kRefreshEndpoint,
        data: {'refreshToken': refreshToken},
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        final newAccess = data['accessToken'] as String?;
        final newRefresh = data['refreshToken'] as String?;

        if (newAccess != null) {
          await _storage.write(key: _kAccessToken, value: newAccess);
        }
        if (newRefresh != null) {
          await _storage.write(key: _kRefreshToken, value: newRefresh);
        }
        return true;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // Logging interceptor (masks sensitive headers)
  // ---------------------------------------------------------------------------

  InterceptorsWrapper _buildLoggingInterceptor() {
    return InterceptorsWrapper(
      onRequest: (options, handler) {
        // Mask Authorization header in logs
        final maskedHeaders = Map<String, dynamic>.from(options.headers);
        if (maskedHeaders.containsKey('Authorization')) {
          maskedHeaders['Authorization'] = 'Bearer ***';
        }
        _logger.d(
          'DioClient --> ${options.method} ${options.path}',
          error: {'headers': maskedHeaders},
        );
        handler.next(options);
      },
      onResponse: (response, handler) {
        _logger.d(
          'DioClient <-- ${response.statusCode} ${response.requestOptions.path}',
        );
        handler.next(response);
      },
      onError: (error, handler) {
        _logger.e(
          'DioClient ERROR ${error.response?.statusCode} '
          '${error.requestOptions.path}: ${error.message}',
        );
        handler.next(error);
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Helper methods
  // ---------------------------------------------------------------------------

  Future<Response<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _dio.get<T>(path, queryParameters: queryParameters, options: options);

  Future<Response<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) =>
      _dio.post<T>(path,
          data: data, queryParameters: queryParameters, options: options);

  Future<Response<T>> put<T>(
    String path, {
    dynamic data,
    Options? options,
  }) =>
      _dio.put<T>(path, data: data, options: options);

  Future<Response<T>> patch<T>(
    String path, {
    dynamic data,
    Options? options,
  }) =>
      _dio.patch<T>(path, data: data, options: options);

  Future<Response<T>> delete<T>(
    String path, {
    Options? options,
  }) =>
      _dio.delete<T>(path, options: options);
}
