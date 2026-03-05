import 'dart:io';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:crypto/crypto.dart';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:logger/logger.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../../../core/database/app_database.dart'
    hide LifecycleStage, LifecycleStageConverter;
import '../../../core/errors/failures.dart';
import '../../../core/security/encryption_service.dart';
import '../domain/photo_entity.dart';
import '../domain/photo_repository.dart';

/// Implementation of [PhotoRepository] with offline-first behavior backed by
/// the Drift [AppDatabase].
///
/// Capture flow:
/// 1. Receive XFile from camera plugin.
/// 2. Read raw bytes → compute SHA-256.
/// 3. Encrypt bytes → write to app documents directory.
/// 4. Persist record to SQLite via [AppDatabase.insertPhotoRecord] (sync_status = pending).
/// 5. Attempt immediate sync if network is available.
class PhotoRepositoryImpl implements PhotoRepository {
  final AppDatabase _db;
  final EncryptionService _encryptionService;
  final Dio _dio;
  final Logger _logger;
  final Uuid _uuid;

  PhotoRepositoryImpl({
    required AppDatabase db,
    required EncryptionService encryptionService,
    required Dio dio,
    Logger? logger,
    Uuid? uuid,
  })  : _db = db,
        _encryptionService = encryptionService,
        _dio = dio,
        _logger = logger ?? Logger(),
        _uuid = uuid ?? const Uuid();

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, PhotoEntity>> capturePhoto({
    required String patientId,
    required PhotoType type,
    required LifecycleStage lifecycleStage,
    double? weightKgAtTime,
  }) async {
    try {
      // Open camera and get file from plugin caller (XFile passed via event).
      // NOTE: Actual camera opening is handled in the BLoC/Cubit by calling
      // CameraController directly. This method processes the captured XFile.
      // This design follows separation of concerns: UI owns camera lifecycle.
      // The BLoC dispatches the XFile to this method after capture.
      throw UnimplementedError(
        'Call processCapture(xFile, ...) with the XFile from CameraController.',
      );
    } catch (e) {
      return Left(CacheFailure(message: e.toString()));
    }
  }

  /// Processes an [XFile] captured by the camera.
  ///
  /// This is the real entry point called from [PhotoBloc] after the
  /// [CameraController] captures an image.
  Future<Either<Failure, PhotoEntity>> processCapture({
    required XFile xFile,
    required String patientId,
    required PhotoType type,
    required LifecycleStage lifecycleStage,
    double? weightKgAtTime,
  }) async {
    try {
      // Step 1: Read raw bytes.
      final Uint8List rawBytes = await xFile.readAsBytes();

      // Step 2: Compute SHA-256 hash of the original bytes.
      final String hash = _computeSha256(rawBytes);
      _logger.d('Photo SHA-256: ${hash.substring(0, 16)}...');

      // Step 3: Encrypt bytes using AES-256-CBC.
      final Uint8List encryptedBytes = _encryptionService.encryptBytes(rawBytes);

      // Step 4: Write encrypted file to app documents directory.
      final String localPath = await _writeEncryptedFile(
        patientId: patientId,
        bytes: encryptedBytes,
        type: type,
      );

      // Step 5: Build the entity.
      final String photoId = _uuid.v4();
      final DateTime now = DateTime.now().toUtc();

      final PhotoEntity entity = PhotoEntity(
        id: photoId,
        patientId: patientId,
        type: type,
        filePath: localPath,
        sha256Hash: hash,
        takenAt: now,
        weightKgAtTime: weightKgAtTime,
        lifecycleStage: lifecycleStage,
        syncStatus: 'pending',
      );

      // Step 6: Persist to Drift SQLite with sync_status = pending.
      await _db.insertPhotoRecord(PhotosTableCompanion(
        id: Value(entity.id),
        patientId: Value(entity.patientId),
        photoType: Value(entity.type.name),
        localPath: Value(entity.filePath),
        sha256Hash: Value(entity.sha256Hash),
        takenAt: Value(entity.takenAt),
        weightAtTime: Value(entity.weightKgAtTime),
        lifecycleStage: Value(entity.lifecycleStage.name),
        syncStatus: const Value(SyncStatus.pending),
      ));

      _logger.i('Photo saved locally: ${entity.id}');
      return Right(entity);
    } on FileSystemException catch (e) {
      _logger.e('File system error during photo capture', error: e);
      return Left(CacheFailure(message: 'Error al guardar la foto: ${e.message}'));
    } catch (e) {
      _logger.e('Unexpected error during photo capture', error: e);
      return Left(CacheFailure(message: 'Error inesperado: $e'));
    }
  }

  @override
  Future<Either<Failure, List<PhotoEntity>>> getPhotoTimeline({
    required String patientId,
    PhotoType? filterType,
  }) async {
    try {
      // DAO already orders by takenAt DESC.
      final rows = await _db.getPhotosForPatient(patientId);
      var photos = rows.map(_fromRow).toList();

      if (filterType != null) {
        photos = photos.where((p) => p.type == filterType).toList();
      }

      return Right(photos);
    } catch (e) {
      return Left(CacheFailure(message: 'Error al cargar fotos: $e'));
    }
  }

