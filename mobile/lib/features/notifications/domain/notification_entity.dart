import 'package:equatable/equatable.dart';

/// Type of notification received by the patient.
enum NotificationType {
  reminder,
  alert,
  achievement,
  appointment,
  system;

  String get label {
    switch (this) {
      case NotificationType.reminder:
        return 'Recordatorio';
      case NotificationType.alert:
        return 'Alerta';
      case NotificationType.achievement:
        return 'Logro';
      case NotificationType.appointment:
        return 'Cita';
      case NotificationType.system:
        return 'Sistema';
    }
  }

  int get iconCode {
    switch (this) {
      case NotificationType.reminder:
        return 0xe3ae; // notifications_active
      case NotificationType.alert:
        return 0xe7f5; // warning_amber
      case NotificationType.achievement:
        return 0xe54f; // military_tech
      case NotificationType.appointment:
        return 0xe3f4; // calendar_today
      case NotificationType.system:
        return 0xe88e; // info_outline
    }
  }

  int get colorValue {
    switch (this) {
      case NotificationType.reminder:
        return 0xFF6366F1;
      case NotificationType.alert:
        return 0xFFEF4444;
      case NotificationType.achievement:
        return 0xFFF59E0B;
      case NotificationType.appointment:
        return 0xFF22C55E;
      case NotificationType.system:
        return 0xFF64748B;
    }
  }
}

/// Domain entity representing a single notification stored locally.
class NotificationEntity extends Equatable {
  final String id;
  final NotificationType type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime receivedAt;
  final Map<String, dynamic> data;

  const NotificationEntity({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    this.isRead = false,
    required this.receivedAt,
    this.data = const {},
  });

  NotificationEntity copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? body,
    bool? isRead,
    DateTime? receivedAt,
    Map<String, dynamic>? data,
  }) {
    return NotificationEntity(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      body: body ?? this.body,
      isRead: isRead ?? this.isRead,
      receivedAt: receivedAt ?? this.receivedAt,
      data: data ?? this.data,
    );
  }

  @override
  List<Object?> get props => [id, type, title, body, isRead, receivedAt];
}
