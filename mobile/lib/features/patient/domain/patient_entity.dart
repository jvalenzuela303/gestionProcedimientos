import 'package:equatable/equatable.dart';

/// Bariatric patient lifecycle stage.
enum PatientLifecycleStage { candidate, preOp, postOp, followUp, discharged }

/// Candidacy evaluation outcome.
enum PatientCandidacyStatus { pending, approved, rejected, onHold }

/// Domain entity representing a bariatric patient.
///
/// PII fields (name, phone, dob) are stored encrypted in the data layer.
/// This entity holds decrypted values for in-memory use ONLY.
class PatientEntity extends Equatable {
  final String id;
  final String userId;
  final String name;
  final String? phone;
  final DateTime? dateOfBirth;
  final double? bmi;
  final double? weightKg;
  final double? heightCm;
  final List<String> comorbidities;
  final List<String> allergies;
  final List<String> previousSurgeries;

  /// Previous weight-loss treatments attempted (conservative management history).
  /// Per IFSO 2022, documented evidence of failed conservative treatment supports
  /// surgical candidacy. Examples: "Dieta hipocalórica", "Orlistat", "Balón intragástrico".
  final List<String> previousTreatments;

  final PatientLifecycleStage lifecycleStage;
  final PatientCandidacyStatus candidacyStatus;
  final String? assignedDoctorId;
  final int gamificationScore;
  final int currentStreak;
  final int longestStreak;
  final List<String> badges;
  final DateTime updatedAt;

  const PatientEntity({
    required this.id,
    required this.userId,
    required this.name,
    this.phone,
    this.dateOfBirth,
    this.bmi,
    this.weightKg,
    this.heightCm,
    this.comorbidities = const [],
    this.allergies = const [],
    this.previousSurgeries = const [],
    this.previousTreatments = const [],
    required this.lifecycleStage,
    required this.candidacyStatus,
    this.assignedDoctorId,
    this.gamificationScore = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.badges = const [],
    required this.updatedAt,
  });

  /// Computed age from [dateOfBirth].
  int? get age {
    if (dateOfBirth == null) return null;
    final now = DateTime.now();
    int years = now.year - dateOfBirth!.year;
    if (now.month < dateOfBirth!.month ||
        (now.month == dateOfBirth!.month && now.day < dateOfBirth!.day)) {
      years--;
    }
    return years;
  }

  /// Computes ideal weight using Broca formula (simplified).
  double? get idealWeightKg {
    if (heightCm == null) return null;
    // Broca: ideal = (height_cm - 100) * 0.9 (approximate)
    return (heightCm! - 100) * 0.9;
  }

  /// Percentage of excess weight loss — requires [weightKg] and [idealWeightKg].
  double? excessWeightLossPercent(double initialWeightKg) {
    if (weightKg == null || idealWeightKg == null) return null;
    final excessInitial = initialWeightKg - idealWeightKg!;
    if (excessInitial <= 0) return null;
    final lost = initialWeightKg - weightKg!;
    return (lost / excessInitial) * 100;
  }

  String get lifecycleLabel {
    switch (lifecycleStage) {
      case PatientLifecycleStage.candidate:
        return 'Candidato';
      case PatientLifecycleStage.preOp:
        return 'Pre-quirúrgico';
      case PatientLifecycleStage.postOp:
        return 'Post-operatorio';
      case PatientLifecycleStage.followUp:
        return 'Seguimiento';
      case PatientLifecycleStage.discharged:
        return 'Alta';
    }
  }

  PatientEntity copyWith({
    String? id,
    String? userId,
    String? name,
    String? phone,
    DateTime? dateOfBirth,
    double? bmi,
    double? weightKg,
    double? heightCm,
    List<String>? comorbidities,
    List<String>? allergies,
    List<String>? previousSurgeries,
    List<String>? previousTreatments,
    PatientLifecycleStage? lifecycleStage,
    PatientCandidacyStatus? candidacyStatus,
    String? assignedDoctorId,
    int? gamificationScore,
    int? currentStreak,
    int? longestStreak,
    List<String>? badges,
    DateTime? updatedAt,
  }) {
    return PatientEntity(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      bmi: bmi ?? this.bmi,
      weightKg: weightKg ?? this.weightKg,
      heightCm: heightCm ?? this.heightCm,
      comorbidities: comorbidities ?? this.comorbidities,
      allergies: allergies ?? this.allergies,
      previousSurgeries: previousSurgeries ?? this.previousSurgeries,
      previousTreatments: previousTreatments ?? this.previousTreatments,
      lifecycleStage: lifecycleStage ?? this.lifecycleStage,
      candidacyStatus: candidacyStatus ?? this.candidacyStatus,
      assignedDoctorId: assignedDoctorId ?? this.assignedDoctorId,
      gamificationScore: gamificationScore ?? this.gamificationScore,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      badges: badges ?? this.badges,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        userId,
        name,
        phone,
        dateOfBirth,
        bmi,
        weightKg,
        heightCm,
        comorbidities,
        allergies,
        previousSurgeries,
        previousTreatments,
        lifecycleStage,
        candidacyStatus,
        assignedDoctorId,
        gamificationScore,
        currentStreak,
        longestStreak,
        badges,
        updatedAt,
      ];
}
