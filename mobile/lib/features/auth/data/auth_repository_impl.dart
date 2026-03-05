import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:logger/logger.dart';

import '../../../core/errors/failures.dart';
import '../domain/auth_repository.dart';
import '../domain/auth_user.dart';

const _kAccessToken = 'access_token';
const _kRefreshToken = 'refresh_token';
const _kUserId = 'user_id';
const _kUserEmail = 'user_email';
const _kUserDisplayName = 'user_display_name';
const _kUserRole = 'user_role';

/// Concrete implementation of [AuthRepository].
///
/// Uses Dio for API calls and [FlutterSecureStorage] for token persistence.
/// All token storage/retrieval is done through secure storage — never
/// SharedPreferences or plain files.
class AuthRepositoryImpl implements AuthRepository {
  final Dio _dio;
  final FlutterSecureStorage _storage;
  final Logger _logger;

  AuthRepositoryImpl({
    required Dio dio,
    required FlutterSecureStorage storage,
    Logger? logger,
  })  : _dio = dio,
        _storage = storage,
        _logger = logger ?? Logger();

  @override
  Future<Either<Failure, AuthUser>> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'username': email,
        'password': password,
      });

      final user = _parseUserFromResponse(response.data as Map<String, dynamic>);
      await _persistSession(user);
      return Right(user);
    } on DioException catch (e) {
      // 401 during login = wrong credentials, not expired session
      if (e.response?.statusCode == 401) {
        return const Left(InvalidCredentialsFailure());
      }
      return Left(_mapDioError(e));
    } catch (e) {
      _logger.e('AuthRepositoryImpl.login error', error: e);
      return Left(ServerFailure(message: 'Error inesperado: $e'));
    }
  }

  @override
  Future<Either<Failure, AuthUser>> register({
    required String email,
    required String password,
    required String displayName,
    required String role,
  }) async {
    try {
      final response = await _dio.post('/auth/register', data: {
        'email': email,
        'password': password,
        'display_name': displayName,
        'role': role,
      });

      final user = _parseUserFromResponse(response.data as Map<String, dynamic>);
      await _persistSession(user);
      return Right(user);
    } on DioException catch (e) {
      return Left(_mapDioError(e));
    } catch (e) {
      _logger.e('AuthRepositoryImpl.register error', error: e);
      return Left(ServerFailure(message: 'Error inesperado: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> logout() async {
    try {
      // Best-effort server-side logout — enviar refreshToken para revocar en backend
      final refreshToken = await _storage.read(key: _kRefreshToken);
      if (refreshToken != null) {
        await _dio
            .post('/auth/logout', data: {'refreshToken': refreshToken})
            // ignore: avoid_catches_without_on_clauses
            .catchError((Object _) => Response(
                  requestOptions: RequestOptions(path: '/auth/logout'),
                  statusCode: 0,
                ));
      }
    } catch (_) {}

    await _clearSession();
    return const Right(unit);
  }

  @override
  Future<Either<Failure, AuthUser>> refreshToken() async {
    final refreshToken = await _storage.read(key: _kRefreshToken);
    if (refreshToken == null) {
      return const Left(AuthFailure());
    }

    try {
      final response = await _dio.post('/auth/refresh', data: {
        'refreshToken': refreshToken,
      });

      final data = response.data as Map<String, dynamic>;
      final newAccessToken = data['accessToken'] as String;
      final newRefreshToken = data['refreshToken'] as String? ?? refreshToken;

      await _storage.write(key: _kAccessToken, value: newAccessToken);
      await _storage.write(key: _kRefreshToken, value: newRefreshToken);

      final currentUser = await getCurrentUser();
      return currentUser.fold(
        (f) => Left(f),
        (user) => user != null
            ? Right(user.copyWith(
                accessToken: newAccessToken,
                refreshToken: newRefreshToken,
              ))
            : const Left(AuthFailure()),
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        await _clearSession();
        return const Left(AuthFailure());
      }
      return Left(_mapDioError(e));
    }
  }

  @override
  Future<Either<Failure, AuthUser?>> getCurrentUser() async {
    try {
      final id = await _storage.read(key: _kUserId);
      final email = await _storage.read(key: _kUserEmail);
      final displayName = await _storage.read(key: _kUserDisplayName);
      final role = await _storage.read(key: _kUserRole);
      final accessToken = await _storage.read(key: _kAccessToken);
      final refreshToken = await _storage.read(key: _kRefreshToken);

      // Guard against empty strings: on some Android versions
      // encryptedSharedPreferences.delete() may leave an empty value
      // instead of truly removing the key.
      final hasValidData = id != null && id.isNotEmpty &&
          email != null && email.isNotEmpty &&
          accessToken != null && accessToken.isNotEmpty;

      if (!hasValidData) {
        return const Right(null);
      }

      // Check JWT expiry locally to avoid restoring an expired session.
      // If the access token is expired but the refresh token is still valid,
      // AuthBloc / DioClient will handle the refresh on the first API call.
      // We only reject if the access token is clearly invalid AND there is no
      // refresh token to fall back on.
      if (_isTokenExpired(accessToken) &&
          (refreshToken == null || refreshToken.isEmpty)) {
        _logger.w('AuthRepositoryImpl.getCurrentUser: '
            'access token expired and no refresh token — clearing session.');
        await _clearSession();
        return const Right(null);
      }

      return Right(AuthUser(
        id: id,
        email: email,
        displayName: displayName ?? '',
        role: role ?? 'patient',
        accessToken: accessToken,
        refreshToken: refreshToken ?? '',
      ));
    } catch (e) {
      return Left(CacheFailure(message: 'Error leyendo sesión: $e'));
    }
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  AuthUser _parseUserFromResponse(Map<String, dynamic> data) {
    final userMap = data['user'] as Map<String, dynamic>?;
    final email = userMap?['email'] as String? ?? '';
    final role = (userMap?['role'] as String? ?? 'PATIENT').toLowerCase();
    return AuthUser(
      id: userMap?['id'] as String? ?? '',
      email: email,
      displayName: email, // backend no tiene displayName — usamos email
      role: role,
      accessToken: data['accessToken'] as String,
      refreshToken: data['refreshToken'] as String,
    );
  }

  Future<void> _persistSession(AuthUser user) async {
    await Future.wait([
      _storage.write(key: _kUserId, value: user.id),
      _storage.write(key: _kUserEmail, value: user.email),
      _storage.write(key: _kUserDisplayName, value: user.displayName),
      _storage.write(key: _kUserRole, value: user.role),
      _storage.write(key: _kAccessToken, value: user.accessToken),
      _storage.write(key: _kRefreshToken, value: user.refreshToken),
    ]);
  }

  /// Clears all auth keys from secure storage.
  ///
  /// Uses a write-then-delete strategy because with
  /// [AndroidOptions.encryptedSharedPreferences] some Android versions may
  /// leave the key in storage (with an empty value) instead of fully removing
  /// it. Writing an empty string first ensures the key is invalidated even if
  /// the subsequent delete() call is a no-op.
  Future<void> _clearSession() async {
    const keys = [
      _kUserId,
      _kUserEmail,
      _kUserDisplayName,
      _kUserRole,
      _kAccessToken,
      _kRefreshToken,
    ];
    // Overwrite with empty values first — belt-and-suspenders for Android
    // encryptedSharedPreferences edge cases.
    await Future.wait(keys.map((k) => _storage.write(key: k, value: '')));
    // Then delete the keys properly.
    await Future.wait(keys.map((k) => _storage.delete(key: k)));
  }

  /// Decodes the JWT payload and checks whether the token has expired.
  ///
  /// Returns [true] if the token is definitely expired or cannot be decoded.
  /// Returns [false] if the token is still valid OR has no expiry claim.
  bool _isTokenExpired(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return true;

      // JWT payload is base64url-encoded (no padding)
      String payload = parts[1];
      // Pad to a multiple of 4 for standard base64 decoding
      switch (payload.length % 4) {
        case 2:
          payload += '==';
        case 3:
          payload += '=';
      }

      final decoded = utf8.decode(base64Url.decode(payload));
      final map = json.decode(decoded) as Map<String, dynamic>;
      final exp = map['exp'] as int?;
      if (exp == null) return false; // No expiry claim — treat as valid

      final expiry = DateTime.fromMillisecondsSinceEpoch(exp * 1000);
      return DateTime.now().isAfter(expiry);
    } catch (e) {
      _logger.w('AuthRepositoryImpl._isTokenExpired: could not decode JWT: $e');
      return true; // Decode error → treat as expired for safety
    }
  }

  Failure _mapDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.sendTimeout:
        return const NetworkFailure();
      case DioExceptionType.connectionError:
        return const NetworkFailure();
      case DioExceptionType.badResponse:
        final status = e.response?.statusCode;
        if (status == 401) return const AuthFailure();
        if (status == 422) {
          return ValidationFailure(
            message: e.response?.data?['message'] ?? 'Datos inválidos.',
          );
        }
        return ServerFailure(
          message: e.response?.data?['message'] ?? 'Error del servidor.',
          statusCode: status,
        );
      default:
        return ServerFailure(message: 'Error de conexión: ${e.message}');
    }
  }
}
