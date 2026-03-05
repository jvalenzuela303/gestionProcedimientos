import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../../../core/network/offline_sync_manager.dart';
import '../domain/appointment_entity.dart';

class AppointmentRepositoryImpl {
  final AppDatabase _db;
  final Dio _dio;
  final OfflineSyncManager _syncManager;
  final Logger _logger;
  final _uuid = const Uuid();

  AppointmentRepositoryImpl({
    required AppDatabase db,
    required Dio dio,
    required OfflineSyncManager syncManager,
    Logger? logger,
  })  : _db = db,
        _dio = dio,
        _syncManager = syncManager,
        _logger = logger ?? Logger();

  Stream<Either<Failure, List<AppointmentEntity>>>
      watchAppointmentsForPatient(String patientId) {
    return _db.watchAppointmentsForPatient(patientId).map((rows) {
      try {
        return Right(rows.map(_mapLocalToEntity).toList());
      } catch (e) {
        return Left(
            CacheFailure(message: 'Error leyendo citas: $e'));
      }
    });
  }

  Future<Either<Failure, List<AppointmentEntity>>>
      getAppointmentsForPatient(String patientId) async {
    try {
      final response =
          await _dio.get('/patients/$patientId/appointments');
      final list =
          (response.data['items'] as List<dynamic>)
              .map((e) =>
                  _mapRemoteToEntity(e as Map<String, dynamic>))
              .toList();
      for (final a in list) {
        await _upsertLocal(a);
      }
      return Right(list);
    } on DioException catch (_) {
      final rows = await _db
          .watchAppointmentsForPatient(patientId)
          .first;
      return Right(rows.map(_mapLocalToEntity).toList());
    }
  }

  Future<Either<Failure, AppointmentEntity>> createAppointment(
      AppointmentEntity appointment) async {
    final id =
        appointment.id.isEmpty ? _uuid.v4() : appointment.id;
    final updated = appointment.copyWith(
        id: id, updatedAt: DateTime.now());

    await _upsertLocal(updated,
        syncStatus: SyncStatus.pending);

    try {
      final response = await _dio.post(
        '/appointments',
        data: _mapEntityToRemote(updated),
      );
      final created =
          _mapRemoteToEntity(response.data as Map<String, dynamic>);
      await _upsertLocal(created,
          syncStatus: SyncStatus.synced);
      return Right(created);
    } on DioException catch (e) {
      _logger.w(
          'AppointmentRepo: offline — enqueued. ${e.message}');
      await _syncManager.enqueue(
        entityType: 'appointment',
        entityId: id,
        operation: SyncOperation.create,
        payload: _mapEntityToRemote(updated),
      );
      return Right(updated);
    }
  }

  Future<Either<Failure, AppointmentEntity>> updateStatus({
    required String appointmentId,
    required AppointmentEntityStatus status,
  }) async {
    final rows =
        await _db.watchAppointmentsForPatient('').first;
    final row = rows.firstWhere((r) => r.id == appointmentId);
    final current = _mapLocalToEntity(row);
    final updated = current.copyWith(
      status: status,
      updatedAt: DateTime.now(),
    );

    await _upsertLocal(updated,
        syncStatus: SyncStatus.pending);

    try {
      await _dio.patch(
        '/appointments/$appointmentId/status',
        data: {'status': status.name},
      );
      await _upsertLocal(updated,
          syncStatus: SyncStatus.synced);
    } on DioException catch (e) {
      _logger.w('AppointmentRepo.updateStatus: offline. ${e.message}');
      await _syncManager.enqueue(
        entityType: 'appointment',
        entityId: appointmentId,
        operation: SyncOperation.update,
        payload: {'status': status.name},
      );
    }
    return Right(updated);
  }

  Future<void> _upsertLocal(
    AppointmentEntity entity, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) async {
    await _db.upsertAppointment(
      AppointmentsTableCompanion(
        id: drift.Value(entity.id),
        patientId: drift.Value(entity.patientId),
        doctorId: drift.Value(entity.doctorId),
        scheduledAt: drift.Value(entity.scheduledAt),
        durationMinutes:
            drift.Value(entity.durationMinutes),
        appointmentType:
            drift.Value(entity.appointmentType),
        status: drift.Value(
            _unmapStatus(entity.status)),
        notesEncrypted: drift.Value(entity.notes),
        locationOrLink:
            drift.Value(entity.locationOrLink),
        syncStatus: drift.Value(syncStatus),
        updatedAt: drift.Value(entity.updatedAt),
      ),
    );
  }

  AppointmentEntity _mapLocalToEntity(
      AppointmentsTableData row) {
    return AppointmentEntity(
      id: row.id,
      patientId: row.patientId,
      doctorId: row.doctorId,
      scheduledAt: row.scheduledAt,
      durationMinutes: row.durationMinutes,
      appointmentType: row.appointmentType,
      status: _mapStatus(row.status),
      notes: row.notesEncrypted,
      locationOrLink: row.locationOrLink,
      updatedAt: row.updatedAt,
    );
  }

  AppointmentEntity _mapRemoteToEntity(
      Map<String, dynamic> json) {
    return AppointmentEntity(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      doctorId: json['doctor_id'] as String,
      scheduledAt:
          DateTime.parse(json['scheduled_at'] as String),
      durationMinutes:
          json['duration_minutes'] as int? ?? 30,
      appointmentType:
          json['appointment_type'] as String? ??
              'consultation',
      status: AppointmentEntityStatus.values.firstWhere(
        (e) =>
            e.name ==
            (json['status'] as String? ?? 'scheduled'),
        orElse: () => AppointmentEntityStatus.scheduled,
      ),
      notes: json['notes'] as String?,
      locationOrLink: json['location_or_link'] as String?,
      updatedAt:
          DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> _mapEntityToRemote(
      AppointmentEntity e) => {
        'id': e.id,
        'patient_id': e.patientId,
        'doctor_id': e.doctorId,
        'scheduled_at': e.scheduledAt.toIso8601String(),
        'duration_minutes': e.durationMinutes,
        'appointment_type': e.appointmentType,
        'status': e.status.name,
        'notes': e.notes,
        'location_or_link': e.locationOrLink,
      };

  AppointmentEntityStatus _mapStatus(AppointmentStatus s) {
    switch (s) {
      case AppointmentStatus.scheduled:
        return AppointmentEntityStatus.scheduled;
      case AppointmentStatus.confirmed:
        return AppointmentEntityStatus.confirmed;
      case AppointmentStatus.cancelled:
        return AppointmentEntityStatus.cancelled;
      case AppointmentStatus.completed:
        return AppointmentEntityStatus.completed;
      case AppointmentStatus.noShow:
        return AppointmentEntityStatus.noShow;
    }
  }

  AppointmentStatus _unmapStatus(AppointmentEntityStatus s) {
    switch (s) {
      case AppointmentEntityStatus.scheduled:
        return AppointmentStatus.scheduled;
      case AppointmentEntityStatus.confirmed:
        return AppointmentStatus.confirmed;
      case AppointmentEntityStatus.cancelled:
        return AppointmentStatus.cancelled;
      case AppointmentEntityStatus.completed:
        return AppointmentStatus.completed;
      case AppointmentEntityStatus.noShow:
        return AppointmentStatus.noShow;
    }
  }
}
