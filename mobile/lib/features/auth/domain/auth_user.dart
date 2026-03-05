import 'package:equatable/equatable.dart';

/// Authenticated user entity (domain layer).
/// Contains only the minimum data needed for navigation and display.
class AuthUser extends Equatable {
  final String id;
  final String email;
  final String displayName;
  final String role; // 'patient' | 'doctor' | 'coordinator' | 'admin'
  final String accessToken;
  final String refreshToken;

  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
  });

  bool get isDoctor => role == 'doctor' || role == 'coordinator';
  bool get isPatient => role == 'patient';
  bool get isAdmin => role == 'admin';

  AuthUser copyWith({
    String? id,
    String? email,
    String? displayName,
    String? role,
    String? accessToken,
    String? refreshToken,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
    );
  }

  @override
  List<Object?> get props =>
      [id, email, displayName, role, accessToken, refreshToken];
}
