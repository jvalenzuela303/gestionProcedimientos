import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/clinical_record_repository_impl.dart';
import 'candidacy_state.dart';

/// Cubit responsible for loading and exposing the candidacy evaluation
/// and the pre-operative workup checklist.
///
/// Uses [ClinicalRecordRepositoryImpl] which follows the API-first with
/// DioException fallback pattern used throughout this app.
class CandidacyCubit extends Cubit<CandidacyState> {
  final ClinicalRecordRepositoryImpl _repository;

  CandidacyCubit(this._repository) : super(const CandidacyInitial());

  // ---------------------------------------------------------------------------
  // Candidacy evaluation (Phase 2)
  // ---------------------------------------------------------------------------

  /// Loads the candidacy evaluation for the given [patientId].
  /// Emits [CandidacyLoading] → [CandidacyLoaded] or [CandidacyError].
  Future<void> loadEvaluation(String patientId) async {
    emit(const CandidacyLoading());
    final result = await _repository.getCandidacyEvaluation(patientId);
    result.fold(
      (failure) => emit(CandidacyError(failure.message)),
      (evaluation) => emit(CandidacyLoaded(evaluation)),
    );
  }

  /// Requests an AI-enhanced candidacy evaluation for [patientId].
  ///
  /// Passes `useAI=true` to the backend, which triggers the Llama 3 analysis
  /// pipeline via OllamaAdapter. The response will include [aiReasoning],
  /// [aiConfidenceScore], [requiresHumanReview] and [alertas].
  ///
  /// Emits [CandidacyLoading] → [CandidacyLoaded] or [CandidacyError].
  Future<void> requestAiEvaluation(String patientId) async {
    emit(const CandidacyLoading());
    final result = await _repository.getCandidacyEvaluation(
      patientId,
      useAi: true,
    );
    result.fold(
      (failure) => emit(CandidacyError(failure.message)),
      (evaluation) => emit(CandidacyLoaded(evaluation)),
    );
  }

  // ---------------------------------------------------------------------------
  // Pre-operative workup (Phase 3)
  // ---------------------------------------------------------------------------

  /// Loads the IFSO pre-op workup checklist for [patientId].
  ///
  /// Backend lazily initialises the 10-item standard set on first access.
  /// Emits [CandidacyLoading] → [CandidacyLoaded] or [CandidacyError].
  Future<void> loadPreOpWorkup(String patientId) async {
    emit(const CandidacyLoading());
    final result = await _repository.getPreOpWorkup(patientId);
    result.fold(
      (failure) => emit(CandidacyError(failure.message)),
      (evaluation) => emit(CandidacyLoaded(evaluation)),
    );
  }

  /// Patient self-reports a workup item [itemId] as completed.
  ///
  /// On success, reloads the pre-op workup so the updated status is reflected
  /// immediately. Uses optimistic UI (caller's [_locallyMarked]) in parallel.
  ///
  /// Emits [CandidacyError] on failure; triggers [loadPreOpWorkup] on success.
  Future<void> reportItem(String patientId, String itemId) async {
    final result = await _repository.reportWorkupItem(patientId, itemId);
    result.fold(
      (failure) => emit(CandidacyError(failure.message)),
      (_) => loadPreOpWorkup(patientId),
    );
  }

  /// Doctor confirms a workup item [itemId] for [patientId].
  ///
  /// On success, reloads the pre-op workup to reflect the CONFIRMED status.
  ///
  /// Emits [CandidacyError] on failure; triggers [loadPreOpWorkup] on success.
  Future<void> confirmItem(
      String patientId, String itemId, String? notes) async {
    final result =
        await _repository.confirmWorkupItem(patientId, itemId, notes);
    result.fold(
      (failure) => emit(CandidacyError(failure.message)),
      (_) => loadPreOpWorkup(patientId),
    );
  }
}
