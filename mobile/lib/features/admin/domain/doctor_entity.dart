import 'package:equatable/equatable.dart';

/// Association between a doctor and a clinical center.
class DoctorCenterInfo extends Equatable {
  final String centerId;
  final String centerName;
  final bool isActive;
  final String effectiveFrom;
  final String? effectiveTo;

  const DoctorCenterInfo({
    required this.centerId,
    required this.centerName,
    required this.isActive,
    required this.effectiveFrom,
    this.effectiveTo,
  });

  factory DoctorCenterInfo.fromJson(Map<String, dynamic> json) =>
      DoctorCenterInfo(
        centerId: json['centerId'] as String,
        centerName: json['centerName'] as String,
        isActive: json['isActive'] as bool? ?? true,
        effectiveFrom: json['effectiveFrom'] as String,
        effectiveTo: json['effectiveTo'] as String?,
      );

  @override
  List<Object?> get props =>
      [centerId, centerName, isActive, effectiveFrom, effectiveTo];
}

/// Domain entity representing a doctor user in the platform.
class DoctorEntity extends Equatable {
  final String id;
  final String email;
  final String? displayName;
  final String? specialty;
  final bool isActive;
  final List<DoctorCenterInfo> centers;

  const DoctorEntity({
    required this.id,
    required this.email,
    this.displayName,
    this.specialty,
    required this.isActive,
    required this.centers,
  });

  factory DoctorEntity.fromJson(Map<String, dynamic> json) => DoctorEntity(
        id: json['id'] as String,
        email: json['email'] as String,
        displayName: json['displayName'] as String?,
        specialty: json['specialty'] as String?,
        isActive: json['isActive'] as bool? ?? true,
        centers: (json['centers'] as List<dynamic>? ?? [])
            .map((e) => DoctorCenterInfo.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  @override
  List<Object?> get props =>
      [id, email, displayName, specialty, isActive, centers];
}
