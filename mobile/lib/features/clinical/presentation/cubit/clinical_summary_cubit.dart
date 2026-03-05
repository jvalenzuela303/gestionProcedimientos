import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/clinical_record_repository_impl.dart';
import 'clinical_summary_state.dart';

/// Cubit managing the AI-generated clinical summary for a patient.
///
/// Calls `GET /api/v1/patients/{patientId}/clinical-summary` on the backend.
/// The backend may take 2–8 seconds to respond (Ollama inference).
class ClinicalSummaryCubit extends Cubit<ClinicalSummaryState> {
  final ClinicalRecordRepositoryImpl _repository;

  ClinicalSummaryCubit(this._repository) : super(const ClinicalSummaryInitial());

  /// Requests an AI-generated clinical summary for [patientId].
  ///
  /// Emits [ClinicalSummaryLoading] → [ClinicalSummaryLoaded] or [ClinicalSummaryError].
  /// If AI is unavailable, the backend returns a fallback summary and
  /// [ClinicalSummaryLoaded] is emitted with [aiGenerated] = false.
  Future<void> generateSummary(String patientId) async {
    emit(const ClinicalSummaryLoading());
    final result = await _repository.getClinicalSummary(patientId);
    result.fold(
      (failure) => emit(ClinicalSummaryError(failure.message)),
      (summary) => emit(ClinicalSummaryLoaded(summary)),
    );
  }
}
