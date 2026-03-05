import 'package:equatable/equatable.dart';

import '../../domain/surgery_entity.dart';

/// States for the [SurgeryCubit].
abstract class SurgeryState extends Equatable {
  const SurgeryState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any load has been triggered.
class SurgeryInitial extends SurgeryState {
  const SurgeryInitial();
}

/// Surgeries are being fetched from the API.
class SurgeryLoading extends SurgeryState {
  const SurgeryLoading();
}

/// Surgeries loaded successfully — list is non-empty.
class SurgeryLoaded extends SurgeryState {
  final List<SurgeryEntity> surgeries;

  const SurgeryLoaded(this.surgeries);

  /// Returns the next scheduled surgery, or null if none exist.
  SurgeryEntity? get nextSurgery =>
      surgeries.where((s) => s.status == SurgeryStatus.scheduled).firstOrNull;

  @override
  List<Object?> get props => [surgeries];
}

/// API returned an empty list for this patient.
class SurgeryEmpty extends SurgeryState {
  const SurgeryEmpty();
}

/// An error occurred while loading or scheduling a surgery.
class SurgeryError extends SurgeryState {
  final String message;

  const SurgeryError(this.message);

  @override
  List<Object?> get props => [message];
}

/// A schedule surgery request is in-flight.
class SurgeryScheduling extends SurgeryState {
  const SurgeryScheduling();
}

/// A surgery was successfully scheduled.
class SurgeryScheduleSuccess extends SurgeryState {
  final SurgeryEntity surgery;

  const SurgeryScheduleSuccess(this.surgery);

  @override
  List<Object?> get props => [surgery];
}

/// Surgeries for a full month loaded for the agenda calendar view.
///
/// [surgeryByDay]: surgeries grouped by date (midnight-normalised DateTime).
/// [capacityByDay]: max slots per day — populated from calendar API if available.
class SurgeryAgendaLoaded extends SurgeryState {
  final Map<DateTime, List<SurgeryEntity>> surgeryByDay;
  final Map<DateTime, int> capacityByDay;

  const SurgeryAgendaLoaded(this.surgeryByDay, this.capacityByDay);

  /// Returns the list of surgeries for [day] (or empty if none).
  List<SurgeryEntity> forDay(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    return surgeryByDay[key] ?? [];
  }

  @override
  List<Object?> get props => [surgeryByDay, capacityByDay];
}
