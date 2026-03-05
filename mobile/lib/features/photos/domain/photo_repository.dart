import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import 'photo_entity.dart';

/// Abstract repository interface for the Photos feature.
///
/// All implementations must satisfy the offline-first contract:
/// captures succeed without network, syncs happen in background.
abstract class PhotoRepository {
  /// Captures a new photo for [patientId] at the given [type] and [stage].
  ///
  /// Opens the native camera. On capture:
  /// 1. Computes SHA-256 of raw bytes.
  /// 2. Stores encrypted copy in local path.
  /// 3. Persists [PhotoEntity] with sync_status = pending.
  ///
  /// Returns the saved [PhotoEntity] or a [Failure].
  Future<Either<Failure, PhotoEntity>> capturePhoto({
    required String patientId,
    required PhotoType type,
    required LifecycleStage lifecycleStage,
    double? weightKgAtTime,
  });

  /// Retrieves all photos for [patientId], ordered by [takenAt] descending.
  Future<Either<Failure, List<PhotoEntity>>> getPhotoTimeline({
    required String patientId,
    PhotoType? filterType,
  });

  /// Retrieves a single photo by [photoId].
  Future<Either<Failure, PhotoEntity>> getPhotoById(String photoId);

  /// Syncs all pending photos to the backend.
  ///
  /// On HTTP 409 conflict, persists the photo with sync_status = conflict
  /// and surfaces it to the UI for manual resolution.
  Future<Either<Failure, int>> syncPendingPhotos();

  /// Deletes a photo locally and, if synced, sends a DELETE request to server.
  Future<Either<Failure, void>> deletePhoto(String photoId);

  /// Returns the count of photos grouped by [LifecycleStage] for a patient.
  Future<Either<Failure, Map<LifecycleStage, int>>> getPhotoCountByStage(
    String patientId,
  );
}
