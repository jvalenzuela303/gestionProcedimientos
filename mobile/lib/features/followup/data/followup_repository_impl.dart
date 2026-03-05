import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../../../core/network/offline_sync_manager.dart';
import '../domain/followup_entity.dart';

class FollowupRepositoryImpl {
  final AppDatabase _db;
  final Dio _dio;
  final OfflineSyncManager _syncManager;
  final Logger _logger;
  final _uuid = const Uuid();

  FollowupRepositoryImpl({
    required AppDatabase db,
    required Dio dio,
    required OfflineSyncManager syncManager,
    Logger? logger,
  })  : _db = db,
        _dio = dio,
        _syncManager = syncManager,
        _logger = logger ?? Logger();

  Stream<Either<Failure, List<FollowupMilestoneEntity>>>
      watchMilestonesForPatient(String patientId) {
    return _db.watchMilestonesForPatient(patientId).map((rows) {
      try {
        return Right(rows.map(_mapLocalToEntity).toList());
      } catch (e) {
        return Left(CacheFailure(message: 'Error leyendo hitos: $e'));
      }
    });
  }

  Future<Either<Failure, List<FollowupMilestoneEntity>>>
      getMilestonesForPatient(String patientId) async {
    try {
      final response =
          await _dio.get('/patients/$patientId/milestones');
      final list =
          (response.data['items'] as List<dynamic>)
              .map((e) =>
                  _mapRemoteToEntity(e as Map<String, dynamic>))
              .toList();
      for (final m in list) {
        await _upsertLocal(m);
      }
      return Right(list);
    } on DioException catch (_) {
      final rows =
          await _db.watchMilestonesForPatient(patientId).first;
      return Right(rows.map(_mapLocalToEntity).toList());
    }
  }

  /// Creates the standard milestone schedule for a patient after surgery.
  /// Called when the patient transitions to postOp stage.
  Future<Either<Failure, List<FollowupMilestoneEntity>>>
      createStandardMilestones({
    required String patientId,
    required DateTime surgeryDate,
  }) async {
    const months = [1, 3, 6, 12];
    final milestones = months.map((m) {
      final dueDate = DateTime(
        surgeryDate.year,
        surgeryDate.month + m,
        surgeryDate.day,
      );
      return FollowupMilestoneEntity(
        id: _uuid.v4(),
        patientId: patientId,
        monthNumber: m,
        dueDate: dueDate,
        checklist: _defaultChecklistForMonth(m),
        status: MilestoneStatus.pending,
        updatedAt: DateTime.now(),
      );
    }).toList();

    for (final m in milestones) {
      await _upsertLocal(m, syncStatus: SyncStatus.pending);
    }

    try {
      await _dio.post(
        '/patients/$patientId/milestones/batch',
        data: {'milestones': milestones.map(_mapEntityToRemote).toList()},
      );
      for (final m in milestones) {
        await _upsertLocal(m, syncStatus: SyncStatus.synced);
      }
    } on DioException catch (e) {
      _logger.w('FollowupRepo: offline batch milestone — enqueued. ${e.message}');
      for (final m in milestones) {
        await _syncManager.enqueue(
          entityType: 'followup_milestone',
          entityId: m.id,
          operation: SyncOperation.create,
          payload: _mapEntityToRemote(m),
        );
      }
    }
    return Right(milestones);
  }

  Future<Either<Failure, FollowupMilestoneEntity>> updateMilestone(
      FollowupMilestoneEntity milestone) async {
    final updated =
        milestone.copyWith(updatedAt: DateTime.now());
    await _upsertLocal(updated, syncStatus: SyncStatus.pending);

    try {
      final response = await _dio.put(
        '/milestones/${milestone.id}',
        data: _mapEntityToRemote(updated),
      );
      final result =
          _mapRemoteToEntity(response.data as Map<String, dynamic>);
      await _upsertLocal(result, syncStatus: SyncStatus.synced);
      return Right(result);
    } on DioException catch (e) {
      _logger.w('FollowupRepo.updateMilestone: offline — enqueued. ${e.message}');
      await _syncManager.enqueue(
        entityType: 'followup_milestone',
        entityId: milestone.id,
        operation: SyncOperation.update,
        payload: _mapEntityToRemote(updated),
      );
      return Right(updated);
    }
  }

  // ---------------------------------------------------------------------------
  // Mapping
  // ---------------------------------------------------------------------------

  Future<void> _upsertLocal(
    FollowupMilestoneEntity entity, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) async {
    final checklistJson = jsonEncode(
      entity.checklist
          .map((c) => {'id': c.id, 'label': c.label, 'completed': c.completed})
          .toList(),
    );
    final symptomsJson = jsonEncode(
      entity.symptoms
          .map((s) => {
                'symptom': s.symptom,
                'severity': s.severity,
                'notes': s.notes,
              })
          .toList(),
    );

    await _db.upsertMilestone(
      FollowUpMilestonesTableCompanion(
        id: drift.Value(entity.id),
        patientId: drift.Value(entity.patientId),
        monthNumber: drift.Value(entity.monthNumber),
        dueDate: drift.Value(entity.dueDate),
        completedAt: drift.Value(entity.completedAt),
        checklistJson: drift.Value(checklistJson),
        symptomsJson: drift.Value(symptomsJson),
        weightAtMilestone:
            drift.Value(entity.weightAtMilestone),
        status:
            drift.Value(entity.status.name),
        syncStatus: drift.Value(syncStatus),
        updatedAt: drift.Value(entity.updatedAt),
      ),
    );
  }

