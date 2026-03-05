import 'package:camera/camera.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';

import '../../data/photo_repository_impl.dart';
import '../../domain/photo_entity.dart';
import '../../domain/photo_repository.dart';

part 'photo_event.dart';
part 'photo_state.dart';

/// BLoC for the Photos feature.
///
/// Chosen over Cubit because photo capture is event-driven and has complex
/// state branching: zone selection → camera active → preview → save/discard.
///
/// Key flows:
/// - [CapturePhotoRequested] → transitions to [PhotoCameraActive]
/// - [PhotoCapturedFromCamera] → processes XFile → [PhotoPreviewReady]
/// - [PhotoConfirmed] → saves entity → [PhotoSavedLocally]
/// - [LoadPhotoTimeline] → [PhotoTimelineLoaded]
/// - [SyncPhotos] → [PhotoSyncCompleted]
class PhotoBloc extends Bloc<PhotoEvent, PhotoState> {
  final PhotoRepositoryImpl _repository;
  final Logger _logger;

  PhotoBloc({
    required PhotoRepositoryImpl repository,
    Logger? logger,
  })  : _repository = repository,
        _logger = logger ?? Logger(),
        super(const PhotoInitial()) {
    on<CapturePhotoRequested>(_onCapturePhotoRequested);
    on<PhotoCapturedFromCamera>(_onPhotoCapturedFromCamera);
    on<PhotoConfirmed>(_onPhotoConfirmed);
    on<PhotoDiscarded>(_onPhotoDiscarded);
    on<LoadPhotoTimeline>(_onLoadPhotoTimeline);
    on<SyncPhotos>(_onSyncPhotos);
    on<DeletePhotoRequested>(_onDeletePhotoRequested);
    on<SelectPhotosForComparison>(_onSelectPhotosForComparison);
  }

  // ---------------------------------------------------------------------------
  // Event handlers
  // ---------------------------------------------------------------------------

  Future<void> _onCapturePhotoRequested(
    CapturePhotoRequested event,
    Emitter<PhotoState> emit,
  ) async {
    emit(PhotoCameraActive(
      selectedType: event.type,
      selectedStage: event.lifecycleStage,
    ));
  }

  Future<void> _onPhotoCapturedFromCamera(
    PhotoCapturedFromCamera event,
    Emitter<PhotoState> emit,
  ) async {
    emit(const PhotoLoading(message: 'Procesando imagen...'));

    final result = await _repository.processCapture(
      xFile: event.xFile,
      patientId: event.patientId,
      type: event.type,
      lifecycleStage: event.lifecycleStage,
      weightKgAtTime: event.weightKgAtTime,
    );

    result.fold(
      (failure) {
        _logger.e('Photo capture failed: ${failure.message}');
        emit(PhotoError(message: failure.message));
      },
      (entity) {
        _logger.i('Photo processed, awaiting confirmation: ${entity.id}');
        emit(PhotoPreviewReady(capturedPhoto: entity));
      },
    );
  }

  Future<void> _onPhotoConfirmed(
    PhotoConfirmed event,
    Emitter<PhotoState> emit,
  ) async {
    emit(PhotoSavedLocally(savedPhoto: event.entity, isSyncing: true));

    // Attempt immediate sync in background.
    final syncResult = await _repository.syncPendingPhotos();
    syncResult.fold(
      (failure) {
        // Sync failed but save succeeded — still a success from patient's POV.
        _logger.w('Immediate sync failed, will retry in background: ${failure.message}');
        emit(PhotoSavedLocally(savedPhoto: event.entity, isSyncing: false));
      },
      (count) {
        _logger.i('Immediate sync succeeded: $count photos');
        emit(PhotoSavedLocally(savedPhoto: event.entity, isSyncing: false));
      },
    );
  }

  Future<void> _onPhotoDiscarded(
    PhotoDiscarded event,
    Emitter<PhotoState> emit,
  ) async {
    await _repository.deletePhoto(event.entity.id);
    emit(const PhotoZoneSelectionReady());
  }

  Future<void> _onLoadPhotoTimeline(
    LoadPhotoTimeline event,
    Emitter<PhotoState> emit,
  ) async {
    emit(const PhotoLoading(message: 'Cargando fotos...'));

    final result = await _repository.getPhotoTimeline(
      patientId: event.patientId,
      filterType: event.filterType,
    );

    result.fold(
      (failure) => emit(PhotoError(message: failure.message)),
      (photos) {
        final pendingCount = photos.where((p) => p.syncStatus == 'pending').length;
        emit(PhotoTimelineLoaded(photos: photos, pendingSyncCount: pendingCount));
      },
    );
  }

  Future<void> _onSyncPhotos(
    SyncPhotos event,
    Emitter<PhotoState> emit,
  ) async {
    final currentPhotos = state is PhotoTimelineLoaded
        ? (state as PhotoTimelineLoaded).photos
        : <PhotoEntity>[];

    final result = await _repository.syncPendingPhotos();

    result.fold(
      (failure) => emit(PhotoError(message: failure.message)),
      (syncedCount) {
        emit(PhotoSyncCompleted(
          syncedCount: syncedCount,
          conflictCount: 0, // Conflicts are surfaced individually via SyncConflictFailure.
          allPhotos: currentPhotos,
        ));
      },
    );
  }

  Future<void> _onDeletePhotoRequested(
    DeletePhotoRequested event,
    Emitter<PhotoState> emit,
  ) async {
    emit(const PhotoLoading(message: 'Eliminando foto...'));

    final deleteResult = await _repository.deletePhoto(event.photoId);

    deleteResult.fold(
      (failure) => emit(PhotoError(message: failure.message)),
      (_) {
        // Reload timeline after deletion.
        // The caller must provide patientId — reload is triggered by UI
        // dispatching a new [LoadPhotoTimeline] event after this state.
        emit(const PhotoInitial());
      },
    );
  }

  Future<void> _onSelectPhotosForComparison(
    SelectPhotosForComparison event,
    Emitter<PhotoState> emit,
  ) async {
    emit(const PhotoLoading(message: 'Preparando comparación...'));

    final beforeResult = await _repository.getPhotoById(event.beforePhotoId);
    final afterResult = await _repository.getPhotoById(event.afterPhotoId);

    if (beforeResult.isLeft() || afterResult.isLeft()) {
      emit(const PhotoError(message: 'No se pudieron cargar las fotos para comparar.'));
      return;
    }

    emit(PhotoComparisonReady(
      beforePhoto: beforeResult.getOrElse(() => throw StateError('unreachable')),
      afterPhoto: afterResult.getOrElse(() => throw StateError('unreachable')),
    ));
  }
}
