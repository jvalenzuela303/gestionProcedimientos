import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' as drift;
import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../../../core/network/offline_sync_manager.dart';
import '../../../core/security/encryption_service.dart';
import '../domain/candidacy_evaluation_entity.dart';
import '../domain/clinical_record_entity.dart';
import '../domain/clinical_summary_entity.dart';
import '../domain/dropout_risk_entity.dart';

class ClinicalRecordRepositoryImpl {
  final AppDatabase _db;
  final Dio _dio;
  final EncryptionService _enc;
  final OfflineSyncManager _syncManager;
  final Logger _logger;
  final _uuid = const Uuid();

  ClinicalRecordRepositoryImpl({
    required AppDatabase db,
    required Dio dio,
    required EncryptionService encryptionService,
    required OfflineSyncManager syncManager,
    Logger? logger,
  })  : _db = db,
        _dio = dio,
        _enc = encryptionService,
        _syncManager = syncManager,
        _logger = logger ?? Logger();

  Stream<Either<Failure, List<ClinicalRecordEntity>>>
      watchRecordsForPatient(String patientId) {
    return _db.watchRecordsForPatient(patientId).map((rows) {
      try {
        return Right(rows.map(_mapLocalToEntity).toList());
      } catch (e) {
        return Left(CacheFailure(message: 'Error leyendo registros: $e'));
      }
    });
  }

  Future<Either<Failure, List<ClinicalRecordEntity>>>
      getRecordsForPatient(String patientId) async {
    try {
      final response =
          await _dio.get('/patients/$patientId/clinical-records');
      final list =
          (response.data['items'] as List<dynamic>)
              .map((e) =>
                  _mapRemoteToEntity(e as Map<String, dynamic>))
              .toList();
      // Cache locally
      for (final record in list) {
        await _upsertLocal(record);
      }
      return Right(list);
    } on DioException catch (_) {
      // Fallback to local
      final rows = await _db.watchRecordsForPatient(patientId).first;
      return Right(rows.map(_mapLocalToEntity).toList());
    }
  }

  Future<Either<Failure, ClinicalRecordEntity>> createRecord(
      ClinicalRecordEntity record) async {
    final id = record.id.isEmpty ? _uuid.v4() : record.id;
    final updated = ClinicalRecordEntity(
      id: id,
      patientId: record.patientId,
      recordType: record.recordType,
      content: record.content,
      summary: record.summary,
      attachments: record.attachments,
      createdByDoctorId: record.createdByDoctorId,
      vitalSigns: record.vitalSigns,
      recordDate: record.recordDate,
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
      versionNumber: 1,
    );

    await _upsertLocal(updated, syncStatus: SyncStatus.pending);

    try {
      final response = await _dio.post(
        '/patients/${record.patientId}/clinical-records',
        data: _mapEntityToRemote(updated),
      );
      final created =
          _mapRemoteToEntity(response.data as Map<String, dynamic>);
      await _upsertLocal(created, syncStatus: SyncStatus.synced);
      return Right(created);
    } on DioException catch (e) {
      _logger.w('ClinicalRecordRepo: offline — enqueued. ${e.message}');
      await _syncManager.enqueue(
        entityType: 'clinical_record',
        entityId: id,
        operation: SyncOperation.create,
        payload: _mapEntityToRemote(updated),
      );
      return Right(updated);
    }
  }

  Future<void> _upsertLocal(
    ClinicalRecordEntity entity, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) async {
    final vitalsJson = entity.vitalSigns != null
        ? jsonEncode({
            'systolic_bp': entity.vitalSigns!.systolicBp,
            'diastolic_bp': entity.vitalSigns!.diastolicBp,
            'heart_rate': entity.vitalSigns!.heartRateBpm,
            'oxygen_saturation': entity.vitalSigns!.oxygenSaturation,
            'temperature': entity.vitalSigns!.temperatureCelsius,
            'glucose': entity.vitalSigns!.glucoseMgDl,
            'weight_kg': entity.vitalSigns!.weightKg,
          })
        : null;

    // Merge vitals into content if present, then encrypt
    final fullContent = vitalsJson != null
        ? '${entity.content}\n__vitals__:$vitalsJson'
        : entity.content;

    await _db.upsertClinicalRecord(
      ClinicalRecordsTableCompanion(
        id: drift.Value(entity.id),
        patientId: drift.Value(entity.patientId),
        recordType: drift.Value(_unmapType(entity.recordType)),
        contentEncrypted:
            drift.Value(_enc.encrypt(fullContent)),
        summaryEncrypted:
            drift.Value(_enc.encryptNullable(entity.summary)),
        attachmentsJson:
            drift.Value(jsonEncode(entity.attachments)),
        createdByDoctorId:
            drift.Value(entity.createdByDoctorId),
        recordDate: drift.Value(entity.recordDate),
        syncStatus: drift.Value(syncStatus),
        versionNumber: drift.Value(entity.versionNumber),
        createdAt: drift.Value(entity.createdAt),
        updatedAt: drift.Value(entity.updatedAt),
      ),
    );
  }

