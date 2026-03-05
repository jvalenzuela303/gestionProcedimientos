import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/surgery_repository_impl.dart';
import '../../domain/surgery_entity.dart';
import 'surgery_state.dart';

/// Cubit managing surgery data for both the patient view and the doctor
/// schedule flow.
class SurgeryCubit extends Cubit<SurgeryState> {
  final SurgeryRepositoryImpl _repository;

  SurgeryCubit(this._repository) : super(const SurgeryInitial());

  /// Loads all surgeries for [patientId] from the API.
  Future<void> loadPatientSurgeries(String patientId) async {
    emit(const SurgeryLoading());
    final result = await _repository.getPatientSurgeries(patientId);
    result.fold(
      (failure) => emit(SurgeryError(failure.message)),
      (surgeries) => surgeries.isEmpty
          ? emit(const SurgeryEmpty())
          : emit(SurgeryLoaded(surgeries)),
    );
  }

  /// Loads all surgeries for [year]/[month] and groups them by day.
  ///
  /// Used by [DoctorAgendaScreen] to render a calendar with capacity markers.
  Future<void> loadAgendaForMonth(int year, int month) async {
    emit(const SurgeryLoading());
    final from = DateTime(year, month, 1);
    // Last day of the month: day 0 of the next month overflows correctly.
    final to = DateTime(year, month + 1, 0);
    final fromStr =
        '${from.year}-${from.month.toString().padLeft(2, '0')}-01';
    final toStr =
        '${to.year}-${to.month.toString().padLeft(2, '0')}-${to.day.toString().padLeft(2, '0')}';

    final result = await _repository.getSurgeriesByDateRange(fromStr, toStr);
    result.fold(
      (failure) => emit(SurgeryError(failure.message)),
      (surgeries) {
        final byDay = <DateTime, List<SurgeryEntity>>{};
        for (final s in surgeries) {
          final day = DateTime(
              s.scheduledAt.year, s.scheduledAt.month, s.scheduledAt.day);
          byDay.putIfAbsent(day, () => []).add(s);
        }
        emit(SurgeryAgendaLoaded(byDay, const {}));
      },
    );
  }

  /// Schedules a new surgery. Only doctors should call this method.
  Future<void> scheduleSurgery({
    required String patientId,
    required String doctorId,
    required DateTime scheduledAt,
    required SurgeryType type,
    String? operatingRoomId,
  }) async {
    emit(const SurgeryScheduling());
    final result = await _repository.scheduleSurgery(
      patientId: patientId,
      doctorId: doctorId,
      scheduledAt: scheduledAt,
      type: type,
      operatingRoomId: operatingRoomId,
    );
    result.fold(
      (failure) => emit(SurgeryError(failure.message)),
      (surgery) => emit(SurgeryScheduleSuccess(surgery)),
    );
  }
}
