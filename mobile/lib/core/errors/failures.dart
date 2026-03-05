import 'package:equatable/equatable.dart';

/// Base class for all domain-layer failures.
/// Use [Either<Failure, T>] as the return type of all use cases and repositories.
abstract class Failure extends Equatable {
  final String message;
  final String? code;

  const Failure({required this.message, this.code});

  @override
  List<Object?> get props => [message, code];
}

/// Failure originating from remote API calls (non-2xx responses, timeouts, etc.).
class ServerFailure extends Failure {
  final int? statusCode;

  const ServerFailure({
    required super.message,
    super.code,
    this.statusCode,
  });

  @override
  List<Object?> get props => [message, code, statusCode];
}

/// Failure originating from local SQLite / Drift operations.
class CacheFailure extends Failure {
  const CacheFailure({required super.message, super.code});
}

/// Failure when the device has no active internet connection.
class NetworkFailure extends Failure {
  const NetworkFailure({
    super.message = 'Sin conexión a internet. Los datos se guardarán localmente.',
    super.code = 'NO_NETWORK',
  });
}

/// Failure originating from AES encryption / decryption operations.
class EncryptionFailure extends Failure {
  const EncryptionFailure({required super.message, super.code = 'ENCRYPTION_ERROR'});
}

/// Failure when JWT access token has expired and refresh also failed.
class AuthFailure extends Failure {
  const AuthFailure({
    super.message = 'Sesión expirada. Por favor inicie sesión nuevamente.',
    super.code = 'AUTH_EXPIRED',
  });
}

/// Failure when login credentials are invalid (wrong email or password).
class InvalidCredentialsFailure extends Failure {
  const InvalidCredentialsFailure({
    super.message = 'Correo o contraseña incorrectos.',
    super.code = 'INVALID_CREDENTIALS',
  });
}

/// Failure when input validation does not pass domain rules.
class ValidationFailure extends Failure {
  final Map<String, String> fieldErrors;

  const ValidationFailure({
    required super.message,
    super.code = 'VALIDATION_ERROR',
    this.fieldErrors = const {},
  });

  @override
  List<Object?> get props => [message, code, fieldErrors];
}

/// Failure when a sync conflict is detected (HTTP 409).
class SyncConflictFailure extends Failure {
  final String entityType;
  final String entityId;
  final Map<String, dynamic> serverVersion;

  const SyncConflictFailure({
    required super.message,
    required this.entityType,
    required this.entityId,
    required this.serverVersion,
    super.code = 'SYNC_CONFLICT',
  });

  @override
  List<Object?> get props => [message, code, entityType, entityId, serverVersion];
}

/// Failure when a requested resource is not found locally or remotely.
class NotFoundFailure extends Failure {
  const NotFoundFailure({
    required super.message,
    super.code = 'NOT_FOUND',
  });
}
