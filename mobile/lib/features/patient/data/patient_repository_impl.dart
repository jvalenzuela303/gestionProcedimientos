import 'dart:convert';

import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide Value;
import 'package:drift/drift.dart' as drift show Value;
import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart';
import '../../../core/errors/failures.dart';
import '../../../core/network/offline_sync_manager.dart';
import '../../../core/security/encryption_service.dart';
import '../domain/doctor_summary.dart';
import '../domain/patient_entity.dart';

/// Patient repository: API-first, local SQLite fallback, offline enqueue.
class PatientRepositoryImpl {
  final AppDatabase _db;
  final Dio _dio;
  final EncryptionService _enc;
  final OfflineSyncManager _syncManager;
  final Logger _logger;
  final _uuid = const Uuid();

  PatientRepositoryImpl({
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

  // ---------------------------------------------------------------------------
  // Read operations
  // ---------------------------------------------------------------------------

  Future<Either<Failure, PatientEntity?>> getPatientByUserId(
      String userId) async {
    try {
      // Try remote first
      final response = await _dio.get('/patients/me');
      if (response.statusCode == 200) {
        final entity = _mapRemoteToEntity(
            response.data as Map<String, dynamic>);
        await _upsertLocal(entity);
        return Right(entity);
      }
    } on DioException catch (e) {
      // 404 = authenticated but no patient profile linked yet.
      // This is a definitive server response — don't fall through to local
      // cache (local might have stale data from a previous account).
      // Return Right(null) to trigger the registration flow.
      if (e.response?.statusCode == 404) {
        _logger.i('PatientRepo.getPatientByUserId: no profile on server '
            '(404) — triggering registration flow for user $userId');
        return const Right(null);
      }

      // For any other network / server error, fall back to local cache so
      // that offline users are not sent to the registration screen.
      _logger.w('PatientRepo.getPatientByUserId: remote failed '
          '(${e.response?.statusCode}), falling back to local. $e');
    } catch (e) {
      // JSON mapping error — fall through to local cache.
      _logger.w('PatientRepo.getPatientByUserId: mapping error, '
          'falling back to local. $e');
    }

    // Fallback: local SQLite (covers offline / 5xx cases).
    // If no local record exists, return a network failure so the dashboard
    // shows an offline message rather than sending the user to registration.
    final local = await _db.getPatientByUserId(userId);
    if (local == null) {
      return const Left(NetworkFailure(
          message: 'Sin conexión. Verifica tu red e intenta de nuevo.'));
    }
    return Right(_mapLocalToEntity(local));
  }

  Future<Either<Failure, PatientEntity?>> getPatientById(
      String patientId) async {
    try {
      final response = await _dio.get('/patients/$patientId');
      if (response.statusCode == 200) {
        final entity =
            _mapRemoteToEntity(response.data as Map<String, dynamic>);
        await _upsertLocal(entity);
        return Right(entity);
      }
    } on DioException catch (_) {
      _logger.w('PatientRepo.getPatientById: remote failed, using local.');
    }
    final local = await _db.getPatientById(patientId);
    if (local == null) return const Right(null);
    return Right(_mapLocalToEntity(local));
  }

  Future<Either<Failure, List<PatientEntity>>> getAllPatients({
    String? query,
    PatientLifecycleStage? stage,
    int page = 1,
    int pageSize = 20,
  }) async {
    try {
      final response = await _dio.get('/patients', queryParameters: {
        if (query != null && query.isNotEmpty) 'q': query,
        if (stage != null) 'stage': stage.name,
        'page': page,
        'page_size': pageSize,
      });
      final list = (response.data['items'] as List)
          .map((e) => _mapRemoteToEntity(e as Map<String, dynamic>))
          .toList();
      // Cache locally
      for (final p in list) {
        await _upsertLocal(p);
      }
      return Right(list);
    } on DioException catch (_) {
      // Return local list
      final locals = await _db.watchAllPatients().first;
      return Right(locals.map(_mapLocalToEntity).toList());
    }
  }

  // ---------------------------------------------------------------------------
  // Write operations
  // ---------------------------------------------------------------------------

  Future<Either<Failure, PatientEntity>> createPatient(
      PatientEntity entity) async {
    final id = entity.id.isEmpty ? _uuid.v4() : entity.id;
    final updated = entity.copyWith(id: id, updatedAt: DateTime.now());

    // Always persist locally first
    await _upsertLocal(updated, syncStatus: SyncStatus.pending);

    try {
      // Use the dedicated self-registration endpoint that:
      //  1. Accepts snake_case fields matching the Flutter PatientEntity
      //  2. Only requires name, weight, height (not email / nationalId)
      //  3. Auto-links the JWT userId to the new patient row so that
      //     GET /patients/me resolves on the next login (no more loop)
      final response = await _dio.post('/patients/self-register',
          data: _mapEntityToSelfRegister(updated));
      if (response.statusCode == 201 || response.statusCode == 200) {
        final created =
            _mapRemoteToEntity(response.data as Map<String, dynamic>);
        await _upsertLocal(created, syncStatus: SyncStatus.synced);
        return Right(created);
      }
    } on DioException catch (e) {
      _logger.w('PatientRepo.createPatient: offline — enqueued. ${e.message}');
      await _syncManager.enqueue(
        entityType: 'patient',
        entityId: id,
        operation: SyncOperation.create,
        payload: _mapEntityToSelfRegister(updated),
      );
    }
    return Right(updated);
  }

  Future<Either<Failure, PatientEntity>> updatePatient(
      PatientEntity entity) async {
    final updated = entity.copyWith(updatedAt: DateTime.now());
    await _upsertLocal(updated, syncStatus: SyncStatus.pending);

    try {
      final response = await _dio.put('/patients/${entity.id}',
          data: _mapEntityToRemote(updated));
      if (response.statusCode == 200) {
        final result =
            _mapRemoteToEntity(response.data as Map<String, dynamic>);
        await _upsertLocal(result, syncStatus: SyncStatus.synced);
        return Right(result);
      }
    } on DioException catch (e) {
      _logger.w('PatientRepo.updatePatient: offline — enqueued. ${e.message}');
      await _syncManager.enqueue(
        entityType: 'patient',
        entityId: entity.id,
        operation: SyncOperation.update,
        payload: _mapEntityToRemote(updated),
      );
    }
    return Right(updated);
  }

  // ---------------------------------------------------------------------------
  // Doctor helpers
  // ---------------------------------------------------------------------------

  /// Fetches the list of active doctors for the current clinical centre.
  ///
  /// Returns an empty list on network failure so the dropdown is simply
  /// hidden rather than crashing the registration form.
  Future<List<DoctorSummary>> fetchDoctors() async {
    try {
      final response = await _dio.get('/doctors');
      final list = (response.data as List).map((e) {
        final map = e as Map<String, dynamic>;
        return DoctorSummary(
          id: map['id'] as String,
          email: map['email'] as String,
        );
      }).toList();
      return list;
    } on DioException catch (e) {
      _logger.w('PatientRepo.fetchDoctors: failed. ${e.message}');
      return [];
    }
  }

  // ---------------------------------------------------------------------------
  // Mapping: local Drift row <-> domain entity
  // ---------------------------------------------------------------------------

  PatientEntity _mapLocalToEntity(PatientsTableData row) {
    final comorbidities = row.comorbiditiesJson != null
        ? List<String>.from(
            jsonDecode(row.comorbiditiesJson!) as List)
        : <String>[];
    final badges = List<String>.from(
        jsonDecode(row.badgesJson) as List);

    final allergies = row.allergiesJson != null
        ? List<String>.from(jsonDecode(row.allergiesJson!) as List)
        : <String>[];
    final previousSurgeries = row.previousSurgeriesJson != null
        ? List<String>.from(jsonDecode(row.previousSurgeriesJson!) as List)
        : <String>[];

    return PatientEntity(
      id: row.id,
      userId: row.userId,
      name: _enc.decrypt(row.nameEncrypted),
      phone: _enc.decryptNullable(row.phoneEncrypted),
      dateOfBirth: row.dobEncrypted != null
          ? DateTime.tryParse(_enc.decrypt(row.dobEncrypted!))
          : null,
      bmi: row.bmi,
      weightKg: row.weightKg,
      heightCm: row.heightCm,
      comorbidities: comorbidities,
      allergies: allergies,
      previousSurgeries: previousSurgeries,
      previousTreatments: const [], // not stored locally — fetched from remote
      lifecycleStage: _mapStage(row.lifecycleStage),
      candidacyStatus: _mapCandidacy(row.candidacyStatus),
      assignedDoctorId: row.assignedDoctorId,
      gamificationScore: row.gamificationScore,
      currentStreak: row.currentStreak,
      longestStreak: row.longestStreak,
      badges: badges,
      updatedAt: row.updatedAt,
    );
  }

  Future<void> _upsertLocal(
    PatientEntity entity, {
    SyncStatus syncStatus = SyncStatus.synced,
  }) async {
    await _db.upsertPatient(
      PatientsTableCompanion(
        id: drift.Value(entity.id),
        userId: drift.Value(entity.userId),
        nameEncrypted: drift.Value(_enc.encrypt(entity.name)),
        phoneEncrypted: drift.Value(_enc.encryptNullable(entity.phone)),
        dobEncrypted: drift.Value(
          entity.dateOfBirth != null
              ? _enc.encrypt(entity.dateOfBirth!.toIso8601String())
              : null,
        ),
        bmi: drift.Value(entity.bmi),
        weightKg: drift.Value(entity.weightKg),
        heightCm: drift.Value(entity.heightCm),
        comorbiditiesJson:
            drift.Value(jsonEncode(entity.comorbidities)),
        allergiesJson:
            drift.Value(jsonEncode(entity.allergies)),
        previousSurgeriesJson:
            drift.Value(jsonEncode(entity.previousSurgeries)),
        lifecycleStage:
            drift.Value(_unmapStage(entity.lifecycleStage)),
        candidacyStatus:
            drift.Value(_unmapCandidacy(entity.candidacyStatus)),
        assignedDoctorId: drift.Value(entity.assignedDoctorId),
        gamificationScore: drift.Value(entity.gamificationScore),
        currentStreak: drift.Value(entity.currentStreak),
        longestStreak: drift.Value(entity.longestStreak),
        badgesJson: drift.Value(jsonEncode(entity.badges)),
        syncStatus: drift.Value(syncStatus),
        updatedAt: drift.Value(entity.updatedAt),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Mapping: remote JSON <-> domain entity
  // ---------------------------------------------------------------------------

  PatientEntity _mapRemoteToEntity(Map<String, dynamic> json) {
    // Backend PatientResponse uses camelCase (Spring Boot default).
    // The name field is intentionally absent (HIPAA — no PII in response).
    // Use a non-empty placeholder so AES encryption never receives ''.
    final nameRaw = json['name'] as String?;
    final name = (nameRaw != null && nameRaw.isNotEmpty) ? nameRaw : 'Paciente';

    return PatientEntity(
      id: json['id'] as String,
      userId: (json['userId'] as String?) ?? (json['user_id'] as String?) ?? '',
      name: name,
      phone: json['phone'] as String?,
      dateOfBirth: (json['dateOfBirth'] ?? json['date_of_birth']) != null
          ? DateTime.tryParse(
              (json['dateOfBirth'] ?? json['date_of_birth']) as String)
          : null,
      bmi: (json['bmi'] as num?)?.toDouble(),
      weightKg: ((json['weightKg'] ?? json['weight_kg']) as num?)?.toDouble(),
      heightCm: ((json['heightCm'] ?? json['height_cm']) as num?)?.toDouble(),
      // Backend sends ICD-10 codes as 'comorbidityIcd10Codes'
      comorbidities:
          ((json['comorbidityIcd10Codes'] ?? json['comorbidities'])
                      as List<dynamic>?)
                  ?.map((e) => e as String)
                  .toList() ??
              [],
      allergies: (json['allergies'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      previousSurgeries:
          ((json['previousSurgeries'] ?? json['previous_surgeries'])
                      as List<dynamic>?)
                  ?.map((e) => e as String)
                  .toList() ??
              [],
      previousTreatments:
          ((json['previousTreatments'] ?? json['previous_treatments'])
                      as List<dynamic>?)
                  ?.map((e) => e as String)
                  .toList() ??
              [],
      lifecycleStage: _mapStageFromString(
          (json['lifecycleStage'] ?? json['lifecycle_stage']) as String? ??
              'candidate'),
      candidacyStatus: _mapCandidacyFromString(
          (json['candidacyStatusType'] ?? json['candidacy_status'])
                  as String? ??
              'pending'),
      assignedDoctorId:
          (json['assignedDoctorId'] ?? json['assigned_doctor_id']) as String?,
      gamificationScore:
          (json['gamificationScore'] ?? json['gamification_score']) as int? ??
              0,
      currentStreak:
          (json['currentStreak'] ?? json['current_streak']) as int? ?? 0,
      longestStreak:
          (json['longestStreak'] ?? json['longest_streak']) as int? ?? 0,
      badges: (json['badges'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      updatedAt: (json['updatedAt'] ?? json['updated_at']) != null
          ? DateTime.parse(
              (json['updatedAt'] ?? json['updated_at']) as String)
          : DateTime.now(),
    );
  }

  /// Payload for [POST /patients/self-register].
  ///
  /// Field names must match [SelfRegisterPatientRequest] on the backend exactly.
  /// Note: date_of_birth is sent as YYYY-MM-DD (strip the time part of ISO-8601).
  Map<String, dynamic> _mapEntityToSelfRegister(PatientEntity e) {
    String? dob;
    if (e.dateOfBirth != null) {
      final iso = e.dateOfBirth!.toIso8601String(); // "2000-03-15T00:00:00.000"
      dob = iso.split('T').first; // "2000-03-15"
    }
    return {
      'name': e.name,
      'phone': e.phone,
      'date_of_birth': dob,
      'weight_kg': e.weightKg,
      'height_cm': e.heightCm,
      'comorbidities': e.comorbidities,
      'allergies': e.allergies,
      'previous_surgeries': e.previousSurgeries,
      'previous_treatments': e.previousTreatments,
      'consent_accepted': true,
      'privacy_accepted': true,
      'assigned_doctor_id': e.assignedDoctorId,
    };
  }

  Map<String, dynamic> _mapEntityToRemote(PatientEntity e) => {
        'id': e.id,
        'user_id': e.userId,
        'name': e.name,
        'phone': e.phone,
        'date_of_birth': e.dateOfBirth?.toIso8601String(),
        'bmi': e.bmi,
        'weight_kg': e.weightKg,
        'height_cm': e.heightCm,
        'comorbidities': e.comorbidities,
        'allergies': e.allergies,
        'previous_surgeries': e.previousSurgeries,
        'previous_treatments': e.previousTreatments,
        'lifecycle_stage': e.lifecycleStage.name,
        'candidacy_status': e.candidacyStatus.name,
        'assigned_doctor_id': e.assignedDoctorId,
      };

  // ---------------------------------------------------------------------------
  // Enum converters
  // ---------------------------------------------------------------------------

  PatientLifecycleStage _mapStage(LifecycleStage s) {
    switch (s) {
      case LifecycleStage.candidate:
        return PatientLifecycleStage.candidate;
      case LifecycleStage.preOp:
        return PatientLifecycleStage.preOp;
      case LifecycleStage.postOp:
        return PatientLifecycleStage.postOp;
      case LifecycleStage.followUp:
        return PatientLifecycleStage.followUp;
      case LifecycleStage.discharged:
        return PatientLifecycleStage.discharged;
    }
  }

  LifecycleStage _unmapStage(PatientLifecycleStage s) {
    switch (s) {
      case PatientLifecycleStage.candidate:
        return LifecycleStage.candidate;
      case PatientLifecycleStage.preOp:
        return LifecycleStage.preOp;
      case PatientLifecycleStage.postOp:
        return LifecycleStage.postOp;
      case PatientLifecycleStage.followUp:
        return LifecycleStage.followUp;
      case PatientLifecycleStage.discharged:
        return LifecycleStage.discharged;
    }
  }

  PatientLifecycleStage _mapStageFromString(String s) {
    return PatientLifecycleStage.values.firstWhere(
      (e) => e.name == s,
      orElse: () => PatientLifecycleStage.candidate,
    );
  }

  PatientCandidacyStatus _mapCandidacy(CandidacyStatus s) {
    switch (s) {
      case CandidacyStatus.approved:
        return PatientCandidacyStatus.approved;
      case CandidacyStatus.rejected:
        return PatientCandidacyStatus.rejected;
      case CandidacyStatus.onHold:
        return PatientCandidacyStatus.onHold;
      case CandidacyStatus.pending:
        return PatientCandidacyStatus.pending;
    }
  }

  CandidacyStatus _unmapCandidacy(PatientCandidacyStatus s) {
    switch (s) {
      case PatientCandidacyStatus.approved:
        return CandidacyStatus.approved;
      case PatientCandidacyStatus.rejected:
        return CandidacyStatus.rejected;
      case PatientCandidacyStatus.onHold:
        return CandidacyStatus.onHold;
      case PatientCandidacyStatus.pending:
        return CandidacyStatus.pending;
    }
  }

  PatientCandidacyStatus _mapCandidacyFromString(String s) {
    return PatientCandidacyStatus.values.firstWhere(
      (e) => e.name == s,
      orElse: () => PatientCandidacyStatus.pending,
    );
  }
}
