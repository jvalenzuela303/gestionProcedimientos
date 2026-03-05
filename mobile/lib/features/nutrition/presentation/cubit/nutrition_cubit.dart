import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/nutrition_repository_impl.dart';
import '../../domain/nutrition_entity.dart';
import 'nutrition_state.dart';

/// Cubit managing the patient's nutrition tracking data.
class NutritionCubit extends Cubit<NutritionState> {
  final NutritionRepositoryImpl _repository;

  NutritionCubit(this._repository) : super(const NutritionInitial());

  /// Loads the last 30 days of nutrition logs + today's meal entries for [patientId].
  Future<void> loadLogs(String patientId) async {
    emit(const NutritionLoading());
    final from = DateTime.now().subtract(const Duration(days: 30));
    final result = await _repository.getNutritionLogs(
      patientId,
      from: from,
      to: DateTime.now(),
    );
    result.fold(
      (failure) => emit(NutritionError(failure.message)),
      (logs) async {
        emit(NutritionLoaded(logs));
        // Load today's meal entries in background
        await loadMealEntries(patientId);
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Meal entries (Phase 6)
  // ---------------------------------------------------------------------------

  /// Loads today's individual meal entries for [patientId].
  Future<void> loadMealEntries(String patientId) async {
    final result = await _repository.getMealEntries(
      patientId,
      date: DateTime.now(),
    );
    result.fold(
      (failure) {
        // Non-critical: keep existing state but emit a transient error.
        if (state is NutritionLoaded) {
          emit((state as NutritionLoaded).copyWith(mealEntries: const []));
        }
      },
      (entries) {
        if (state is NutritionLoaded) {
          emit((state as NutritionLoaded).copyWith(mealEntries: entries));
        }
      },
    );
  }

  /// Logs an individual food/meal entry and refreshes the meal entries list.
  Future<void> addMealEntry(
    String patientId, {
    required String mealType,
    required String foodName,
    String? quantity,
    String? notes,
  }) async {
    final current = state;
    if (current is NutritionLoaded) {
      emit(current.copyWith(isAddingMeal: true));
    }

    final result = await _repository.addMealEntry(
      patientId,
      mealType: mealType,
      foodName: foodName,
      quantity: quantity,
      notes: notes,
    );

    result.fold(
      (failure) {
        if (state is NutritionLoaded) {
          emit((state as NutritionLoaded).copyWith(isAddingMeal: false));
        }
        emit(NutritionError(failure.message));
      },
      (newEntry) {
        if (current is NutritionLoaded) {
          final updated = [...current.mealEntries, newEntry];
          emit(current.copyWith(
            mealEntries: updated,
            isAddingMeal: false,
          ));
        }
      },
    );
  }

  // ---------------------------------------------------------------------------

  /// Creates today's nutrition log entry for [patientId].
  ///
  /// While the API call is in-flight the state transitions to
  /// [NutritionLoaded] with [isLogging] = true so the UI can show a spinner
  /// without losing the existing log list.
  Future<void> logToday(
    String patientId, {
    required int adherencePercent,
    required int mealsLogged,
    String? observations,
  }) async {
    final current = state;
    if (current is NutritionLoaded) {
      emit(current.copyWith(isLogging: true));
    }

    final result = await _repository.logNutrition(
      patientId,
      logDate: DateTime.now(),
      adherencePercent: adherencePercent,
      mealsLogged: mealsLogged,
      observations: observations,
    );

    result.fold(
      (failure) {
        // Restore previous loaded state with error surfaced separately
        if (current is NutritionLoaded) {
          emit(current.copyWith(isLogging: false));
        }
        emit(NutritionError(failure.message));
      },
      (newLog) {
        // Merge the new log into the existing list (replace if same date)
        final existing = current is NutritionLoaded
            ? current.logs
            : <NutritionLogEntity>[];
        final updated = <NutritionLogEntity>[
          ...existing.where((log) =>
              !(log.logDate.year == newLog.logDate.year &&
                  log.logDate.month == newLog.logDate.month &&
                  log.logDate.day == newLog.logDate.day)),
          newLog,
        ];
        emit(NutritionLoaded(updated, isLogging: false));
      },
    );
  }
}
