part of 'photo_bloc.dart';

/// Base class for all Photo feature events.
abstract class PhotoEvent extends Equatable {
  const PhotoEvent();

  @override
  List<Object?> get props => [];
}

/// Triggered when the user selects a body zone and taps "Capturar".
/// The BLoC will initialize the camera and transition to capture mode.
class CapturePhotoRequested extends PhotoEvent {
  final String patientId;
  final PhotoType type;
  final LifecycleStage lifecycleStage;
  final double? weightKgAtTime;

  const CapturePhotoRequested({
    required this.patientId,
    required this.type,
    required this.lifecycleStage,
    this.weightKgAtTime,
  });

  @override
  List<Object?> get props => [patientId, type, lifecycleStage, weightKgAtTime];
}

/// Triggered after the camera plugin returns an [XFile].
/// Processes the file: hash → encrypt → persist.
class PhotoCapturedFromCamera extends PhotoEvent {
  final XFile xFile;
  final String patientId;
  final PhotoType type;
  final LifecycleStage lifecycleStage;
  final double? weightKgAtTime;

  const PhotoCapturedFromCamera({
    required this.xFile,
    required this.patientId,
    required this.type,
    required this.lifecycleStage,
    this.weightKgAtTime,
  });

  @override
  List<Object?> get props => [xFile.path, patientId, type, lifecycleStage];
}

/// Triggered when the user confirms the photo preview.
/// Moves the pending entity to sync queue.
class PhotoConfirmed extends PhotoEvent {
  final PhotoEntity entity;

  const PhotoConfirmed({required this.entity});

  @override
  List<Object?> get props => [entity.id];
}

/// Triggered when the user discards the photo preview.
/// Deletes the temporary local file.
class PhotoDiscarded extends PhotoEvent {
  final PhotoEntity entity;

  const PhotoDiscarded({required this.entity});

  @override
  List<Object?> get props => [entity.id];
}

/// Triggered when the photo timeline screen opens.
/// Loads all photos for the given patient.
class LoadPhotoTimeline extends PhotoEvent {
  final String patientId;
  final PhotoType? filterType;

  const LoadPhotoTimeline({required this.patientId, this.filterType});

  @override
  List<Object?> get props => [patientId, filterType];
}

/// Triggered by WorkManager or manual pull-to-refresh.
/// Syncs all pending photos to the backend.
class SyncPhotos extends PhotoEvent {
  const SyncPhotos();
}

/// Triggered when the user deletes a photo from the timeline.
class DeletePhotoRequested extends PhotoEvent {
  final String photoId;

  const DeletePhotoRequested({required this.photoId});

  @override
  List<Object?> get props => [photoId];
}

/// Triggered when the user selects two photos for before/after comparison.
class SelectPhotosForComparison extends PhotoEvent {
  final String beforePhotoId;
  final String afterPhotoId;

  const SelectPhotosForComparison({
    required this.beforePhotoId,
    required this.afterPhotoId,
  });

  @override
  List<Object?> get props => [beforePhotoId, afterPhotoId];
}
