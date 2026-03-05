import 'package:equatable/equatable.dart';

/// Represents the type/angle of a patient progress photo.
enum PhotoType {
  front,
  side,
  back;

  String get label {
    switch (this) {
      case PhotoType.front:
        return 'Frente';
      case PhotoType.side:
        return 'Lateral';
      case PhotoType.back:
        return 'Espalda';
    }
  }

  String get icon {
    switch (this) {
      case PhotoType.front:
        return 'assets/icons/photo_front.png';
      case PhotoType.side:
        return 'assets/icons/photo_side.png';
      case PhotoType.back:
        return 'assets/icons/photo_back.png';
    }
  }
}

/// Bariatric treatment lifecycle stage at the time the photo was taken.
enum LifecycleStage {
  preOperative,
  oneMonth,
  threeMonths,
  sixMonths,
  oneYear,
  twoYears,
  longTerm;

  String get label {
    switch (this) {
      case LifecycleStage.preOperative:
        return 'Pre-operatorio';
      case LifecycleStage.oneMonth:
        return '1 mes';
      case LifecycleStage.threeMonths:
        return '3 meses';
      case LifecycleStage.sixMonths:
        return '6 meses';
      case LifecycleStage.oneYear:
        return '1 año';
      case LifecycleStage.twoYears:
        return '2 años';
      case LifecycleStage.longTerm:
        return 'Largo plazo';
    }
  }
}

/// Domain entity representing a patient progress photo.
///
/// Photos are captured in-app only (not from gallery) to preserve integrity.
/// The [sha256Hash] is computed immediately after capture and verified on sync.
class PhotoEntity extends Equatable {
  /// Unique UUID for the photo record.
  final String id;

  /// ID of the patient who owns this photo.
  final String patientId;

  /// Angle/type of the photo (front, side, back).
  final PhotoType type;

  /// Encrypted local file path (decrypted at presentation layer only).
  final String filePath;

  /// SHA-256 hash of the raw image bytes, computed at capture time.
  /// Sent to server on sync for integrity validation.
  final String sha256Hash;

  /// UTC timestamp when the photo was captured.
  final DateTime takenAt;

  /// Patient weight in kg at the time the photo was taken, for correlation.
  final double? weightKgAtTime;

  /// Treatment lifecycle stage at the time of capture.
  final LifecycleStage lifecycleStage;

  /// Sync status of this record: pending | syncing | synced | conflict | dead_letter.
  final String syncStatus;

  /// UTC timestamp when this record was successfully synced to the server.
  final DateTime? syncedAt;

  const PhotoEntity({
    required this.id,
    required this.patientId,
    required this.type,
    required this.filePath,
    required this.sha256Hash,
    required this.takenAt,
    this.weightKgAtTime,
    required this.lifecycleStage,
    this.syncStatus = 'pending',
    this.syncedAt,
  });

  PhotoEntity copyWith({
    String? id,
    String? patientId,
    PhotoType? type,
    String? filePath,
    String? sha256Hash,
    DateTime? takenAt,
    double? weightKgAtTime,
    LifecycleStage? lifecycleStage,
    String? syncStatus,
    DateTime? syncedAt,
  }) {
    return PhotoEntity(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      type: type ?? this.type,
      filePath: filePath ?? this.filePath,
      sha256Hash: sha256Hash ?? this.sha256Hash,
      takenAt: takenAt ?? this.takenAt,
      weightKgAtTime: weightKgAtTime ?? this.weightKgAtTime,
      lifecycleStage: lifecycleStage ?? this.lifecycleStage,
      syncStatus: syncStatus ?? this.syncStatus,
      syncedAt: syncedAt ?? this.syncedAt,
    );
  }

  @override
  List<Object?> get props => [
        id,
        patientId,
        type,
        filePath,
        sha256Hash,
        takenAt,
        weightKgAtTime,
        lifecycleStage,
        syncStatus,
        syncedAt,
      ];
}
