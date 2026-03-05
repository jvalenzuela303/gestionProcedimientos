import 'package:equatable/equatable.dart';

import '../../domain/nutrition_entity.dart';

export '../../domain/nutrition_entity.dart' show MealEntryEntity;

/// States for [NutritionCubit].
abstract class NutritionState extends Equatable {
  const NutritionState();

  @override
  List<Object?> get props => [];
}

/// Before any data has been loaded.
class NutritionInitial extends NutritionState {
  const NutritionInitial();
}

/// Remote data is being fetched.
class NutritionLoading extends NutritionState {
  const NutritionLoading();
}

/// Nutrition logs loaded (or empty list), optionally with a log in-flight.
class NutritionLoaded extends NutritionState {
  final List<NutritionLogEntity> logs;

  /// True while a logToday call is awaiting the server response.
  final bool isLogging;

  /// Today's individual meal entries (Phase 6).
  final List<MealEntryEntity> mealEntries;

  /// True while an addMealEntry call is in-flight.
  final bool isAddingMeal;

  const NutritionLoaded(
    this.logs, {
    this.isLogging = false,
    this.mealEntries = const [],
    this.isAddingMeal = false,
  });

  /// Returns today's log if one exists, otherwise null.
  NutritionLogEntity? get todayLog {
    final today = DateTime.now();
    for (final log in logs) {
      if (log.logDate.year == today.year &&
          log.logDate.month == today.month &&
          log.logDate.day == today.day) {
        return log;
      }
    }
    return null;
  }

  /// Returns the last 7 days of logs, sorted by date descending.
  List<NutritionLogEntity> get lastSevenDays {
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return logs
        .where((l) => l.logDate.isAfter(cutoff))
        .toList()
      ..sort((a, b) => b.logDate.compareTo(a.logDate));
  }

  NutritionLoaded copyWith({
    List<NutritionLogEntity>? logs,
    bool? isLogging,
    List<MealEntryEntity>? mealEntries,
    bool? isAddingMeal,
  }) {
    return NutritionLoaded(
      logs ?? this.logs,
      isLogging: isLogging ?? this.isLogging,
      mealEntries: mealEntries ?? this.mealEntries,
      isAddingMeal: isAddingMeal ?? this.isAddingMeal,
    );
  }

  @override
  List<Object?> get props => [logs, isLogging, mealEntries, isAddingMeal];
}

/// An error occurred while loading or saving.
class NutritionError extends NutritionState {
  final String message;

  const NutritionError(this.message);

  @override
  List<Object?> get props => [message];
}