  @override
  Future<Either<Failure, PhotoEntity>> getPhotoById(String photoId) async {
    try {
      final row = await _db.getPhotoById(photoId);
      if (row == null) {
        return Left(NotFoundFailure(message: 'Foto no encontrada: $photoId'));
      }
      return Right(_fromRow(row));
    } catch (e) {
      return Left(CacheFailure(message: 'Error al cargar foto: $e'));
    }
  }

  @override
  Future<Either<Failure, int>> syncPendingPhotos() async {
    final pendingRows = await _db.getPendingPhotos();
    if (pendingRows.isEmpty) return const Right(0);

    final pending = pendingRows.map(_fromRow).toList();
    int syncedCount = 0;

    for (final photo in pending) {
      final result = await _syncSinglePhoto(photo);
      result.fold(
        (failure) => _logger.w('Sync failed for photo ${photo.id}: ${failure.message}'),
        (_) async {
          await _db.updatePhotoSyncStatus(
            id: photo.id,
            status: SyncStatus.synced,
            syncedAt: DateTime.now().toUtc(),
          );
          syncedCount++;
        },
      );
    }

    _logger.i('Photos synced: $syncedCount / ${pending.length}');
    return Right(syncedCount);
  }

  @override
  Future<Either<Failure, void>> deletePhoto(String photoId) async {
    try {
      final row = await _db.getPhotoById(photoId);
      if (row == null) {
        return Left(NotFoundFailure(message: 'Foto no encontrada'));
      }

      final photo = _fromRow(row);

      // Delete local encrypted file.
      final file = File(photo.filePath);
      if (await file.exists()) {
        await file.delete();
      }

      // If synced, notify server.
      if (photo.syncStatus == 'synced') {
        try {
          await _dio.delete('/photos/$photoId');
        } on DioException catch (e) {
          _logger.w('Remote delete failed (will retry): $e');
        }
      }

      await _db.deletePhotoById(photoId);
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure(message: 'Error al eliminar foto: $e'));
    }
  }

  @override
  Future<Either<Failure, Map<LifecycleStage, int>>> getPhotoCountByStage(
    String patientId,
  ) async {
    try {
      final rows = await _db.getPhotosForPatient(patientId);
      final photos = rows.map(_fromRow);
      final Map<LifecycleStage, int> result = {};

      for (final stage in LifecycleStage.values) {
        result[stage] = photos.where((p) => p.lifecycleStage == stage).length;
      }

      return Right(result);
    } catch (e) {
      return Left(CacheFailure(message: 'Error al contar fotos: $e'));
    }
  }

  // ---------------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------------

  /// Maps a Drift [PhotosTableData] row to a domain [PhotoEntity].
  PhotoEntity _fromRow(PhotosTableData row) => PhotoEntity(
        id: row.id,
        patientId: row.patientId,
        type: PhotoType.values.firstWhere(
          (e) => e.name == row.photoType,
          orElse: () => PhotoType.front,
        ),
        filePath: row.localPath,
        sha256Hash: row.sha256Hash,
        takenAt: row.takenAt,
        weightKgAtTime: row.weightAtTime,
        lifecycleStage: LifecycleStage.values.firstWhere(
          (e) => e.name == row.lifecycleStage,
          orElse: () => LifecycleStage.preOperative,
        ),
        syncStatus: row.syncStatus.name,
        syncedAt: row.syncedAt,
      );

  String _computeSha256(Uint8List bytes) {
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<String> _writeEncryptedFile({
    required String patientId,
    required Uint8List bytes,
    required PhotoType type,
  }) async {
    final dir = await getApplicationDocumentsDirectory();
    final photosDir = Directory('${dir.path}/photos/$patientId');
    if (!await photosDir.exists()) {
      await photosDir.create(recursive: true);
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final filename = '${type.name}_$timestamp.enc';
    final filePath = '${photosDir.path}/$filename';

    await File(filePath).writeAsBytes(bytes);
    return filePath;
  }

  Future<Either<Failure, void>> _syncSinglePhoto(PhotoEntity photo) async {
    try {
      // Read encrypted file.
      final encryptedBytes = await File(photo.filePath).readAsBytes();
      // Decrypt to get original bytes for upload.
      final rawBytes = _encryptionService.decryptBytes(encryptedBytes);

      final formData = FormData.fromMap({
        'patientId': photo.patientId,
        'photoType': photo.type.name.toUpperCase(),
        'sha256Hash': photo.sha256Hash,
        'takenAt': photo.takenAt.toIso8601String(),
        'lifecycleStage': photo.lifecycleStage.name,
        if (photo.weightKgAtTime != null)
          'weightKgAtTime': photo.weightKgAtTime.toString(),
        'file': MultipartFile.fromBytes(rawBytes, filename: '${photo.id}.jpg'),
      });

      await _dio.post('/photos', data: formData);
      return const Right(null);
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        // Conflict: server has a newer version.
        await _db.updatePhotoSyncStatus(
          id: photo.id,
          status: SyncStatus.conflict,
        );
        return Left(SyncConflictFailure(
          message: 'Conflicto de sincronización para foto ${photo.id}',
          entityType: 'Photo',
          entityId: photo.id,
          serverVersion: (e.response?.data as Map<String, dynamic>?) ?? {},
        ));
      }
      return Left(ServerFailure(
        message: e.message ?? 'Error de red al sincronizar foto',
        statusCode: e.response?.statusCode,
      ));
    } catch (e) {
      return Left(CacheFailure(message: 'Error al sincronizar foto: $e'));
    }
  }
}
