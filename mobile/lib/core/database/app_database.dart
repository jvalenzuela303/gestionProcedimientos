import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

// ---------------------------------------------------------------------------
// Enums (stored as TEXT)
// ---------------------------------------------------------------------------

/// Synchronization lifecycle status for any entity that participates in the
/// offline-first sync queue.
enum SyncStatus { pending, syncing, synced, conflict, deadLetter }

/// User roles in the platform.
enum UserRole { patient, doctor, coordinator, admin }

/// Patient lifecycle stage in the bariatric program.
enum LifecycleStage { candidate, preOp, postOp, followUp, discharged }

/// Candidacy evaluation status.
enum CandidacyStatus { pending, approved, rejected, onHold }

/// Clinical record category.
enum RecordType { consultation, labResult, imaging, surgical, note, vitals }

/// Appointment status.
enum AppointmentStatus { scheduled, confirmed, cancelled, completed, noShow }

/// Sync queue operation type.
enum SyncOperation { create, update, delete }

// ---------------------------------------------------------------------------
// TypeConverters
// ---------------------------------------------------------------------------

class SyncStatusConverter extends TypeConverter<SyncStatus, String> {
  const SyncStatusConverter();

  @override
  SyncStatus fromSql(String fromDb) =>
      SyncStatus.values.firstWhere((e) => e.name == fromDb,
          orElse: () => SyncStatus.pending);

  @override
  String toSql(SyncStatus value) => value.name;
}

class UserRoleConverter extends TypeConverter<UserRole, String> {
  const UserRoleConverter();

  @override
  UserRole fromSql(String fromDb) =>
      UserRole.values.firstWhere((e) => e.name == fromDb,
          orElse: () => UserRole.patient);

  @override
  String toSql(UserRole value) => value.name;
}

class LifecycleStageConverter extends TypeConverter<LifecycleStage, String> {
  const LifecycleStageConverter();

  @override
  LifecycleStage fromSql(String fromDb) =>
      LifecycleStage.values.firstWhere((e) => e.name == fromDb,
          orElse: () => LifecycleStage.candidate);

  @override
  String toSql(LifecycleStage value) => value.name;
}

class CandidacyStatusConverter extends TypeConverter<CandidacyStatus, String> {
  const CandidacyStatusConverter();

  @override
  CandidacyStatus fromSql(String fromDb) =>
      CandidacyStatus.values.firstWhere((e) => e.name == fromDb,
          orElse: () => CandidacyStatus.pending);

  @override
  String toSql(CandidacyStatus value) => value.name;
}

class RecordTypeConverter extends TypeConverter<RecordType, String> {
  const RecordTypeConverter();

  @override
  RecordType fromSql(String fromDb) =>
      RecordType.values.firstWhere((e) => e.name == fromDb,
          orElse: () => RecordType.consultation);

  @override
  String toSql(RecordType value) => value.name;
}

class AppointmentStatusConverter
    extends TypeConverter<AppointmentStatus, String> {
  const AppointmentStatusConverter();

  @override
  AppointmentStatus fromSql(String fromDb) =>
      AppointmentStatus.values.firstWhere((e) => e.name == fromDb,
          orElse: () => AppointmentStatus.scheduled);

  @override
  String toSql(AppointmentStatus value) => value.name;
}

class SyncOperationConverter extends TypeConverter<SyncOperation, String> {
  const SyncOperationConverter();

  @override
  SyncOperation fromSql(String fromDb) =>
      SyncOperation.values.firstWhere((e) => e.name == fromDb,
          orElse: () => SyncOperation.create);

  @override
  String toSql(SyncOperation value) => value.name;
}

// ---------------------------------------------------------------------------
// Table Definitions
// ---------------------------------------------------------------------------

/// Authenticated users (both patients and doctors).
class UsersTable extends Table {
  @override
  String get tableName => 'users';

  TextColumn get id => text()();
  TextColumn get emailEncrypted => text().named('email_encrypted')();
  TextColumn get role =>
      text().map(const UserRoleConverter()).named('role')();
  TextColumn get jwtToken => text().nullable().named('jwt_token')();
  TextColumn get refreshToken => text().nullable().named('refresh_token')();
  TextColumn get displayNameEncrypted =>
      text().nullable().named('display_name_encrypted')();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime).named('created_at')();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime).named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Patient clinical and demographic data.
