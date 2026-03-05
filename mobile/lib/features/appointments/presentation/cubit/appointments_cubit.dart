import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/appointment_repository_impl.dart';
import 'appointments_state.dart';

/// Cubit managing appointment data for the patient appointments screen.
class AppointmentsCubit extends Cubit<AppointmentsState> {
  final AppointmentRepositoryImpl _repository;

  AppointmentsCubit(this._repository) : super(const AppointmentsInitial());

  /// Loads all appointments for [patientId], attempting the remote API first
  /// and falling back to the local SQLite cache when offline.
  Future<void> loadAppointments(String patientId) async {
    emit(const AppointmentsLoading());
    final result =
        await _repository.getAppointmentsForPatient(patientId);
    result.fold(
      (failure) => emit(AppointmentsError(failure.message)),
      (appointments) => emit(AppointmentsLoaded(appointments)),
    );
  }
}
