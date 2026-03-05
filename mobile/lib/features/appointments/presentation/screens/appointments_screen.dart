import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../domain/appointment_entity.dart';

/// Appointments calendar view using TableCalendar.
/// Colors events by appointment type.
class AppointmentsScreen extends StatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  State<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends State<AppointmentsScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  // Simulated appointments — replace with BLoC
  static final _appointments = [
    AppointmentEntity(
      id: '1',
      patientId: 'p1',
      doctorId: 'd1',
      scheduledAt: DateTime(2026, 2, 25, 10, 0),
      appointmentType: 'consultation',
      status: AppointmentEntityStatus.confirmed,
      updatedAt: DateTime.now(),
    ),
    AppointmentEntity(
      id: '2',
      patientId: 'p1',
      doctorId: 'd1',
      scheduledAt: DateTime(2026, 3, 10, 14, 30),
      appointmentType: 'nutrition',
      status: AppointmentEntityStatus.scheduled,
      updatedAt: DateTime.now(),
    ),
    AppointmentEntity(
      id: '3',
      patientId: 'p1',
      doctorId: 'd2',
      scheduledAt: DateTime(2026, 3, 18, 9, 0),
      appointmentType: 'psychology',
      status: AppointmentEntityStatus.scheduled,
      updatedAt: DateTime.now(),
    ),
  ];

  Map<DateTime, List<AppointmentEntity>> get _eventsByDay {
    final map = <DateTime, List<AppointmentEntity>>{};
    for (final a in _appointments) {
      final key = DateTime(
          a.scheduledAt.year, a.scheduledAt.month, a.scheduledAt.day);
      map.putIfAbsent(key, () => []).add(a);
    }
    return map;
  }

  List<AppointmentEntity> _getEventsForDay(DateTime day) {
    final key = DateTime(day.year, day.month, day.day);
    return _eventsByDay[key] ?? [];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: WithOfflineBanner(
        child: Column(
          children: [
            _buildCalendar(),
            const Divider(height: 1),
            Expanded(
              child: _buildEventList(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddAppointmentSheet(context),
        backgroundColor: AppTheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildCalendar() {
    return Card(
      margin: EdgeInsets.zero,
      shape: const RoundedRectangleBorder(),
      child: TableCalendar<AppointmentEntity>(
        firstDay: DateTime(2024),
        lastDay: DateTime(2027),
        focusedDay: _focusedDay,
        selectedDayPredicate: (day) =>
            isSameDay(_selectedDay, day),
        calendarFormat: _calendarFormat,
        eventLoader: _getEventsForDay,
        startingDayOfWeek: StartingDayOfWeek.monday,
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
          markerDecoration: BoxDecoration(
            color: AppTheme.secondary,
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
          setState(() => _focusedDay = focused);
        },
      ),
    );
  }

  Widget _buildEventList() {
    final events = _selectedDay != null
        ? _getEventsForDay(_selectedDay!)
        : _getUpcomingAppointments();

    if (events.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.event_available,
                size: 48, color: AppTheme.textDisabled),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              _selectedDay != null
                  ? 'Sin citas este dia'
                  : 'No hay proximas citas',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.textSecondary,
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      itemCount: events.length,
      separatorBuilder: (_, __) =>
          const SizedBox(height: AppTheme.spaceSM),
      itemBuilder: (_, i) => _AppointmentCard(appointment: events[i]),
    );
  }

  List<AppointmentEntity> _getUpcomingAppointments() {
    final now = DateTime.now();
    return _appointments
        .where((a) => a.scheduledAt.isAfter(now))
        .toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
  }

  void _showAddAppointmentSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _AddAppointmentSheet(),
    );
  }
}

class _AppointmentCard extends StatelessWidget {
  final AppointmentEntity appointment;

  const _AppointmentCard({required this.appointment});

  Color get _typeColor {
    switch (appointment.appointmentType) {
      case 'consultation':
        return AppTheme.primary;
      case 'nutrition':
        return AppTheme.riskLow;
      case 'psychology':
        return const Color(0xFF7B1FA2);
      case 'laboratory':
        return AppTheme.secondary;
      default:
        return AppTheme.textSecondary;
    }
  }

  String get _typeLabel {
    switch (appointment.appointmentType) {
      case 'consultation':
        return 'Consulta Medica';
      case 'nutrition':
        return 'Nutricion';
      case 'psychology':
        return 'Psicologia';
      case 'laboratory':
        return 'Laboratorio';
      default:
        return appointment.appointmentType;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 60,
              decoration: BoxDecoration(
                color: _typeColor,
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
                      Text(
                        _typeLabel,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      _StatusBadge(
                          status: appointment.status),
                    ],
                  ),
                  const SizedBox(height: AppTheme.spaceXS),
                  Row(
                    children: [
                      const Icon(Icons.access_time,
                          size: 14,
                          color: AppTheme.textSecondary),
                      const SizedBox(width: 4),
                      Text(
                        '${_formatTime(appointment.scheduledAt)} - '
                        '${_formatTime(appointment.endTime)}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                    ],
                  ),
                  if (appointment.locationOrLink != null) ...[
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.location_on_outlined,
                            size: 14,
                            color: AppTheme.textSecondary),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            appointment.locationOrLink!,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall,
                            overflow: TextOverflow.ellipsis,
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

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _StatusBadge extends StatelessWidget {
  final AppointmentEntityStatus status;

  const _StatusBadge({required this.status});

  Color get _color {
    switch (status) {
      case AppointmentEntityStatus.confirmed:
        return AppTheme.riskLow;
      case AppointmentEntityStatus.cancelled:
        return AppTheme.riskHigh;
      case AppointmentEntityStatus.completed:
        return AppTheme.primary;
      case AppointmentEntityStatus.noShow:
        return AppTheme.riskMedium;
      case AppointmentEntityStatus.scheduled:
        return AppTheme.secondary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceSM, vertical: 2),
      decoration: BoxDecoration(
        color: _color.withAlpha(25),
        borderRadius: AppTheme.borderRadiusSM,
        border: Border.all(color: _color.withAlpha(80)),
      ),
      child: Text(
        AppointmentEntity(
          id: '',
          patientId: '',
          doctorId: '',
          scheduledAt: DateTime.now(),
          appointmentType: '',
          status: status,
          updatedAt: DateTime.now(),
        ).statusLabel,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: _color,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Appointment type constants shared across widgets
// ---------------------------------------------------------------------------

const _appointmentTypes = [
  (value: 'consultation', label: 'Consulta Médica',  icon: Icons.medical_services_outlined),
  (value: 'nutrition',    label: 'Nutrición',         icon: Icons.restaurant_menu_outlined),
  (value: 'psychology',   label: 'Psicología',        icon: Icons.psychology_outlined),
  (value: 'laboratory',   label: 'Laboratorio',       icon: Icons.biotech_outlined),
];

// ---------------------------------------------------------------------------
// Add appointment bottom sheet
// ---------------------------------------------------------------------------

class _AddAppointmentSheet extends StatefulWidget {
  const _AddAppointmentSheet();

  @override
  State<_AddAppointmentSheet> createState() => _AddAppointmentSheetState();
}

class _AddAppointmentSheetState extends State<_AddAppointmentSheet> {
  // Default to the first type so the field is never empty
  String _selectedType = _appointmentTypes.first.value;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLG)),
      ),
      padding: EdgeInsets.only(
        left: AppTheme.spaceMD,
        right: AppTheme.spaceMD,
        top: AppTheme.spaceMD,
        bottom:
            MediaQuery.of(context).viewInsets.bottom +
                AppTheme.spaceMD,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: const BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: AppTheme.borderRadiusSM,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          Text('Nueva Cita',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTheme.spaceMD),

          // ── Tipo de cita — DropdownButtonFormField ──────────────────────
          DropdownButtonFormField<String>(
            initialValue: _selectedType,
            decoration: const InputDecoration(
              labelText: 'Tipo de cita',
              prefixIcon: Icon(Icons.event_note_outlined),
              border: OutlineInputBorder(),
            ),
            items: _appointmentTypes
                .map(
                  (t) => DropdownMenuItem<String>(
                    value: t.value,
                    child: Row(
                      children: [
                        Icon(t.icon,
                            size: 18,
                            color: AppTheme.textSecondary),
                        const SizedBox(width: AppTheme.spaceSM),
                        Text(t.label),
                      ],
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _selectedType = value);
            },
          ),

          const SizedBox(height: AppTheme.spaceMD),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Solicitar Cita'),
            ),
          ),
        ],
      ),
    );
  }
}