  FollowupMilestoneEntity _mapLocalToEntity(
      FollowUpMilestonesTableData row) {
    final checklist = <ChecklistItem>[];
    try {
      final raw =
          jsonDecode(row.checklistJson) as List<dynamic>;
      for (final item in raw) {
        final m = item as Map<String, dynamic>;
        checklist.add(ChecklistItem(
          id: m['id'] as String,
          label: m['label'] as String,
          completed: m['completed'] as bool? ?? false,
        ));
      }
    } catch (_) {}

    final symptoms = <SymptomReport>[];
    if (row.symptomsJson != null) {
      try {
        final raw =
            jsonDecode(row.symptomsJson!) as List<dynamic>;
        for (final item in raw) {
          final m = item as Map<String, dynamic>;
          symptoms.add(SymptomReport(
            symptom: m['symptom'] as String,
            severity: m['severity'] as int,
            notes: m['notes'] as String?,
          ));
        }
      } catch (_) {}
    }

    final statusStr = row.status;
    final status = MilestoneStatus.values.firstWhere(
      (e) => e.name == statusStr,
      orElse: () => MilestoneStatus.pending,
    );

    return FollowupMilestoneEntity(
      id: row.id,
      patientId: row.patientId,
      monthNumber: row.monthNumber,
      dueDate: row.dueDate,
      completedAt: row.completedAt,
      checklist: checklist,
      symptoms: symptoms,
      weightAtMilestone: row.weightAtMilestone,
      status: status,
      updatedAt: row.updatedAt,
    );
  }

  FollowupMilestoneEntity _mapRemoteToEntity(
      Map<String, dynamic> json) {
    final checklist = <ChecklistItem>[];
    for (final item in (json['checklist'] as List<dynamic>? ?? [])) {
      final m = item as Map<String, dynamic>;
      checklist.add(ChecklistItem(
        id: m['id'] as String,
        label: m['label'] as String,
        completed: m['completed'] as bool? ?? false,
      ));
    }
    final symptoms = <SymptomReport>[];
    for (final item in (json['symptoms'] as List<dynamic>? ?? [])) {
      final m = item as Map<String, dynamic>;
      symptoms.add(SymptomReport(
        symptom: m['symptom'] as String,
        severity: m['severity'] as int,
        notes: m['notes'] as String?,
      ));
    }

    return FollowupMilestoneEntity(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      monthNumber: json['month_number'] as int,
      dueDate: DateTime.parse(json['due_date'] as String),
      completedAt: json['completed_at'] != null
          ? DateTime.parse(json['completed_at'] as String)
          : null,
      checklist: checklist,
      symptoms: symptoms,
      weightAtMilestone:
          (json['weight_at_milestone'] as num?)?.toDouble(),
      status: MilestoneStatus.values.firstWhere(
        (e) => e.name == (json['status'] as String? ?? 'pending'),
        orElse: () => MilestoneStatus.pending,
      ),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }

  Map<String, dynamic> _mapEntityToRemote(
      FollowupMilestoneEntity e) => {
        'id': e.id,
        'patient_id': e.patientId,
        'month_number': e.monthNumber,
        'due_date': e.dueDate.toIso8601String(),
        'completed_at': e.completedAt?.toIso8601String(),
        'checklist': e.checklist
            .map((c) => {
                  'id': c.id,
                  'label': c.label,
                  'completed': c.completed,
                })
            .toList(),
        'symptoms': e.symptoms
            .map((s) => {
                  'symptom': s.symptom,
                  'severity': s.severity,
                  'notes': s.notes,
                })
            .toList(),
        'weight_at_milestone': e.weightAtMilestone,
        'status': e.status.name,
      };

  /// Returns the standard checklist items for a given month milestone.
  List<ChecklistItem> _defaultChecklistForMonth(int month) {
    final common = [
      const ChecklistItem(id: 'weight', label: 'Registrar peso actual'),
      const ChecklistItem(id: 'labs', label: 'Laboratorios de control'),
      const ChecklistItem(id: 'consult', label: 'Consulta médica'),
    ];

    final extra = <ChecklistItem>[];
    if (month >= 3) {
      extra.addAll([
        const ChecklistItem(id: 'nutrition', label: 'Evaluación nutricional'),
        const ChecklistItem(id: 'psychology', label: 'Sesión de psicología'),
      ]);
    }
    if (month >= 6) {
      extra.add(
        const ChecklistItem(
            id: 'imaging', label: 'Estudio de imagen de control'),
      );
    }
    return [...common, ...extra];
  }
}
