import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/auth_repository.dart';
import '../../domain/auth_user.dart';
import '../../../../core/errors/failures.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// Fired on app start to restore the previous session from secure storage.
class AppStarted extends AuthEvent {
  const AppStarted();
}

/// User submitted login credentials.
class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  const LoginRequested({required this.email, required this.password});

  @override
  List<Object?> get props => [email, password];
}

/// User submitted registration form.
class RegisterRequested extends AuthEvent {
  final String email;
  final String password;
  final String displayName;
  final String role;

  const RegisterRequested({
    required this.email,
    required this.password,
    required this.displayName,
    required this.role,
  });

  @override
  List<Object?> get props => [email, displayName, role];
}

/// User tapped logout.
class LogoutRequested extends AuthEvent {
  const LogoutRequested();
}

/// Dio interceptor detected a 401 — trigger token refresh.
class TokenRefreshRequested extends AuthEvent {
  const TokenRefreshRequested();
}

// ---------------------------------------------------------------------------
// States
// ---------------------------------------------------------------------------

abstract class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any auth check has been performed.
class AuthInitial extends AuthState {
  const AuthInitial();
}

/// An async auth operation is in progress.
class AuthLoading extends AuthState {
  const AuthLoading();
}

/// A valid session exists.
class Authenticated extends AuthState {
  final AuthUser user;

  const Authenticated(this.user);

  @override
  List<Object?> get props => [user];
}

/// No valid session (never logged in, logged out, or session expired).
class Unauthenticated extends AuthState {
  const Unauthenticated();
}

/// An auth operation failed.
class AuthError extends AuthState {
  final Failure failure;

  const AuthError(this.failure);

  String get message => failure.message;

  @override
  List<Object?> get props => [failure];
}

// ---------------------------------------------------------------------------
// BLoC
// ---------------------------------------------------------------------------

/// Manages the authentication lifecycle for the entire application.
///
/// Consumers listen to this BLoC to determine navigation state (see [AppRouter]).
/// The Dio client's token refresh interceptor fires [TokenRefreshRequested] when
/// a 401 is encountered and the local refresh fails.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;

  AuthBloc({required AuthRepository repository})
      : _repository = repository,
        super(const AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<LoginRequested>(_onLoginRequested);
    on<RegisterRequested>(_onRegisterRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<TokenRefreshRequested>(_onTokenRefreshRequested);
  }

  Future<void> _onAppStarted(
    AppStarted event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _repository.getCurrentUser();
    result.fold(
      (failure) => emit(const Unauthenticated()),
      (user) => user != null
          ? emit(Authenticated(user))
          : emit(const Unauthenticated()),
    );
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _repository.login(
      email: event.email,
      password: event.password,
    );
    result.fold(
      (failure) => emit(AuthError(failure)),
      (user) => emit(Authenticated(user)),
    );
  }

  Future<void> _onRegisterRequested(
    RegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    final result = await _repository.register(
      email: event.email,
      password: event.password,
      displayName: event.displayName,
      role: event.role,
    );
    result.fold(
      (failure) => emit(AuthError(failure)),
      (user) => emit(Authenticated(user)),
    );
  }

  Future<void> _onLogoutRequested(
    LogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(const AuthLoading());
    await _repository.logout();
    emit(const Unauthenticated());
  }

  Future<void> _onTokenRefreshRequested(
    TokenRefreshRequested event,
    Emitter<AuthState> emit,
  ) async {
    final result = await _repository.refreshToken();
    result.fold(
      (_) => emit(const Unauthenticated()),
      (user) => emit(Authenticated(user)),
    );
  }
}