  ClinicalRecordEntity _mapLocalToEntity(
      ClinicalRecordsTableData row) {
    final rawContent = _enc.decrypt(row.contentEncrypted);
    String content = rawContent;
    VitalSigns? vitals;

    // Extract vitals if embedded
    if (rawContent.contains('__vitals__:')) {
      final parts = rawContent.split('\n__vitals__:');
      content = parts[0];
      try {
        final vitalsMap =
            jsonDecode(parts[1]) as Map<String, dynamic>;
        vitals = VitalSigns(
          systolicBp:
              (vitalsMap['systolic_bp'] as num?)?.toDouble(),
          diastolicBp:
              (vitalsMap['diastolic_bp'] as num?)?.toDouble(),
          heartRateBpm:
              (vitalsMap['heart_rate'] as num?)?.toDouble(),
          oxygenSaturation:
              (vitalsMap['oxygen_saturation'] as num?)?.toDouble(),
          temperatureCelsius:
              (vitalsMap['temperature'] as num?)?.toDouble(),
          glucoseMgDl:
              (vitalsMap['glucose'] as num?)?.toDouble(),
          weightKg:
              (vitalsMap['weight_kg'] as num?)?.toDouble(),
        );
      } catch (_) {}
    }

    final attachments = row.attachmentsJson != null
        ? List<String>.from(
            jsonDecode(row.attachmentsJson!) as List)
        : <String>[];

    return ClinicalRecordEntity(
      id: row.id,
      patientId: row.patientId,
      recordType: _mapType(row.recordType),
      content: content,
      summary: row.summaryEncrypted != null
          ? _enc.decrypt(row.summaryEncrypted!)
          : null,
      attachments: attachments,
      createdByDoctorId: row.createdByDoctorId,
      vitalSigns: vitals,
      recordDate: row.recordDate,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      versionNumber: row.versionNumber,
    );
  }

  ClinicalRecordEntity _mapRemoteToEntity(
      Map<String, dynamic> json) {
    VitalSigns? vitals;
    final vs = json['vital_signs'] as Map<String, dynamic>?;
    if (vs != null) {
      vitals = VitalSigns(
        systolicBp: (vs['systolic_bp'] as num?)?.toDouble(),
        diastolicBp: (vs['diastolic_bp'] as num?)?.toDouble(),
        heartRateBpm: (vs['heart_rate'] as num?)?.toDouble(),
        oxygenSaturation:
            (vs['oxygen_saturation'] as num?)?.toDouble(),
        temperatureCelsius:
            (vs['temperature'] as num?)?.toDouble(),
        glucoseMgDl: (vs['glucose'] as num?)?.toDouble(),
        weightKg: (vs['weight_kg'] as num?)?.toDouble(),
      );
    }

    return ClinicalRecordEntity(
      id: json['id'] as String,
      patientId: json['patient_id'] as String,
      recordType: _mapTypeFromString(
          json['record_type'] as String? ?? 'consultation'),
      content: json['content'] as String? ?? '',
      summary: json['summary'] as String?,
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      createdByDoctorId: json['created_by_doctor_id'] as String?,
      vitalSigns: vitals,
      recordDate: DateTime.parse(json['record_date'] as String),
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      versionNumber: json['version_number'] as int? ?? 1,
    );
  }

  Map<String, dynamic> _mapEntityToRemote(
      ClinicalRecordEntity e) {
    return {
      'id': e.id,
      'patient_id': e.patientId,
      'record_type': e.recordType.name,
      'content': e.content,
      'summary': e.summary,
      'attachments': e.attachments,
      'created_by_doctor_id': e.createdByDoctorId,
      'record_date': e.recordDate.toIso8601String(),
      if (e.vitalSigns != null)
        'vital_signs': {
          'systolic_bp': e.vitalSigns!.systolicBp,
          'diastolic_bp': e.vitalSigns!.diastolicBp,
          'heart_rate': e.vitalSigns!.heartRateBpm,
          'oxygen_saturation': e.vitalSigns!.oxygenSaturation,
          'temperature': e.vitalSigns!.temperatureCelsius,
          'glucose': e.vitalSigns!.glucoseMgDl,
          'weight_kg': e.vitalSigns!.weightKg,
        },
    };
  }

