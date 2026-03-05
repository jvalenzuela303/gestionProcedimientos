import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../domain/notification_entity.dart';
import 'cubit/notification_cubit.dart';

/// Notification inbox screen.
///
/// Features:
/// - Filter chips: All, Recordatorios, Alertas, Logros, Citas.
/// - Swipe-to-dismiss to mark as read.
/// - Unread count badge on app bar.
/// - Empty state per filter.
///
/// Requires [NotificationCubit] in the widget tree (provided by the router).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  NotificationType? _activeFilter;

  @override
  void initState() {
    super.initState();
    // Trigger initial load when screen first mounts.
    context.read<NotificationCubit>().load();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationCubit, NotificationState>(
      builder: (context, state) {
        if (state is NotificationInitial || state is NotificationLoading) {
          return _buildLoadingScaffold();
        }

        if (state is NotificationError) {
          return _buildErrorScaffold(state.message);
        }

        final notifications =
            state is NotificationLoaded ? state.notifications : <NotificationEntity>[];
        final filtered = _activeFilter == null
            ? notifications
            : notifications.where((n) => n.type == _activeFilter).toList();
        final unreadCount =
            notifications.where((n) => !n.isRead).length;

        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: _buildAppBar(context, unreadCount, notifications),
          body: Column(
            children: [
              _buildFilterChips(),
              Expanded(child: _buildNotificationList(context, filtered)),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Loading & error scaffolds
  // ---------------------------------------------------------------------------

  Widget _buildLoadingScaffold() {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text(
          'Notificaciones',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 20,
          ),
        ),
      ),
      body: const Center(
        child: CircularProgressIndicator(color: Color(0xFF6366F1)),
      ),
    );
  }

  Widget _buildErrorScaffold(String message) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text(
          'Notificaciones',
          style: TextStyle(fontFamily: 'Inter', fontWeight: FontWeight.w700, fontSize: 20),
        ),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off, color: Color(0xFF475569), size: 56),
            const SizedBox(height: 16),
            Text(
              message,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontFamily: 'Inter',
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => context.read<NotificationCubit>().load(),
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // App bar
  // ---------------------------------------------------------------------------

  AppBar _buildAppBar(
    BuildContext context,
    int unreadCount,
    List<NotificationEntity> notifications,
  ) {
    return AppBar(
      backgroundColor: const Color(0xFF0F172A),
      foregroundColor: Colors.white,
      title: Row(
        children: [
          const Text(
            'Notificaciones',
            style: TextStyle(
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
          if (unreadCount > 0) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$unreadCount',
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ],
      ),
      actions: [
        if (unreadCount > 0)
          TextButton(
            onPressed: () => context.read<NotificationCubit>().markAllRead(),
            child: const Text(
              'Leer todo',
              style: TextStyle(
                color: Color(0xFF6366F1),
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Filter chips
  // ---------------------------------------------------------------------------

  Widget _buildFilterChips() {
    final filters = [
      (null, 'Todas'),
      (NotificationType.reminder, 'Recordatorios'),
      (NotificationType.alert, 'Alertas'),
      (NotificationType.achievement, 'Logros'),
      (NotificationType.appointment, 'Citas'),
    ];

    return SizedBox(
      height: 56,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: filters.length,
        itemBuilder: (context, index) {
          final (type, label) = filters[index];
          final isActive = _activeFilter == type;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: isActive,
              label: Text(label),
              labelStyle: TextStyle(
                color: isActive ? Colors.white : const Color(0xFF64748B),
                fontFamily: 'Inter',
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                fontSize: 13,
              ),
              backgroundColor: const Color(0xFF1E293B),
              selectedColor: const Color(0xFF6366F1),
              checkmarkColor: Colors.white,
              side: BorderSide(
                color: isActive
                    ? const Color(0xFF6366F1)
                    : const Color(0xFF334155),
              ),
              onSelected: (_) => setState(() => _activeFilter = type),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Notification list
  // ---------------------------------------------------------------------------

  Widget _buildNotificationList(
      BuildContext context, List<NotificationEntity> items) {
    if (items.isEmpty) return _buildEmptyState();

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (ctx, index) =>
          _buildNotificationItem(ctx, items[index]),
    );
  }

  Widget _buildNotificationItem(
      BuildContext context, NotificationEntity notification) {
    final typeColor = Color(notification.type.colorValue);
    final dateFormat = DateFormat('d MMM, HH:mm', 'es');

    return Dismissible(
      key: Key(notification.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444).withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
      ),
      onDismissed: (_) =>
          context.read<NotificationCubit>().markRead(notification.id),
      child: GestureDetector(
        onTap: () => context.read<NotificationCubit>().markRead(notification.id),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: notification.isRead
                ? const Color(0xFF1E293B)
                : const Color(0xFF1E293B).withValues(alpha: 0.95),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: notification.isRead
                  ? Colors.transparent
                  : typeColor.withValues(alpha: 0.3),
              width: 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon container
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: typeColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  IconData(
                    notification.type.iconCode,
                    fontFamily: 'MaterialIcons',
                  ),
                  color: typeColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              color: Colors.white,
                              fontFamily: 'Inter',
                              fontWeight: notification.isRead
                                  ? FontWeight.w500
                                  : FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: typeColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: TextStyle(
                        color: notification.isRead
                            ? const Color(0xFF475569)
                            : const Color(0xFF94A3B8),
                        fontFamily: 'Inter',
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: typeColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            notification.type.label,
                            style: TextStyle(
                              color: typeColor,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          dateFormat.format(notification.receivedAt.toLocal()),
                          style: const TextStyle(
                            color: Color(0xFF334155),
                            fontFamily: 'Inter',
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final label = _activeFilter?.label ?? 'notificaciones';
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            color: Color(0xFF334155),
            size: 64,
          ),
          const SizedBox(height: 16),
          Text(
            'Sin $label',
            style: const TextStyle(
              color: Colors.white,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Las notificaciones nuevas apareceran aqui.',
            style: TextStyle(
              color: Color(0xFF475569),
              fontFamily: 'Inter',
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
