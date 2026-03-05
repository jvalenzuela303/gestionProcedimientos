import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import '../../../core/errors/failures.dart';
import '../../../core/network/dio_client.dart';
import '../domain/notification_entity.dart';

/// Maps a backend [notificationType] string to the local [NotificationType] enum.
NotificationType _mapType(String raw) {
  switch (raw.toUpperCase()) {
    case 'REMINDER':
      return NotificationType.reminder;
    case 'ALERT':
    case 'ESCALATION':
      return NotificationType.alert;
    case 'ACHIEVEMENT':
    case 'BADGE':
      return NotificationType.achievement;
    case 'APPOINTMENT':
      return NotificationType.appointment;
    default:
      return NotificationType.system;
  }
}

/// Repository for notification data. API-only (no local cache needed for this MVP).
class NotificationRepository {
  final DioClient _client;

  NotificationRepository({required DioClient client}) : _client = client;

  /// Returns the latest [limit] notifications for the authenticated user.
  Future<Either<Failure, List<NotificationEntity>>> getNotifications(
      {int limit = 50}) async {
    try {
      final response = await _client.get(
        '/notifications',
        queryParameters: {'limit': limit},
      );
      final rawList = response.data;
      final list = rawList is List
          ? rawList
          : (rawList as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
      final entities = list.map((e) {
        final map = e as Map<String, dynamic>;
        return NotificationEntity(
          id: map['id'] as String,
          title: map['title'] as String,
          body: map['body'] as String,
          type: _mapType(map['notificationType'] as String? ?? 'SYSTEM'),
          isRead: map['isRead'] as bool? ?? false,
          receivedAt: DateTime.parse(map['createdAt'] as String),
          data: {
            if (map['referenceId'] != null) 'referenceId': map['referenceId'],
            if (map['referenceType'] != null)
              'referenceType': map['referenceType'],
          },
        );
      }).toList();
      return Right(entities);
    } on DioException catch (e) {
      return Left(
          ServerFailure(message: e.message ?? 'Error al cargar notificaciones'));
    }
  }

  /// Marks a single notification as read (PUT /notifications/{id}/read).
  Future<Either<Failure, void>> markRead(String id) async {
    try {
      await _client.put('/notifications/$id/read');
      return const Right(null);
    } on DioException catch (e) {
      return Left(ServerFailure(message: e.message ?? 'Error al marcar notificacion'));
    }
  }

  /// Returns the count of unread notifications.
  Future<Either<Failure, int>> getUnreadCount() async {
    try {
      final response = await _client.get('/notifications/unread-count');
      final count = (response.data as Map<String, dynamic>)['count'];
      return Right((count as num?)?.toInt() ?? 0);
    } on DioException catch (e) {
      return Left(ServerFailure(message: e.message ?? 'Error al obtener conteo'));
    }
  }
}