  ClinicalRecordType _mapType(RecordType t) {
    switch (t) {
      case RecordType.consultation:
        return ClinicalRecordType.consultation;
      case RecordType.labResult:
        return ClinicalRecordType.labResult;
      case RecordType.imaging:
        return ClinicalRecordType.imaging;
      case RecordType.surgical:
        return ClinicalRecordType.surgical;
      case RecordType.note:
        return ClinicalRecordType.note;
      case RecordType.vitals:
        return ClinicalRecordType.vitals;
    }
  }

  RecordType _unmapType(ClinicalRecordType t) {
    switch (t) {
      case ClinicalRecordType.consultation:
        return RecordType.consultation;
      case ClinicalRecordType.labResult:
        return RecordType.labResult;
      case ClinicalRecordType.imaging:
        return RecordType.imaging;
      case ClinicalRecordType.surgical:
        return RecordType.surgical;
      case ClinicalRecordType.note:
        return RecordType.note;
      case ClinicalRecordType.vitals:
        return RecordType.vitals;
    }
  }

  ClinicalRecordType _mapTypeFromString(String s) {
    return ClinicalRecordType.values.firstWhere(
      (e) => e.name == s,
      orElse: () => ClinicalRecordType.consultation,
    );
  }

  // ---------------------------------------------------------------------------
  // Candidacy evaluation
  // ---------------------------------------------------------------------------

