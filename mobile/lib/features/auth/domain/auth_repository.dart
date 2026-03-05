import 'package:dartz/dartz.dart';

import '../../../core/errors/failures.dart';
import 'auth_user.dart';

/// Abstract interface for all authentication operations.
/// Implemented by [AuthRepositoryImpl] in the data layer.
abstract class AuthRepository {
  /// Authenticates with email and password.
  /// On success, stores access and refresh tokens in secure storage.
  Future<Either<Failure, AuthUser>> login({
    required String email,
    required String password,
  });

  /// Registers a new user account.
  Future<Either<Failure, AuthUser>> register({
    required String email,
    required String password,
    required String displayName,
    required String role,
  });

  /// Logs out the current user and clears all stored tokens.
  Future<Either<Failure, Unit>> logout();

  /// Refreshes the access token using the stored refresh token.
  Future<Either<Failure, AuthUser>> refreshToken();

  /// Returns the currently authenticated user from local storage,
  /// or null if no session is active.
  Future<Either<Failure, AuthUser?>> getCurrentUser();
}
