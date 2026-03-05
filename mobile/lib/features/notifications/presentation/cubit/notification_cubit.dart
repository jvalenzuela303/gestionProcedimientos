import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/notification_repository_impl.dart';
import '../../domain/notification_entity.dart';

part 'notification_state.dart';

/// Cubit managing the notification inbox for the authenticated user.
///
/// On load, fetches from the backend API and emits [NotificationLoaded].
/// Tap-to-read: calls [markRead], then reloads to reflect updated state.
class NotificationCubit extends Cubit<NotificationState> {
  final NotificationRepository _repository;

  NotificationCubit(this._repository) : super(const NotificationInitial());

  /// Fetches the notification list from the API.
  Future<void> load() async {
    emit(const NotificationLoading());
    final result = await _repository.getNotifications();
    result.fold(
      (failure) => emit(NotificationError(failure.message)),
      (list) => emit(NotificationLoaded(list)),
    );
  }

  /// Marks [id] as read on the server then reloads the list.
  Future<void> markRead(String id) async {
    // Optimistically mark as read in current state for instant UI feedback
    if (state is NotificationLoaded) {
      final current = state as NotificationLoaded;
      final updated = current.notifications
          .map((n) => n.id == id ? n.copyWith(isRead: true) : n)
          .toList();
      emit(NotificationLoaded(updated));
    }
    await _repository.markRead(id);
    // Re-fetch to stay consistent with server state
    await load();
  }

  /// Marks all currently loaded notifications as read.
  Future<void> markAllRead() async {
    if (state is! NotificationLoaded) return;
    final current = state as NotificationLoaded;
    final unread = current.notifications.where((n) => !n.isRead).toList();
    // Fire-and-forget individual mark-read calls
    for (final n in unread) {
      await _repository.markRead(n.id);
    }
    await load();
  }
}
