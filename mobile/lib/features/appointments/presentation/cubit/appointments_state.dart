import 'package:equatable/equatable.dart';

import '../../domain/appointment_entity.dart';

/// States for [AppointmentsCubit].
abstract class AppointmentsState extends Equatable {
  const AppointmentsState();

  @override
  List<Object?> get props => [];
}

/// Before any load has been triggered.
class AppointmentsInitial extends AppointmentsState {
  const AppointmentsInitial();
}

/// Appointments are being fetched.
class AppointmentsLoading extends AppointmentsState {
  const AppointmentsLoading();
}

/// Appointments loaded successfully.
class AppointmentsLoaded extends AppointmentsState {
  final List<AppointmentEntity> appointments;

  const AppointmentsLoaded(this.appointments);

  /// Groups appointments by their date (year+month+day only) for calendar views.
  Map<DateTime, List<AppointmentEntity>> get eventMap {
    final map = <DateTime, List<AppointmentEntity>>{};
    for (final a in appointments) {
      final key = DateTime(
        a.scheduledAt.year,
        a.scheduledAt.month,
        a.scheduledAt.day,
      );
      map.putIfAbsent(key, () => []).add(a);
    }
    return map;
  }

  /// Appointments scheduled in the future, sorted ascending.
  List<AppointmentEntity> get upcoming => appointments
      .where((a) => a.isUpcoming)
      .toList()
    ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));

  @override
  List<Object?> get props => [appointments];
}

/// Failed to load appointments.
class AppointmentsError extends AppointmentsState {
  final String message;

  const AppointmentsError(this.message);

  @override
  List<Object?> get props => [message];
}
