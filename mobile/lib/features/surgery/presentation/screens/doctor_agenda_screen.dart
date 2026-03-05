import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/surgery_entity.dart';
import '../cubit/surgery_cubit.dart';
import '../cubit/surgery_state.dart';

/// Doctor-facing surgical agenda using a monthly [TableCalendar].
///
/// - Calendar day markers are colour-coded by capacity usage.
/// - Selecting a day shows the surgery list for that day below the calendar.
/// - FAB navigates to [AppRoutes.doctorSurgerySchedule] with the selected
///   date pre-filled so the schedule form can default to that day.
class DoctorAgendaScreen extends StatefulWidget {
  const DoctorAgendaScreen({super.key});

  @override
  State<DoctorAgendaScreen> createState() => _DoctorAgendaScreenState();
}

class _DoctorAgendaScreenState extends State<DoctorAgendaScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _loadCurrentMonth();
  }

  void _loadCurrentMonth() {
    context
        .read<SurgeryCubit>()
        .loadAgendaForMonth(_focusedDay.year, _focusedDay.month);
  }

  // ---------------------------------------------------------------------------
  // Capacity colour helpers
  // ---------------------------------------------------------------------------

  /// Returns the marker colour for a day based on capacity usage ratio.
  ///
  /// Green  < 60% | Orange 60–90% | Red >= 90%
  Color _capacityColor(int used, int max) {
    if (max == 0) return AppTheme.textDisabled;
    final ratio = used / max;
    if (ratio < 0.6) return AppTheme.riskLow;
    if (ratio < 0.9) return AppTheme.riskMedium;
    return AppTheme.riskHigh;
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        title: const Text('Agenda Quirurgica'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: _loadCurrentMonth,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.primary,
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Agendar Cirugia',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
        onPressed: () => context.push(
          AppRoutes.doctorSurgerySchedule,
          extra: '',
        ),
      ),
      body: BlocBuilder<SurgeryCubit, SurgeryState>(
        builder: (context, state) {
          final isLoading = state is SurgeryLoading;
          final agendaState =
              state is SurgeryAgendaLoaded ? state : null;

          return Column(
            children: [
              _buildCalendar(agendaState),
              if (isLoading)
                const LinearProgressIndicator(
                  color: AppTheme.primary,
                  backgroundColor: AppTheme.surfaceVariant,
                ),
              const Divider(height: 1),
              Expanded(
                child: _buildSurgeryList(agendaState),
              ),
            ],
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Calendar widget
  // ---------------------------------------------------------------------------

  Widget _buildCalendar(SurgeryAgendaLoaded? agendaState) {
    return Card(
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(),
      child: TableCalendar<SurgeryEntity>(
        firstDay: DateTime(2024),
        lastDay: DateTime(2028),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        calendarFormat: _calendarFormat,
        startingDayOfWeek: StartingDayOfWeek.monday,
        eventLoader: (day) {
          if (agendaState == null) return [];
          return agendaState.forDay(day);
        },
        calendarBuilders: CalendarBuilders<SurgeryEntity>(
          // Custom marker builder to show capacity-coloured dots
          markerBuilder: (context, day, events) {
            if (events.isEmpty) return null;
            final used = events.length;
            // Max from capacityByDay or fall back to 5 (default)
            final key =
                DateTime(day.year, day.month, day.day);
            final max =
                agendaState?.capacityByDay[key] ?? 5;
            final dotColor = _capacityColor(used, max);
            return Positioned(
              bottom: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  used.clamp(0, 3),
                  (_) => Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1),
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        calendarStyle: const CalendarStyle(
          outsideDaysVisible: false,
          todayDecoration: BoxDecoration(
            color: AppTheme.primaryLight,
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: AppTheme.primary,
            shape: BoxShape.circle,
          ),
          markersMaxCount: 3,
          markerSize: 6,
        ),
        headerStyle: const HeaderStyle(
          formatButtonShowsNext: false,
          titleTextStyle: TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        onDaySelected: (selected, focused) {
          setState(() {
            _selectedDay = selected;
            _focusedDay = focused;
          });
        },
        onFormatChanged: (format) {
          setState(() => _calendarFormat = format);
        },
        onPageChanged: (focused) {
          setState(() {
            _focusedDay = focused;
            _selectedDay = null;
          });
          context
              .read<SurgeryCubit>()
              .loadAgendaForMonth(focused.year, focused.month);
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Surgery list for the selected day
  // ---------------------------------------------------------------------------

  Widget _buildSurgeryList(SurgeryAgendaLoaded? agendaState) {
    if (agendaState == null) {
      return const Center(
        child: Text(
          'Cargando agenda...',
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            color: AppTheme.textSecondary,
          ),
        ),
      );
    }

    final day = _selectedDay ?? DateTime.now();
    final surgeries = agendaState.forDay(day);

    if (surgeries.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.event_available,
                size: 48, color: AppTheme.textDisabled),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              _selectedDay != null
                  ? 'Sin cirugias el ${_selectedDay!.day}/${_selectedDay!.month}'
                  : 'Selecciona un dia para ver las cirugias',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      itemCount: surgeries.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppTheme.spaceSM),
      itemBuilder: (ctx, i) => _SurgeryCard(surgery: surgeries[i]),
    );
  }
}

// ---------------------------------------------------------------------------
// Surgery card for the agenda list
// ---------------------------------------------------------------------------

class _SurgeryCard extends StatelessWidget {
  final SurgeryEntity surgery;

  const _SurgeryCard({required this.surgery});

  Color get _statusColor {
    return switch (surgery.status) {
      SurgeryStatus.scheduled => AppTheme.primary,
      SurgeryStatus.inProgress => AppTheme.riskMedium,
      SurgeryStatus.completed => AppTheme.riskLow,
      SurgeryStatus.cancelled => AppTheme.riskHigh,
    };
  }

  String get _statusLabel {
    return switch (surgery.status) {
      SurgeryStatus.scheduled => 'Agendada',
      SurgeryStatus.inProgress => 'En curso',
      SurgeryStatus.completed => 'Completada',
      SurgeryStatus.cancelled => 'Cancelada',
    };
  }

  String get _typeLabel {
    return switch (surgery.type) {
      SurgeryType.primary => 'Primaria',
      SurgeryType.revision => 'Revision',
    };
  }

  @override
  Widget build(BuildContext context) {
    final h = surgery.scheduledAt.hour.toString().padLeft(2, '0');
    final m = surgery.scheduledAt.minute.toString().padLeft(2, '0');
    final time = '$h:$m';

    // Show last 8 chars of surgeon ID to avoid showing UUIDs verbatim
    final surgeonShort = surgery.surgeonId.length > 8
        ? '...${surgery.surgeonId.substring(surgery.surgeonId.length - 8)}'
        : surgery.surgeonId;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Row(
          children: [
            // Time column
            Column(
              children: [
                const Icon(Icons.schedule,
                    size: 16, color: AppTheme.primary),
                const SizedBox(height: 2),
                Text(
                  time,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(width: AppTheme.spaceMD),
            Container(
              width: 3,
              height: 60,
              decoration: BoxDecoration(
                color: _statusColor,
                borderRadius: AppTheme.borderRadiusSM,
              ),
            ),
            const SizedBox(width: AppTheme.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Cirugia ${_typeLabel}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      _StatusChip(
                          label: _statusLabel, color: _statusColor),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.person_outline,
                          size: 13, color: AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        'Cirujano: $surgeonShort',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (surgery.operatingRoomId != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.meeting_room_outlined,
                            size: 13, color: AppTheme.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          'Pabellon: ${surgery.operatingRoomId}',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceSM, vertical: 3),
      decoration: BoxDecoration(
        color: color.withAlpha(25),
        borderRadius: AppTheme.borderRadiusSM,
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}
