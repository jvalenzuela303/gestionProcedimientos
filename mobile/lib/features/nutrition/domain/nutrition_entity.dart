import 'package:equatable/equatable.dart';

// ---------------------------------------------------------------------------
// Individual meal entry entity (Phase 6)
// ---------------------------------------------------------------------------

/// Represents a single food item or meal logged by the patient.
class MealEntryEntity extends Equatable {
  final String id;
  final String patientId;
  final DateTime logDate;

  /// One of: BREAKFAST, MID_MORNING, LUNCH, AFTERNOON, DINNER, SNACK
  final String mealType;

  final String foodName;
  final String? quantity;
  final String? notes;
  final DateTime loggedAt;

  const MealEntryEntity({
    required this.id,
    required this.patientId,
    required this.logDate,
    required this.mealType,
    required this.foodName,
    this.quantity,
    this.notes,
    required this.loggedAt,
  });

  factory MealEntryEntity.fromJson(Map<String, dynamic> json) {
    return MealEntryEntity(
      id: json['id'] as String,
      patientId: json['patientId'] as String,
      logDate: DateTime.parse(json['logDate'] as String),
      mealType: json['mealType'] as String,
      foodName: json['foodName'] as String,
      quantity: json['quantity'] as String?,
      notes: json['notes'] as String?,
      loggedAt: DateTime.parse(json['loggedAt'] as String),
    );
  }

  /// Human-readable label for the meal type.
  String get mealTypeLabel {
    return switch (mealType) {
      'BREAKFAST' => 'Desayuno',
      'MID_MORNING' => 'Media mañana',
      'LUNCH' => 'Almuerzo',
      'AFTERNOON' => 'Once',
      'DINNER' => 'Cena',
      'SNACK' => 'Snack',
      _ => mealType,
    };
  }

  @override
  List<Object?> get props =>
      [id, patientId, logDate, mealType, foodName, quantity, notes, loggedAt];
}

// ---------------------------------------------------------------------------
// Daily nutrition log entity
// ---------------------------------------------------------------------------

/// Domain entity representing a daily nutrition adherence log.
class NutritionLogEntity extends Equatable {
  final String id;
  final String patientId;

  /// The calendar date this log corresponds to (time component is irrelevant).
  final DateTime logDate;

  /// Percentage of the prescribed nutrition plan followed today (0–100).
  final int adherencePercent;

  /// Number of meals/snacks actually consumed.
  final int mealsLogged;

  /// Target number of meals/snacks per day (defaults to 6 for bariatric patients).
  final int targetMeals;

  final String? observations;

  const NutritionLogEntity({
    required this.id,
    required this.patientId,
    required this.logDate,
    required this.adherencePercent,
    required this.mealsLogged,
    required this.targetMeals,
    this.observations,
  });

  factory NutritionLogEntity.fromJson(Map<String, dynamic> json) {
    return NutritionLogEntity(
      id: json['id'] as String,
      patientId: json['patientId'] as String,
      logDate: DateTime.parse(json['logDate'] as String),
      adherencePercent: json['adherencePercent'] as int,
      mealsLogged: json['mealsLogged'] as int,
      targetMeals: json['targetMeals'] as int? ?? 6,
      observations: json['observations'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'logDate': logDate.toIso8601String().split('T')[0],
        'adherencePercent': adherencePercent,
        'mealsLogged': mealsLogged,
        'targetMeals': targetMeals,
        'observations': observations,
      };

  @override
  List<Object?> get props => [
        id,
        patientId,
        logDate,
        adherencePercent,
        mealsLogged,
        targetMeals,
        observations,
      ];
}
