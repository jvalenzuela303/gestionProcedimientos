import 'package:equatable/equatable.dart';

/// Domain entity representing an AI-generated clinical summary for a bariatric patient.
///
/// Produced by the Llama 3 model via Ollama on the backend.
/// Always requires physician review before clinical use ([requiresHumanReview] = true).
class ClinicalSummaryEntity extends Equatable {
  final String patientId;
  final String clinicalCenterId;

  /// Executive paragraph summarising the patient's overall clinical status.
  final String resumenEjecutivo;

  /// Current clinical phase (e.g. PRE_OPERATORIO, POST_OP_MES_3, SEGUIMIENTO_LARGO_PLAZO).
  final String faseActual;

  final List<String> logrosPrincipales;
  final List<String> alertasActivas;
  final List<String> recomendacionesInmediatas;
  final List<String> proximosPasos;

  /// AI confidence score (0.0–1.0). Below 0.6 means low confidence.
  final double confidenceScore;

  /// Always true — AI output is supplementary, not a clinical decision.
  final bool requiresHumanReview;

  /// UUID of the persisted IaRecommendation for audit trail. Null if AI was unavailable.
  final String? aiRecommendationId;

  /// Whether the Ollama model was actually invoked (false = deterministic fallback).
  final bool aiGenerated;

  final DateTime generatedAt;

  const ClinicalSummaryEntity({
    required this.patientId,
    required this.clinicalCenterId,
    required this.resumenEjecutivo,
    required this.faseActual,
    required this.logrosPrincipales,
    required this.alertasActivas,
    required this.recomendacionesInmediatas,
    required this.proximosPasos,
    required this.confidenceScore,
    required this.requiresHumanReview,
    this.aiRecommendationId,
    required this.aiGenerated,
    required this.generatedAt,
  });

  factory ClinicalSummaryEntity.fromJson(Map<String, dynamic> json) {
    List<String> _stringList(dynamic raw) {
      if (raw == null) return [];
      return (raw as List<dynamic>).map((e) => e.toString()).toList();
    }

    return ClinicalSummaryEntity(
      patientId: json['patientId'] as String,
      clinicalCenterId: json['clinicalCenterId'] as String,
      resumenEjecutivo: json['resumenEjecutivo'] as String? ??
          'Resumen no disponible.',
      faseActual: json['faseActual'] as String? ?? 'NO_DETERMINADO',
      logrosPrincipales: _stringList(json['logrosPrincipales']),
      alertasActivas: _stringList(json['alertasActivas']),
      recomendacionesInmediatas: _stringList(json['recomendacionesInmediatas']),
      proximosPasos: _stringList(json['proximosPasos']),
      confidenceScore: (json['confidenceScore'] as num?)?.toDouble() ?? 0.0,
      requiresHumanReview: json['requiresHumanReview'] as bool? ?? true,
      aiRecommendationId: json['aiRecommendationId'] as String?,
      aiGenerated: json['aiGenerated'] as bool? ?? false,
      generatedAt: json['generatedAt'] != null
          ? DateTime.parse(json['generatedAt'] as String)
          : DateTime.now(),
    );
  }

  /// Human-readable label for the clinical phase.
  String get faseLabel {
    return switch (faseActual) {
      'PRE_EVALUACION' => 'Pre-evaluación',
      'PRE_OPERATORIO' => 'Pre-operatorio',
      'POST_OP_TEMPRANO' => 'Post-op temprano',
      'POST_OP_MES_3' => 'Post-op 3 meses',
      'POST_OP_MES_6' => 'Post-op 6 meses',
      'POST_OP_MES_12' => 'Post-op 12 meses',
      'SEGUIMIENTO_LARGO_PLAZO' => 'Seguimiento largo plazo',
      _ => faseActual,
    };
  }

  /// Confidence as a percentage string (e.g. "82%").
  String get confidencePercent =>
      '${(confidenceScore * 100).round()}%';

  /// True when the AI confidence is considered reliable (>= 0.6).
  bool get isHighConfidence => confidenceScore >= 0.6;

  @override
  List<Object?> get props => [
        patientId,
        resumenEjecutivo,
        faseActual,
        logrosPrincipales,
        alertasActivas,
        recomendacionesInmediatas,
        proximosPasos,
        confidenceScore,
        aiGenerated,
        generatedAt,
      ];
}
