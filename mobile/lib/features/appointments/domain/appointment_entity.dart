import 'package:equatable/equatable.dart';

enum AppointmentEntityStatus {
  scheduled,
  confirmed,
  cancelled,
  completed,
  noShow,
}

/// Domain entity for a scheduled appointment.
class AppointmentEntity extends Equatable {
  final String id;
  final String patientId;
  final String doctorId;
  final DateTime scheduledAt;
  final int durationMinutes;
  final String appointmentType;
  final AppointmentEntityStatus status;
  final String? notes;
  final String? locationOrLink;
  final DateTime updatedAt;

  const AppointmentEntity({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.scheduledAt,
    this.durationMinutes = 30,
    required this.appointmentType,
    required this.status,
    this.notes,
    this.locationOrLink,
    required this.updatedAt,
  });

  DateTime get endTime =>
      scheduledAt.add(Duration(minutes: durationMinutes));

  bool get isUpcoming =>
      scheduledAt.isAfter(DateTime.now()) &&
      status != AppointmentEntityStatus.cancelled;

  String get statusLabel {
    switch (status) {
      case AppointmentEntityStatus.scheduled:
        return 'Programada';
      case AppointmentEntityStatus.confirmed:
        return 'Confirmada';
      case AppointmentEntityStatus.cancelled:
        return 'Cancelada';
      case AppointmentEntityStatus.completed:
        return 'Completada';
      case AppointmentEntityStatus.noShow:
        return 'No asistio';
    }
  }

  AppointmentEntity copyWith({
    String? id,
    String? patientId,
    String? doctorId,
    DateTime? scheduledAt,
    int? durationMinutes,
    String? appointmentType,
    AppointmentEntityStatus? status,
    String? notes,
    String? locationOrLink,
    DateTime? updatedAt,
  }) {
    return AppointmentEntity(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      doctorId: doctorId ?? this.doctorId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      appointmentType: appointmentType ?? this.appointmentType,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      locationOrLink: locationOrLink ?? this.locationOrLink,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id, patientId, doctorId, scheduledAt,
        durationMinutes, appointmentType, status,
        notes, locationOrLink, updatedAt,
      ];
}
