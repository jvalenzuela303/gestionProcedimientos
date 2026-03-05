part of 'photo_bloc.dart';

/// Base class for all Photo feature states.
abstract class PhotoState extends Equatable {
  const PhotoState();

  @override
  List<Object?> get props => [];
}

/// Initial state — no photos loaded, camera idle.
class PhotoInitial extends PhotoState {
  const PhotoInitial();
}

/// Camera is initializing or a photo is being processed.
class PhotoLoading extends PhotoState {
  final String message;

  const PhotoLoading({this.message = 'Procesando...'});

  @override
  List<Object?> get props => [message];
}

/// Camera is ready and user is selecting the body zone.
class PhotoZoneSelectionReady extends PhotoState {
  const PhotoZoneSelectionReady();
}

/// Camera is active and previewing the live feed.
class PhotoCameraActive extends PhotoState {
  final PhotoType selectedType;
  final LifecycleStage selectedStage;

  const PhotoCameraActive({
    required this.selectedType,
    required this.selectedStage,
  });

  @override
  List<Object?> get props => [selectedType, selectedStage];
}

/// A photo was just captured and is pending user confirmation.
/// Shows preview screen with confirm / discard options.
class PhotoPreviewReady extends PhotoState {
  final PhotoEntity capturedPhoto;

  const PhotoPreviewReady({required this.capturedPhoto});

  @override
  List<Object?> get props => [capturedPhoto.id];
}

/// Photo was confirmed, saved locally, and queued for sync.
class PhotoSavedLocally extends PhotoState {
  final PhotoEntity savedPhoto;
  final bool isSyncing;

  const PhotoSavedLocally({
    required this.savedPhoto,
    this.isSyncing = false,
  });

  @override
  List<Object?> get props => [savedPhoto.id, isSyncing];
}

/// Timeline loaded successfully.
class PhotoTimelineLoaded extends PhotoState {
  final List<PhotoEntity> photos;
  final int pendingSyncCount;

  const PhotoTimelineLoaded({
    required this.photos,
    this.pendingSyncCount = 0,
  });

  @override
  List<Object?> get props => [photos, pendingSyncCount];
}

/// Sync completed with results.
class PhotoSyncCompleted extends PhotoState {
  final int syncedCount;
  final int conflictCount;
  final List<PhotoEntity> allPhotos;

  const PhotoSyncCompleted({
    required this.syncedCount,
    required this.conflictCount,
    required this.allPhotos,
  });

  @override
  List<Object?> get props => [syncedCount, conflictCount, allPhotos];
}

/// Two photos selected for before/after comparison.
class PhotoComparisonReady extends PhotoState {
  final PhotoEntity beforePhoto;
  final PhotoEntity afterPhoto;

  const PhotoComparisonReady({
    required this.beforePhoto,
    required this.afterPhoto,
  });

  @override
  List<Object?> get props => [beforePhoto.id, afterPhoto.id];
}

/// An error occurred in the Photos feature.
class PhotoError extends PhotoState {
  final String message;
  final bool isRecoverable;

  const PhotoError({
    required this.message,
    this.isRecoverable = true,
  });

  @override
  List<Object?> get props => [message, isRecoverable];
}
