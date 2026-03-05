import 'package:equatable/equatable.dart';

/// Type of bariatric surgery procedure.
enum SurgeryType { primary, revision }

/// Lifecycle status of a surgery record.
enum SurgeryStatus { scheduled, inProgress, completed, cancelled }

/// Domain entity representing a bariatric surgery record.
class SurgeryEntity extends Equatable {
  final String id;
  final String patientId;
  final String surgeonId;
  final DateTime scheduledAt;
  final SurgeryType type;
  final SurgeryStatus status;
  final String? operatingRoomId;
  final DateTime createdAt;

  const SurgeryEntity({
    required this.id,
    required this.patientId,
    required this.surgeonId,
    required this.scheduledAt,
    required this.type,
    required this.status,
    this.operatingRoomId,
    required this.createdAt,
  });

  /// Number of days until the surgery. Negative if in the past.
  int get daysUntilSurgery {
    final now = DateTime.now();
    final diff = DateTime(
      scheduledAt.year,
      scheduledAt.month,
      scheduledAt.day,
    ).difference(DateTime(now.year, now.month, now.day));
    return diff.inDays;
  }

  /// Human-readable surgery type label.
  String get typeLabel {
    return switch (type) {
      SurgeryType.primary => 'Cirugia Primaria',
      SurgeryType.revision => 'Cirugia de Revision',
    };
  }

  factory SurgeryEntity.fromJson(Map<String, dynamic> json) {
    final typeStr =
        (json['type'] as String? ?? 'PRIMARY').toUpperCase();
    final statusStr =
        (json['status'] as String? ?? 'SCHEDULED').toUpperCase();

    return SurgeryEntity(
      id: json['id'] as String,
      patientId: json['patientId'] as String,
      surgeonId: json['surgeonId'] as String,
      scheduledAt: DateTime.parse(json['scheduledAt'] as String),
      type: switch (typeStr) {
        'REVISION' => SurgeryType.revision,
        _ => SurgeryType.primary,
      },
      status: switch (statusStr) {
        'IN_PROGRESS' => SurgeryStatus.inProgress,
        'COMPLETED' => SurgeryStatus.completed,
        'CANCELLED' => SurgeryStatus.cancelled,
        _ => SurgeryStatus.scheduled,
      },
      operatingRoomId: json['operatingRoomId'] as String?,
      createdAt: DateTime.parse(
          json['createdAt'] as String? ?? DateTime.now().toIso8601String()),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'patientId': patientId,
        'surgeonId': surgeonId,
        'scheduledAt': scheduledAt.toUtc().toIso8601String(),
        'type': type.name.toUpperCase(),
        'status': status.name.toUpperCase(),
        'operatingRoomId': operatingRoomId,
        'createdAt': createdAt.toIso8601String(),
      };

  @override
  List<Object?> get props => [
        id,
        patientId,
        surgeonId,
        scheduledAt,
        type,
        status,
        operatingRoomId,
        createdAt,
      ];
}