/// All PII is encrypted at the application layer before storage.
class PatientsTable extends Table {
  @override
  String get tableName => 'patients';

  TextColumn get id => text()();
  TextColumn get userId => text().named('user_id').references(UsersTable, #id)();

  // Encrypted PII
  TextColumn get nameEncrypted => text().named('name_encrypted')();
  TextColumn get phoneEncrypted => text().nullable().named('phone_encrypted')();
  TextColumn get dobEncrypted => text().nullable().named('dob_encrypted')();

  // Clinical data (not PII, but still sensitive)
  RealColumn get bmi => real().nullable()();
  RealColumn get weightKg => real().nullable().named('weight_kg')();
  RealColumn get heightCm => real().nullable().named('height_cm')();
  TextColumn get comorbiditiesJson =>
      text().nullable().named('comorbidities_json')();
  TextColumn get allergiesJson =>
      text().nullable().withDefault(const Constant('[]')).named('allergies_json')();
  TextColumn get previousSurgeriesJson =>
      text().nullable().withDefault(const Constant('[]')).named('previous_surgeries_json')();
  TextColumn get lifecycleStage =>
      text().map(const LifecycleStageConverter()).named('lifecycle_stage')();
  TextColumn get candidacyStatus =>
      text().map(const CandidacyStatusConverter()).named('candidacy_status')();
  TextColumn get assignedDoctorId =>
      text().nullable().named('assigned_doctor_id')();

  // Gamification
  IntColumn get gamificationScore =>
      integer().withDefault(const Constant(0)).named('gamification_score')();
  IntColumn get currentStreak =>
      integer().withDefault(const Constant(0)).named('current_streak')();
  IntColumn get longestStreak =>
      integer().withDefault(const Constant(0)).named('longest_streak')();
  TextColumn get badgesJson =>
      text().withDefault(const Constant('[]')).named('badges_json')();

  // Sync
  TextColumn get syncStatus =>
      text().map(const SyncStatusConverter()).named('sync_status')();
  IntColumn get versionNumber =>
      integer().withDefault(const Constant(1)).named('version_number')();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime).named('updated_at')();
  DateTimeColumn get lastSyncedAt =>
      dateTime().nullable().named('last_synced_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Clinical records: consultations, lab results, imaging, surgical notes.
class ClinicalRecordsTable extends Table {
  @override
  String get tableName => 'clinical_records';

  TextColumn get id => text()();
  TextColumn get patientId =>
      text().named('patient_id').references(PatientsTable, #id)();
  TextColumn get recordType =>
      text().map(const RecordTypeConverter()).named('record_type')();
  TextColumn get contentEncrypted => text().named('content_encrypted')();
  TextColumn get summaryEncrypted =>
      text().nullable().named('summary_encrypted')();
  TextColumn get attachmentsJson =>
      text().nullable().named('attachments_json')();
  TextColumn get createdByDoctorId =>
      text().nullable().named('created_by_doctor_id')();
  DateTimeColumn get recordDate => dateTime().named('record_date')();
  TextColumn get syncStatus =>
      text().map(const SyncStatusConverter()).named('sync_status')();
  IntColumn get versionNumber =>
      integer().withDefault(const Constant(1)).named('version_number')();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime).named('created_at')();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime).named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Scheduled appointments between patients and doctors.
class AppointmentsTable extends Table {
  @override
  String get tableName => 'appointments';

  TextColumn get id => text()();
  TextColumn get patientId =>
      text().named('patient_id').references(PatientsTable, #id)();
  TextColumn get doctorId => text().named('doctor_id')();
  DateTimeColumn get scheduledAt => dateTime().named('scheduled_at')();
  IntColumn get durationMinutes =>
      integer().withDefault(const Constant(30)).named('duration_minutes')();
  TextColumn get appointmentType => text().named('appointment_type')();
  TextColumn get status =>
      text().map(const AppointmentStatusConverter()).named('status')();
  TextColumn get notesEncrypted =>
      text().nullable().named('notes_encrypted')();
  TextColumn get locationOrLink =>
      text().nullable().named('location_or_link')();
  TextColumn get syncStatus =>
      text().map(const SyncStatusConverter()).named('sync_status')();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime).named('created_at')();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime).named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Follow-up milestones: 1m, 3m, 6m, 12m post-surgery.
class FollowUpMilestonesTable extends Table {
  @override
  String get tableName => 'followup_milestones';

  TextColumn get id => text()();
  TextColumn get patientId =>
      text().named('patient_id').references(PatientsTable, #id)();
  IntColumn get monthNumber => integer().named('month_number')();
  DateTimeColumn get dueDate => dateTime().named('due_date')();
  DateTimeColumn get completedAt =>
      dateTime().nullable().named('completed_at')();
  TextColumn get checklistJson =>
      text().withDefault(const Constant('[]')).named('checklist_json')();
  TextColumn get symptomsJson =>
      text().nullable().named('symptoms_json')();
  RealColumn get weightAtMilestone =>
      real().nullable().named('weight_at_milestone')();
  TextColumn get status =>
      text().withDefault(const Constant('pending')).named('status')();
  TextColumn get syncStatus =>
      text().map(const SyncStatusConverter()).named('sync_status')();
  DateTimeColumn get updatedAt =>
      dateTime().withDefault(currentDateAndTime).named('updated_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Photographic evolution registry with hash integrity verification.
class PhotoRegistryTable extends Table {
  @override
  String get tableName => 'photo_registry';

  TextColumn get id => text()();
  TextColumn get patientId =>
      text().named('patient_id').references(PatientsTable, #id)();
  TextColumn get imagePathEncrypted =>
      text().named('image_path_encrypted')();
  TextColumn get sha256Hash => text().named('sha256_hash')();
  TextColumn get bodyZone => text().named('body_zone')();
  TextColumn get capturedAt => text().named('captured_at')();
  TextColumn get notes => text().nullable()();
  TextColumn get syncStatus =>
      text().map(const SyncStatusConverter()).named('sync_status')();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime).named('created_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Patient progress photos — Phase 3.
///
/// [localPath] points to the AES-256 encrypted file on disk.
/// [sha256Hash] is computed from the ORIGINAL bytes at capture time.
/// Sent to the server on sync for integrity validation.
class PhotosTable extends Table {
  @override
  String get tableName => 'photos';

  TextColumn get id => text()();
  TextColumn get patientId =>
      text().named('patient_id').references(PatientsTable, #id)();

  /// PhotoType enum value: front | side | back
  TextColumn get photoType => text().named('photo_type')();

  /// Absolute path to the AES-256 encrypted image file on device.
  TextColumn get localPath => text().named('local_path')();

  /// SHA-256 hash of the original (unencrypted) image bytes.
  TextColumn get sha256Hash => text().named('sha256_hash')();

  DateTimeColumn get takenAt =>
      dateTime().withDefault(currentDateAndTime).named('taken_at')();

  /// Patient weight in kg at the time the photo was taken.
  RealColumn get weightAtTime => real().nullable().named('weight_at_time')();

  /// LifecycleStage label: preOperative | oneMonth | threeMonths | etc.
  TextColumn get lifecycleStage => text().named('lifecycle_stage')();

  TextColumn get syncStatus =>
      text().map(const SyncStatusConverter()).named('sync_status')();

  DateTimeColumn get syncedAt => dateTime().nullable().named('synced_at')();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime).named('created_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Individual gamification point-earning events — Phase 3.
///
/// Used to reconstruct score history, evaluate badge conditions,
/// and sync earned points to the backend leaderboard.
class GamificationEventsTable extends Table {
  @override
  String get tableName => 'gamification_events';

  TextColumn get id => text()();
  TextColumn get patientId =>
      text().named('patient_id').references(PatientsTable, #id)();

  /// GamificationEventType enum value:
  /// checkIn | photoSubmission | milestoneCompleted | streakBonus |
  /// appointmentAttended | profileCompleted
  TextColumn get eventType => text().named('event_type')();

  IntColumn get pointsEarned => integer().named('points_earned')();

  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime).named('created_at')();

  /// pending | synced | dead_letter
  TextColumn get syncStatus =>
      text().map(const SyncStatusConverter()).named('sync_status')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Badge award records per patient — Phase 3.
class GamificationBadgesTable extends Table {
  @override
  String get tableName => 'gamification_badges';

  TextColumn get id => text()();
  TextColumn get patientId =>
      text().named('patient_id').references(PatientsTable, #id)();

  /// Badge ID matching BadgeEntity.id constants (e.g. 'first_step').
  TextColumn get badgeId => text().named('badge_id')();

  BoolColumn get isEarned =>
      boolean().named('is_earned').withDefault(const Constant(false))();

  DateTimeColumn get earnedAt => dateTime().nullable().named('earned_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Received notifications for the patient inbox — Phase 3.
///
/// Persisted locally for offline access and read-state tracking.
class NotificationsTable extends Table {
  @override
  String get tableName => 'notifications';

  TextColumn get id => text()();

  /// NotificationType: reminder | alert | achievement | appointment | system
  TextColumn get type => text()();

  TextColumn get title => text()();
  TextColumn get body => text()();

  BoolColumn get isRead =>
      boolean().named('is_read').withDefault(const Constant(false))();

  DateTimeColumn get receivedAt =>
      dateTime().withDefault(currentDateAndTime).named('received_at')();

  /// JSON-encoded FCM data payload for deep-link routing on tap.
  TextColumn get dataJson =>
      text().named('data_json').withDefault(const Constant('{}'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Historical adherence risk scores from the backend ML model — Phase 4.
///
/// Stored locally to enable offline chart rendering and trend analysis.
class AdherenceScoresTable extends Table {
  @override
  String get tableName => 'adherence_scores';

  TextColumn get id => text()();
  TextColumn get patientId =>
      text().named('patient_id').references(PatientsTable, #id)();

  /// 0–100. Higher value = higher risk of treatment abandonment.
  IntColumn get riskScore => integer().named('risk_score')();

  /// BAJO | MEDIO | ALTO | CRITICO
  TextColumn get riskLevel => text().named('risk_level')();

  /// JSON array: [{"factor": "streak_days", "weight": 0.3, "direction": "negative"}]
  TextColumn get factorsJson =>
      text().named('factors_json').withDefault(const Constant('[]'))();

  DateTimeColumn get calculatedAt =>
      dateTime().withDefault(currentDateAndTime).named('calculated_at')();

  @override
  Set<Column> get primaryKey => {id};
}

/// Offline sync queue. Every offline mutation is recorded here.
/// A background worker processes this queue when connectivity is restored.
class SyncQueueTable extends Table {
  @override
  String get tableName => 'sync_queue';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text().named('entity_type')();
  TextColumn get entityId => text().named('entity_id')();
  TextColumn get operation =>
      text().map(const SyncOperationConverter()).named('operation')();
  TextColumn get payloadJson => text().named('payload_json')();
  IntColumn get retryCount =>
      integer().withDefault(const Constant(0)).named('retry_count')();
  DateTimeColumn get nextRetryAt =>
      dateTime().withDefault(currentDateAndTime).named('next_retry_at')();
  TextColumn get status =>
      text().map(const SyncStatusConverter()).named('status')();
  TextColumn get errorMessage =>
      text().nullable().named('error_message')();
  DateTimeColumn get createdAt =>
      dateTime().withDefault(currentDateAndTime).named('created_at')();
  DateTimeColumn get processedAt =>
      dateTime().nullable().named('processed_at')();
}

// ---------------------------------------------------------------------------
// Database
// ---------------------------------------------------------------------------

@DriftDatabase(tables: [
  UsersTable,
  PatientsTable,
  ClinicalRecordsTable,
  AppointmentsTable,
  FollowUpMilestonesTable,
  PhotoRegistryTable,
  SyncQueueTable,
  // Phase 3 tables
  PhotosTable,
  GamificationEventsTable,
  GamificationBadgesTable,
  NotificationsTable,
  // Phase 4 tables
  AdherenceScoresTable,
])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Schema version history:
  /// v1 - Initial schema (users, patients, clinical_records, appointments,
  ///      followup_milestones, photo_registry, sync_queue)
  /// v2 - Phase 3: photos, gamification_events, gamification_badges,
  ///      notifications
  /// v3 - Phase 4: adherence_scores
  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (Migrator m) async {
          await m.createAll();
          // Performance indices.
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_patients_sync ON patients(sync_status)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_clinical_records_patient ON clinical_records(patient_id)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_appointments_patient ON appointments(patient_id, scheduled_at)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sync_queue_status ON sync_queue(status, next_retry_at)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_photo_registry_patient ON photo_registry(patient_id, created_at)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_photos_patient ON photos(patient_id, taken_at)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_gamification_events_patient ON gamification_events(patient_id, created_at)',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_notifications_read ON notifications(is_read, received_at)',
          );
        },
        onUpgrade: (Migrator m, int from, int to) async {
          if (from < 2) {
            await m.createTable(photosTable);
            await m.createTable(gamificationEventsTable);
            await m.createTable(gamificationBadgesTable);
            await m.createTable(notificationsTable);
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_photos_patient ON photos(patient_id, taken_at)',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_gamification_events_patient ON gamification_events(patient_id, created_at)',
            );
            await customStatement(
              'CREATE INDEX IF NOT EXISTS idx_notifications_read ON notifications(is_read, received_at)',
            );
          }
          if (from < 3) {
            await m.createTable(adherenceScoresTable);
          }
        },
      );

  // ---------------------------------------------------------------------------
  // User DAO methods
  // ---------------------------------------------------------------------------

  Future<UsersTableData?> getUserById(String id) =>
      (select(usersTable)..where((u) => u.id.equals(id))).getSingleOrNull();

  Future<int> upsertUser(UsersTableCompanion user) =>
      into(usersTable).insertOnConflictUpdate(user);

  Future<bool> deleteUser(String id) async {
    final count =
        await (delete(usersTable)..where((u) => u.id.equals(id))).go();
    return count > 0;
  }

  // ---------------------------------------------------------------------------
  // Patient DAO methods
  // ---------------------------------------------------------------------------

  Stream<List<PatientsTableData>> watchAllPatients() =>
      select(patientsTable).watch();

  Future<PatientsTableData?> getPatientById(String id) =>
      (select(patientsTable)..where((p) => p.id.equals(id))).getSingleOrNull();

  Future<PatientsTableData?> getPatientByUserId(String userId) =>
      (select(patientsTable)..where((p) => p.userId.equals(userId)))
          .getSingleOrNull();

  Future<int> upsertPatient(PatientsTableCompanion patient) =>
      into(patientsTable).insertOnConflictUpdate(patient);

  Future<List<PatientsTableData>> getPendingPatients() =>
      (select(patientsTable)
            ..where((p) =>
                p.syncStatus.equalsValue(SyncStatus.pending)))
          .get();

  // ---------------------------------------------------------------------------
  // Clinical Record DAO methods
  // ---------------------------------------------------------------------------

  Stream<List<ClinicalRecordsTableData>> watchRecordsForPatient(
          String patientId) =>
      (select(clinicalRecordsTable)
            ..where((r) => r.patientId.equals(patientId))
            ..orderBy([(r) => OrderingTerm.desc(r.recordDate)]))
          .watch();

  Future<int> upsertClinicalRecord(ClinicalRecordsTableCompanion record) =>
      into(clinicalRecordsTable).insertOnConflictUpdate(record);

  // ---------------------------------------------------------------------------
  // Appointment DAO methods
  // ---------------------------------------------------------------------------

  Stream<List<AppointmentsTableData>> watchAppointmentsForPatient(
          String patientId) =>
      (select(appointmentsTable)
            ..where((a) => a.patientId.equals(patientId))
            ..orderBy([(a) => OrderingTerm.asc(a.scheduledAt)]))
          .watch();

  Future<int> upsertAppointment(AppointmentsTableCompanion appointment) =>
      into(appointmentsTable).insertOnConflictUpdate(appointment);

  // ---------------------------------------------------------------------------
  // Follow-up milestone DAO methods
  // ---------------------------------------------------------------------------

  Stream<List<FollowUpMilestonesTableData>> watchMilestonesForPatient(
          String patientId) =>
      (select(followUpMilestonesTable)
            ..where((m) => m.patientId.equals(patientId))
            ..orderBy([(m) => OrderingTerm.asc(m.monthNumber)]))
          .watch();

  Future<int> upsertMilestone(FollowUpMilestonesTableCompanion milestone) =>
      into(followUpMilestonesTable).insertOnConflictUpdate(milestone);

  // ---------------------------------------------------------------------------
  // Photo Registry DAO methods
  // ---------------------------------------------------------------------------

  Stream<List<PhotoRegistryTableData>> watchPhotosForPatient(
          String patientId) =>
      (select(photoRegistryTable)
            ..where((p) => p.patientId.equals(patientId))
            ..orderBy([(p) => OrderingTerm.desc(p.createdAt)]))
          .watch();

  Future<int> insertPhoto(PhotoRegistryTableCompanion photo) =>
      into(photoRegistryTable).insert(photo);

  // ---------------------------------------------------------------------------
  // Sync Queue DAO methods
  // ---------------------------------------------------------------------------

  /// Returns all sync queue entries eligible for processing now.
  Future<List<SyncQueueTableData>> getPendingSyncItems() =>
      (select(syncQueueTable)
            ..where((s) =>
                s.status.equalsValue(SyncStatus.pending) &
                s.nextRetryAt.isSmallerOrEqualValue(DateTime.now()))
            ..orderBy([(s) => OrderingTerm.asc(s.createdAt)])
            ..limit(50))
          .get();

  Future<int> insertSyncQueueItem(SyncQueueTableCompanion item) =>
      into(syncQueueTable).insert(item);

  Future<bool> updateSyncQueueItem(SyncQueueTableCompanion item) =>
      update(syncQueueTable).replace(item);

  Future<int> deleteSyncedItems() =>
      (delete(syncQueueTable)
            ..where((s) => s.status.equalsValue(SyncStatus.synced)))
          .go();

  /// Count of pending sync items — useful for the sync progress indicator.
  Future<int> getPendingSyncCount() async {
    final result = await customSelect(
      'SELECT COUNT(*) as count FROM sync_queue WHERE status = ?',
      variables: [Variable.withString(SyncStatus.pending.name)],
    ).getSingle();
    return result.read<int>('count');
  }

  // ---------------------------------------------------------------------------
  // Photos DAO (Phase 3)
  // ---------------------------------------------------------------------------

  /// Returns all photos for [patientId] ordered by [takenAt] descending.
  Future<List<PhotosTableData>> getPhotosForPatient(String patientId) {
    return (select(photosTable)
          ..where((t) => t.patientId.equals(patientId))
          ..orderBy([(t) => OrderingTerm.desc(t.takenAt)]))
        .get();
  }

  /// Watches photos for [patientId] as a live stream.
  Stream<List<PhotosTableData>> watchPhotosTableForPatient(String patientId) {
    return (select(photosTable)
          ..where((t) => t.patientId.equals(patientId))
          ..orderBy([(t) => OrderingTerm.desc(t.takenAt)]))
        .watch();
  }

  /// Returns all photos with syncStatus = pending.
  Future<List<PhotosTableData>> getPendingPhotos() {
    return (select(photosTable)
          ..where((t) => t.syncStatus.equalsValue(SyncStatus.pending)))
        .get();
  }

  Future<int> insertPhotoRecord(PhotosTableCompanion photo) =>
      into(photosTable).insert(photo);

  /// Updates syncStatus and syncedAt for a photo.
  Future<void> updatePhotoSyncStatus({
    required String id,
    required SyncStatus status,
    DateTime? syncedAt,
  }) {
    return (update(photosTable)..where((t) => t.id.equals(id))).write(
      PhotosTableCompanion(
        syncStatus: Value(status),
        syncedAt: Value(syncedAt),
      ),
    );
  }

  Future<int> deletePhotoById(String id) =>
      (delete(photosTable)..where((t) => t.id.equals(id))).go();

  /// Returns a single photo by its [id], or null if not found.
  Future<PhotosTableData?> getPhotoById(String id) =>
      (select(photosTable)..where((t) => t.id.equals(id))).getSingleOrNull();

  // ---------------------------------------------------------------------------
  // Gamification DAO (Phase 3)
  // ---------------------------------------------------------------------------

  /// Returns all events for [patientId] ordered by [createdAt] descending.
  Future<List<GamificationEventsTableData>> getEventsForPatient(
      String patientId) {
    return (select(gamificationEventsTable)
          ..where((t) => t.patientId.equals(patientId))
          ..orderBy([(t) => OrderingTerm.desc(t.createdAt)]))
        .get();
  }

  Future<List<GamificationEventsTableData>> getPendingEventsForPatient(
      String patientId) {
    return (select(gamificationEventsTable)
          ..where((t) =>
              t.patientId.equals(patientId) &
              t.syncStatus.equalsValue(SyncStatus.pending)))
        .get();
  }

  Future<int> insertGamificationEvent(
          GamificationEventsTableCompanion event) =>
      into(gamificationEventsTable).insert(event);

  /// Returns all badge rows for [patientId].
  Future<List<GamificationBadgesTableData>> getBadgesForPatient(
      String patientId) {
    return (select(gamificationBadgesTable)
          ..where((t) => t.patientId.equals(patientId)))
        .get();
  }

  /// Upserts a badge record (insert or update on conflict by primary key).
  Future<void> upsertBadge(GamificationBadgesTableCompanion badge) =>
      into(gamificationBadgesTable).insertOnConflictUpdate(badge);

  // ---------------------------------------------------------------------------
  // Notifications DAO (Phase 3)
  // ---------------------------------------------------------------------------

  /// Returns all notifications ordered by [receivedAt] descending.
  Future<List<NotificationsTableData>> getAllNotifications() {
    return (select(notificationsTable)
          ..orderBy([(t) => OrderingTerm.desc(t.receivedAt)]))
        .get();
  }

  /// Watches all notifications as a live stream.
  Stream<List<NotificationsTableData>> watchAllNotifications() {
    return (select(notificationsTable)
          ..orderBy([(t) => OrderingTerm.desc(t.receivedAt)]))
        .watch();
  }

  Future<int> insertNotification(NotificationsTableCompanion n) =>
      into(notificationsTable).insertOnConflictUpdate(n);

  /// Count of unread notifications for badge display.
  Future<int> getUnreadNotificationCount() async {
    final result = await customSelect(
      'SELECT COUNT(*) as count FROM notifications WHERE is_read = 0',
    ).getSingle();
    return result.read<int>('count');
  }

  Future<void> markNotificationRead(String id) {
    return (update(notificationsTable)..where((t) => t.id.equals(id)))
        .write(const NotificationsTableCompanion(isRead: Value(true)));
  }

  Future<void> markAllNotificationsRead() {
    return (update(notificationsTable))
        .write(const NotificationsTableCompanion(isRead: Value(true)));
  }

  // ---------------------------------------------------------------------------
  // Adherence DAO (Phase 4)
  // ---------------------------------------------------------------------------

  /// Returns adherence score history for [patientId], latest first.
  Future<List<AdherenceScoresTableData>> getAdherenceHistory(
      String patientId) {
    return (select(adherenceScoresTable)
          ..where((t) => t.patientId.equals(patientId))
          ..orderBy([(t) => OrderingTerm.desc(t.calculatedAt)]))
        .get();
  }

  /// Returns the most recent adherence score for [patientId].
  Future<AdherenceScoresTableData?> getLatestAdherenceScore(
      String patientId) {
    return (select(adherenceScoresTable)
          ..where((t) => t.patientId.equals(patientId))
          ..orderBy([(t) => OrderingTerm.desc(t.calculatedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  Future<int> insertAdherenceScore(AdherenceScoresTableCompanion score) =>
      into(adherenceScoresTable).insert(score);
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbDir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbDir.path, 'bariatric_platform.db'));
    return NativeDatabase.createInBackground(file);
  });
}
