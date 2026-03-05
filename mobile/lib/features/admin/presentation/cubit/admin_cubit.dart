import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/admin_repository_impl.dart';
import '../../domain/clinical_center_entity.dart';
import '../../domain/doctor_entity.dart';

part 'admin_state.dart';

/// Cubit managing admin-level operations: doctor management and center config.
///
/// After any successful mutation the cubit:
/// 1. Emits [AdminOperationSuccess] (so the UI can show a SnackBar / navigate).
/// 2. Reloads both doctors and centers to keep the list fresh.
class AdminCubit extends Cubit<AdminState> {
  final AdminRepository _repository;

  AdminCubit(this._repository) : super(const AdminInitial());

  // ---------------------------------------------------------------------------
  // Load operations
  // ---------------------------------------------------------------------------

  /// Loads doctors and centers in parallel and emits [AdminLoaded].
  Future<void> loadAll() async {
    emit(const AdminLoading());
    final results = await Future.wait([
      _repository.getDoctors(),
      _repository.getCenters(),
    ]);
    final doctorsResult = results[0];
    final centersResult = results[1];

    // Unwrap — fail fast if either call fails
    String? errorMessage;
    final doctors = doctorsResult.fold(
      (f) {
        errorMessage = f.message;
        return <DoctorEntity>[];
      },
      (list) => list as List<DoctorEntity>,
    );
    final centers = centersResult.fold(
      (f) {
        errorMessage ??= f.message;
        return <ClinicalCenterEntity>[];
      },
      (list) => list as List<ClinicalCenterEntity>,
    );

    if (errorMessage != null) {
      emit(AdminError(errorMessage!));
    } else {
      emit(AdminLoaded(doctors: doctors, centers: centers));
    }
  }

  // ---------------------------------------------------------------------------
  // Doctor mutations
  // ---------------------------------------------------------------------------

  /// Creates a new doctor account and reloads the admin data.
  Future<void> createDoctor({
    required String email,
    required String password,
    String? displayName,
    String? specialty,
    String? initialCenterId,
  }) async {
    emit(const AdminLoading());
    final result = await _repository.createDoctor(
      email: email,
      password: password,
      displayName: displayName,
      specialty: specialty,
      initialCenterId: initialCenterId,
    );
    await result.fold(
      (failure) async => emit(AdminError(failure.message)),
      (_) async {
        emit(const AdminOperationSuccess('Medico creado exitosamente'));
        await loadAll();
      },
    );
  }

  /// Assigns a doctor to an additional center and reloads.
  Future<void> assignDoctorToCenter(
    String doctorId,
    String centerId,
    String effectiveFrom,
  ) async {
    emit(const AdminLoading());
    final result = await _repository.assignDoctorToCenter(
        doctorId, centerId, effectiveFrom);
    await result.fold(
      (failure) async => emit(AdminError(failure.message)),
      (_) async {
        emit(const AdminOperationSuccess('Centro asignado correctamente'));
        await loadAll();
      },
    );
  }

  /// Updates the operational configuration of a center and reloads.
  Future<void> updateCenterConfig(
    String centerId, {
    int? maxDailySurgeries,
    String? timeZone,
  }) async {
    // Keep existing loaded state visible while saving
    final previous = state;
    emit(const AdminLoading());
    final result = await _repository.updateCenterConfig(
      centerId,
      maxDailySurgeries: maxDailySurgeries,
      timeZone: timeZone,
    );
    await result.fold(
      (failure) async {
        // Restore the previous loaded state so the user doesn't lose their data
        if (previous is AdminLoaded) emit(previous);
        emit(AdminError(failure.message));
      },
      (_) async {
        emit(const AdminOperationSuccess('Configuracion actualizada'));
        await loadAll();
      },
    );
  }
}