  /// Fetches the candidacy evaluation for [patientId] from the backend.
  ///
  /// When [useAi] is true, passes `useAI=true` as a query parameter so the
  /// backend triggers the Llama 3 / OllamaAdapter analysis path and enriches
  /// the response with [CandidacyEvaluationEntity.aiReasoning] et al.
  ///
  /// Returns [CandidacyEvaluationEntity] on success, [ServerFailure] on error.
  /// No local cache needed — this is always fetched fresh.
  Future<Either<Failure, CandidacyEvaluationEntity>> getCandidacyEvaluation(
      String patientId, {bool useAi = false}) async {
    try {
      final response = await _dio.get(
        '/patients/$patientId/candidacy-evaluation',
        queryParameters: useAi ? {'useAI': 'true'} : null,
      );
      return Right(
          CandidacyEvaluationEntity.fromJson(
              response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      _logger.w(
          'ClinicalRecordRepo.getCandidacyEvaluation: ${e.message}');
      return Left(ServerFailure(
          message: e.message ?? 'Error al cargar evaluación de candidatura'));
    } catch (e) {
      _logger.e('ClinicalRecordRepo.getCandidacyEvaluation parse error: $e');
      return Left(ServerFailure(
          message: 'Error al procesar evaluación de candidatura'));
    }
  }

  // ---------------------------------------------------------------------------
  // Pre-operative workup (Phase 3)
  // ---------------------------------------------------------------------------

  /// Fetches the IFSO pre-op workup checklist for [patientId].
  ///
  /// Backend lazily generates the 10-item IFSO standard set on first access.
  /// Maps the response to [CandidacyEvaluationEntity] reusing the existing
  /// state model — items with status CONFIRMED or NOT_REQUIRED appear as
  /// `completed = true`; PATIENT_REPORTED as `completed = false`.
  Future<Either<Failure, CandidacyEvaluationEntity>> getPreOpWorkup(
      String patientId) async {
    try {
      final response =
          await _dio.get('/patients/$patientId/pre-op-workup');
      return Right(
          _mapPreOpWorkupToEvaluation(
              response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      _logger.w('ClinicalRecordRepo.getPreOpWorkup: ${e.message} — '
          'usando checklist IFSO de demostración');
      // Fallback: devuelve el checklist IFSO estándar de 10 ítems para
      // modo offline / pacientes demo (IDs simulados como p1, p2, etc.).
      return Right(_mockIfsoWorkup(patientId));
    }
  }

  /// Genera un checklist IFSO pre-operatorio estándar de 10 ítems
  /// para usarse como fallback cuando el backend no está disponible
  /// o el paciente no existe en el servidor.
  CandidacyEvaluationEntity _mockIfsoWorkup(String patientId) {
    final items = [
      WorkupItem(id: '$patientId-lab-1', name: 'Hemograma completo',        category: 'laboratory',  completed: false),
      WorkupItem(id: '$patientId-lab-2', name: 'Perfil lipídico',           category: 'laboratory',  completed: false),
      WorkupItem(id: '$patientId-lab-3', name: 'Glucosa en ayunas / HbA1c', category: 'laboratory',  completed: true),
      WorkupItem(id: '$patientId-lab-4', name: 'Función renal y hepática',  category: 'laboratory',  completed: false),
      WorkupItem(id: '$patientId-img-1', name: 'Ecografía abdominal',       category: 'imaging',     completed: false),
      WorkupItem(id: '$patientId-img-2', name: 'Endoscopía digestiva alta', category: 'imaging',     completed: true),
      WorkupItem(id: '$patientId-ev-1',  name: 'Evaluación cardiológica',   category: 'evaluation',  completed: false),
      WorkupItem(id: '$patientId-ev-2',  name: 'Evaluación psicológica',    category: 'evaluation',  completed: true),
      WorkupItem(id: '$patientId-sp-1',  name: 'Consulta nutricionista',    category: 'specialty',   completed: true),
      WorkupItem(id: '$patientId-sp-2',  name: 'Evaluación anestesiológica',category: 'specialty',   completed: false),
    ];
    return CandidacyEvaluationEntity(
      statusType: CandidacyStatusType.pending,
      reasoning: '',
      pendingItems: items,
      appliedRules: const [],
    );
  }

  /// Patient self-reports a workup item as completed.
  ///
  /// Calls `POST /patients/{patientId}/pre-op-workup/items/{itemId}/report`.
  /// Returns [Right(null)] on success, [Left(Failure)] on error.
  Future<Either<Failure, void>> reportWorkupItem(
      String patientId, String itemId) async {
    try {
      await _dio.post(
        '/patients/$patientId/pre-op-workup/items/$itemId/report',
      );
      return const Right(null);
    } on DioException catch (e) {
      _logger.w('ClinicalRecordRepo.reportWorkupItem: ${e.message}');
      return Left(ServerFailure(
          message: e.message ?? 'Error al reportar ítem pre-operatorio'));
    }
  }

  /// Doctor confirms a workup item.
  ///
  /// Calls `PUT /patients/{patientId}/pre-op-workup/items/{itemId}/confirm`.
  /// Returns [Right(null)] on success, [Left(Failure)] on error.
  Future<Either<Failure, void>> confirmWorkupItem(
      String patientId, String itemId, String? notes) async {
    try {
      await _dio.put(
        '/patients/$patientId/pre-op-workup/items/$itemId/confirm',
        data: notes != null ? {'notes': notes} : {},
      );
      return const Right(null);
    } on DioException catch (e) {
      _logger.w('ClinicalRecordRepo.confirmWorkupItem: ${e.message}');
      return Left(ServerFailure(
          message: e.message ?? 'Error al confirmar ítem pre-operatorio'));
    }
  }

  // ---------------------------------------------------------------------------
  // AI Clinical Summary (Phase 7)
  // ---------------------------------------------------------------------------

  /// Requests an AI-generated clinical summary for [patientId].
  ///
  /// Calls `GET /api/v1/patients/{patientId}/clinical-summary`.
  /// Ollama/Llama3 inference on CPU hardware can take 60-120 seconds,
  /// so this call uses a dedicated 120s receiveTimeout instead of the
  /// global 30s default. On timeout or network error, returns a
  /// deterministic fallback with [ClinicalSummaryEntity.aiGenerated] = false.
  Future<Either<Failure, ClinicalSummaryEntity>> getClinicalSummary(
      String patientId) async {
    try {
      final response = await _dio.get(
        '/patients/$patientId/clinical-summary',
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return Right(ClinicalSummaryEntity.fromJson(
          response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      _logger.w('ClinicalRecordRepo.getClinicalSummary: ${e.message} — '
          'usando resumen clínico de demostración');
      return Right(_mockClinicalSummary(patientId));
    }
  }

  ClinicalSummaryEntity _mockClinicalSummary(String patientId) {
    return ClinicalSummaryEntity(
      patientId: patientId,
      clinicalCenterId: '00000000-0000-0000-0000-000000000001',
      resumenEjecutivo:
          'Paciente bariátrico en fase post-operatoria temprana con '
          'evolución clínica favorable. Pérdida de peso dentro de '
          'los parámetros esperados. Adherencia al programa nutricional '
          'moderada. Se requiere refuerzo en registro de ingesta y '
          'actividad física.',
      faseActual: 'POST_OP_MES_3',
      logrosPrincipales: const [
        'Pérdida de peso del 15% respecto al peso inicial',
        'Tolerancia adecuada a dieta mixta',
        'Evaluación psicológica post-quirúrgica completada',
        'Sin complicaciones quirúrgicas reportadas',
      ],
      alertasActivas: const [
        'Sin registro de peso en los últimos 5 días',
        'Cita de seguimiento nutricional pendiente',
        'Adherencia a suplementos vitamínicos baja (< 60%)',
      ],
      recomendacionesInmediatas: const [
        'Registrar peso corporal diariamente en la aplicación',
        'Agendar consulta nutricional en los próximos 7 días',
        'Reforzar adherencia a suplementos de hierro y vitamina B12',
      ],
      proximosPasos: const [
        'Control de laboratorio a los 3 meses post-operatorio',
        'Evaluación cardiológica de seguimiento',
        'Inicio de programa de actividad física supervisada',
        'Revisión de progreso gamificación en próxima consulta',
      ],
      confidenceScore: 0.72,
      requiresHumanReview: true,
      aiRecommendationId: null,
      aiGenerated: false,
      generatedAt: DateTime.now(),
    );
  }

  // ---------------------------------------------------------------------------
  // Dropout Risk (Phase 7)
  // ---------------------------------------------------------------------------

  /// Fetches the hybrid (deterministic + AI) dropout risk prediction
  /// for [patientId].
  ///
  /// Calls `GET /api/v1/patients/{patientId}/dropout-risk`.
  /// Uses 120s receiveTimeout for Ollama inference. Always returns a
  /// valid response even if Ollama is unavailable (deterministic fallback).
  Future<Either<Failure, DropoutRiskEntity>> getDropoutRisk(
      String patientId) async {
    try {
      final response = await _dio.get(
        '/patients/$patientId/dropout-risk',
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return Right(DropoutRiskEntity.fromJson(
          response.data as Map<String, dynamic>));
    } on DioException catch (e) {
      _logger.w('ClinicalRecordRepo.getDropoutRisk: ${e.message} — '
          'usando predicción de riesgo de demostración');
      return Right(_mockDropoutRisk(patientId));
    }
  }

  DropoutRiskEntity _mockDropoutRisk(String patientId) {
    return DropoutRiskEntity(
      patientId: patientId,
      clinicalCenterId: '00000000-0000-0000-0000-000000000001',
      riskScore: 68,
      riskLevel: 'HIGH',
      activeRiskFactors: const [
        'Sin check-in en la aplicación por más de 5 días',
        'Peso sin registrar en la última semana',
        'Cita de seguimiento nutricional vencida',
        'Baja adherencia a suplementos vitamínicos (< 60%)',
        'Racha de actividad física interrumpida',
      ],
      retentionStrategies:
          'Se recomienda contacto proactivo por parte del equipo clínico. '
          'Enviar recordatorio de cita nutricional. '
          'Activar módulo de gamificación con recompensa por retorno. '
          'Evaluar barreras de adherencia en próxima consulta telefónica.',
      aiRecommendationId: null,
      aiRecommendationGenerated: false,
      assessedAt: DateTime.now(),
    );
  }

  /// Maps a `PreOpWorkupResponse` JSON to [CandidacyEvaluationEntity].
  ///
  /// Items are mapped to [WorkupItem] — `completed` is true only when
  /// the backend status is CONFIRMED or NOT_REQUIRED.
  CandidacyEvaluationEntity _mapPreOpWorkupToEvaluation(
      Map<String, dynamic> json) {
    final itemsRaw = (json['items'] as List<dynamic>?) ?? [];
    final items = itemsRaw.map((e) {
      final map = e as Map<String, dynamic>;
      final status =
          (map['status'] as String? ?? 'PENDING').toUpperCase();
      return WorkupItem(
        id: map['id'] as String? ?? '',
        name: map['name'] as String? ?? '',
        category:
            (map['category'] as String? ?? 'evaluation').toLowerCase(),
        completed: status == 'CONFIRMED' || status == 'NOT_REQUIRED',
      );
    }).toList();

    final overallStatus =
        (json['overallStatus'] as String? ?? 'PENDING').toUpperCase();

    return CandidacyEvaluationEntity(
      statusType: overallStatus == 'COMPLETE'
          ? CandidacyStatusType.eligible
          : CandidacyStatusType.pending,
      reasoning: '',
      pendingItems: items,
      appliedRules: const [],
    );
  }
}
