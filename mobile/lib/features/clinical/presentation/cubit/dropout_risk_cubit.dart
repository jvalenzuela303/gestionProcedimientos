import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/clinical_record_repository_impl.dart';
import 'dropout_risk_state.dart';

/// Cubit managing the hybrid dropout risk prediction for a patient.
///
/// Calls `GET /api/v1/patients/{patientId}/dropout-risk` on the backend.
class DropoutRiskCubit extends Cubit<DropoutRiskState> {
  final ClinicalRecordRepositoryImpl _repository;

  DropoutRiskCubit(this._repository) : super(const DropoutRiskInitial());

  /// Loads the dropout risk prediction for [patientId].
  ///
  /// Emits [DropoutRiskLoading] → [DropoutRiskLoaded] or [DropoutRiskError].
  Future<void> loadRisk(String patientId) async {
    emit(const DropoutRiskLoading());
    final result = await _repository.getDropoutRisk(patientId);
    result.fold(
      (failure) => emit(DropoutRiskError(failure.message)),
      (risk) => emit(DropoutRiskLoaded(risk)),
    );
  }
}
