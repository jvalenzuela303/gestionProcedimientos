import 'package:equatable/equatable.dart';

/// Represents the candidacy evaluation status for bariatric surgery.
enum CandidacyStatusType { eligible, pending, notEligible }

/// Represents a single workup item required before surgery candidacy is confirmed.
class WorkupItem extends Equatable {
  final String id;
  final String name;

  /// Category: 'laboratory', 'imaging', 'evaluation', 'specialty'
  final String category;
  final bool completed;

  const WorkupItem({
    required this.id,
    required this.name,
    required this.category,
    required this.completed,
  });

  @override
  List<Object?> get props => [id, name, category, completed];
}

/// Domain entity representing the complete candidacy evaluation for a patient.
class CandidacyEvaluationEntity extends Equatable {
  final CandidacyStatusType statusType;
  final String reasoning;
  final double? bmi;
  final double? bmiThreshold;
  final List<WorkupItem> pendingItems;
  final List<String> appliedRules;

  // ── AI enhancement fields ──────────────────────────────────────────────────

  /// Whether this evaluation was enriched with Llama 3 / Ollama analysis.
  final bool aiEnhanced;

  /// Clinical reasoning produced by the AI model (structured summary).
  final String? aiReasoning;

  /// AI confidence score from 0.0 (low) to 1.0 (high).
  final double? aiConfidenceScore;

  /// Whether the AI flagged this case for mandatory human clinical review.
  final bool requiresHumanReview;

  /// Clinical alerts surfaced by the AI (e.g. incomplete studies, risk flags).
  final List<String> alertas;

  const CandidacyEvaluationEntity({
    required this.statusType,
    required this.reasoning,
    this.bmi,
    this.bmiThreshold,
    required this.pendingItems,
    required this.appliedRules,
    this.aiEnhanced = false,
    this.aiReasoning,
    this.aiConfidenceScore,
    this.requiresHumanReview = false,
    this.alertas = const [],
  });

  /// Maps backend JSON (CandidacyEvaluationResponse) to this domain entity.
  ///
  /// Backend status values: "ELIGIBLE", "PENDING", "NOT_ELIGIBLE", "CONTRAINDICATED"
  ///
  /// Field mapping (backend → entity):
  ///   reason        → reasoning
  ///   pendingItems  → List<String> converted to List<WorkupItem>
  ///   aiUsed        → aiEnhanced
  ///   aiConfidence  → aiConfidenceScore
  factory CandidacyEvaluationEntity.fromJson(Map<String, dynamic> json) {
    final statusRaw = (json['status'] as String? ?? 'PENDING').toUpperCase();
    final statusType = switch (statusRaw) {
      'ELIGIBLE' => CandidacyStatusType.eligible,
      'NOT_ELIGIBLE' => CandidacyStatusType.notEligible,
      _ => CandidacyStatusType.pending,
    };

    // Backend sends pendingItems as List<String>. Guard against both
    // plain strings and legacy map format for forward-compatibility.
    final pendingItemsRaw =
        (json['pendingItems'] as List<dynamic>?) ?? [];
    final pendingItems = pendingItemsRaw.map((e) {
      if (e is Map<String, dynamic>) {
        return WorkupItem(
          id: e['id'] as String? ?? e['name'] as String? ?? '',
          name: e['name'] as String? ?? '',
          category: (e['category'] as String? ?? 'evaluation').toLowerCase(),
          completed: e['completed'] as bool? ?? false,
        );
      } else {
        // Backend sends plain strings (e.g. "Hemograma completo")
        final name = e.toString();
        return WorkupItem(
          id: name,
          name: name,
          category: 'evaluation',
          completed: false,
        );
      }
    }).toList();

    final appliedRulesRaw = (json['appliedRules'] as List<dynamic>?) ?? [];
    final appliedRules =
        appliedRulesRaw.map((e) => e.toString()).toList();

    final alertasRaw = (json['alertas'] as List<dynamic>?) ?? [];
    final alertas = alertasRaw.map((e) => e.toString()).toList();

    return CandidacyEvaluationEntity(
      statusType: statusType,
      // Backend field is 'reason'; fallback to 'reasoning' for compatibility
      reasoning: json['reason'] as String? ??
          json['reasoning'] as String? ?? '',
      bmi: (json['bmi'] as num?)?.toDouble(),
      bmiThreshold: (json['bmiThreshold'] as num?)?.toDouble(),
      pendingItems: pendingItems,
      appliedRules: appliedRules,
      // Backend field is 'aiUsed'; fallback to 'aiEnhanced' for compatibility
      aiEnhanced: json['aiUsed'] as bool? ??
          json['aiEnhanced'] as bool? ?? false,
      aiReasoning: json['aiReasoning'] as String?,
      // Backend field is 'aiConfidence'; fallback to 'aiConfidenceScore'
      aiConfidenceScore: (json['aiConfidence'] as num?)?.toDouble() ??
          (json['aiConfidenceScore'] as num?)?.toDouble(),
      requiresHumanReview: json['requiresHumanReview'] as bool? ?? false,
      alertas: alertas,
    );
  }

  /// Total items count (all items regardless of completion).
  int get totalItems => pendingItems.length;

  /// Count of completed items.
  int get completedCount => pendingItems.where((i) => i.completed).length;

  /// Completion progress from 0.0 to 1.0.
  double get completionProgress =>
      totalItems == 0 ? 1.0 : completedCount / totalItems;

  /// Returns items grouped by category.
  Map<String, List<WorkupItem>> get itemsByCategory {
    final map = <String, List<WorkupItem>>{};
    for (final item in pendingItems) {
      map.putIfAbsent(item.category, () => []).add(item);
    }
    return map;
  }

  @override
  List<Object?> get props => [
        statusType,
        reasoning,
        bmi,
        bmiThreshold,
        pendingItems,
        appliedRules,
        aiEnhanced,
        aiReasoning,
        aiConfidenceScore,
        requiresHumanReview,
        alertas,
      ];
}
