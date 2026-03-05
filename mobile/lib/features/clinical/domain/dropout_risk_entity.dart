import 'package:equatable/equatable.dart';

/// Domain entity representing the hybrid dropout risk prediction for a patient.
///
/// Combines a deterministic score (0–100) with optional AI-generated retention
/// strategies from the Llama 3 model.
class DropoutRiskEntity extends Equatable {
  final String patientId;
  final String clinicalCenterId;

  /// Deterministic risk score in [0, 100].
  final int riskScore;

  /// Categorical risk level: LOW, MODERATE, HIGH, CRITICAL.
  final String riskLevel;

  /// Human-readable descriptions of active risk factors.
  final List<String> activeRiskFactors;

  /// AI-generated retention strategy text. Null if AI was unavailable or risk is LOW.
  final String? retentionStrategies;

  /// UUID of the IaRecommendation for audit trail. Null if AI was not invoked.
  final String? aiRecommendationId;

  /// Whether an AI recommendation was generated.
  final bool aiRecommendationGenerated;

  final DateTime assessedAt;

  const DropoutRiskEntity({
    required this.patientId,
    required this.clinicalCenterId,
    required this.riskScore,
    required this.riskLevel,
    required this.activeRiskFactors,
    this.retentionStrategies,
    this.aiRecommendationId,
    required this.aiRecommendationGenerated,
    required this.assessedAt,
  });

  factory DropoutRiskEntity.fromJson(Map<String, dynamic> json) {
    return DropoutRiskEntity(
      patientId: json['patientId'] as String? ?? '',
      clinicalCenterId: json['clinicalCenterId'] as String? ?? '',
      riskScore: json['riskScore'] as int? ?? 0,
      riskLevel: json['riskLevel'] as String? ?? 'LOW',
      activeRiskFactors: (json['activeRiskFactors'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      retentionStrategies: json['retentionStrategies'] as String?,
      aiRecommendationId: json['aiRecommendationId'] as String?,
      aiRecommendationGenerated:
          json['aiRecommendationGenerated'] as bool? ?? false,
      assessedAt: json['assessedAt'] != null
          ? DateTime.parse(json['assessedAt'] as String)
          : DateTime.now(),
    );
  }

  /// Human-readable label for the risk level.
  String get riskLevelLabel {
    return switch (riskLevel) {
      'LOW' => 'Bajo',
      'MODERATE' => 'Moderado',
      'HIGH' => 'Alto',
      'CRITICAL' => 'Crítico',
      _ => riskLevel,
    };
  }

  /// Risk level as a percentage string (e.g. "72%").
  String get riskPercent => '$riskScore%';

  /// Returns true when intervention is recommended (MODERATE or higher).
  bool get requiresIntervention =>
      riskLevel == 'MODERATE' || riskLevel == 'HIGH' || riskLevel == 'CRITICAL';

  @override
  List<Object?> get props => [patientId, riskScore, riskLevel, assessedAt];
}
