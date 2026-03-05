part of 'notification_cubit.dart';

/// Base state for [NotificationCubit].
abstract class NotificationState extends Equatable {
  const NotificationState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any fetch has been triggered.
class NotificationInitial extends NotificationState {
  const NotificationInitial();
}

/// Notifications are being fetched from the API.
class NotificationLoading extends NotificationState {
  const NotificationLoading();
}

/// Notifications fetched successfully (list may be empty).
class NotificationLoaded extends NotificationState {
  final List<NotificationEntity> notifications;

  const NotificationLoaded(this.notifications);

  /// Number of unread notifications in this list.
  int get unreadCount => notifications.where((n) => !n.isRead).length;

  @override
  List<Object?> get props => [notifications];
}

/// An error occurred while fetching or updating notifications.
class NotificationError extends NotificationState {
  final String message;

  const NotificationError(this.message);

  @override
  List<Object?> get props => [message];
}
