import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../domain/surgery_entity.dart';
import '../cubit/surgery_cubit.dart';
import '../cubit/surgery_state.dart';

/// Doctor-facing screen for scheduling a new surgery for a patient.
///
/// Receives [patientId] as a constructor parameter (passed via GoRouter extra).
/// Calls [SurgeryCubit.scheduleSurgery] on form submission.
class SurgeryScheduleScreen extends StatefulWidget {
  final String patientId;

  const SurgeryScheduleScreen({super.key, required this.patientId});

  @override
  State<SurgeryScheduleScreen> createState() =>
      _SurgeryScheduleScreenState();
}

class _SurgeryScheduleScreenState extends State<SurgeryScheduleScreen> {
  final _formKey = GlobalKey<FormState>();
  final _operatingRoomController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  SurgeryType _selectedType = SurgeryType.primary;

  @override
  void dispose() {
    _operatingRoomController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  String _formatDate() {
    if (_selectedDate == null) return 'Seleccionar fecha';
    final d = _selectedDate!;
    return '${d.day.toString().padLeft(2, '0')}/'
        '${d.month.toString().padLeft(2, '0')}/'
        '${d.year}';
  }

  String _formatTime() {
    if (_selectedTime == null) return 'Seleccionar hora';
    final t = _selectedTime!;
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  DateTime? _buildScheduledAt() {
    if (_selectedDate == null || _selectedTime == null) return null;
    return DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final scheduledAt = _buildScheduledAt();
    if (scheduledAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Por favor selecciona fecha y hora.'),
          backgroundColor: AppTheme.warning,
        ),
      );
      return;
    }

    final authState = context.read<AuthBloc>().state;
    final doctorId = authState is Authenticated ? authState.user.id : '';

    context.read<SurgeryCubit>().scheduleSurgery(
          patientId: widget.patientId,
          doctorId: doctorId,
          scheduledAt: scheduledAt,
          type: _selectedType,
          operatingRoomId: _operatingRoomController.text.trim().isEmpty
              ? null
              : _operatingRoomController.text.trim(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SurgeryCubit, SurgeryState>(
      listener: (context, state) {
        if (state is SurgeryScheduleSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Cirugia agendada para '
                '${state.surgery.scheduledAt.day}/'
                '${state.surgery.scheduledAt.month}/'
                '${state.surgery.scheduledAt.year}',
              ),
              backgroundColor: AppTheme.riskLow,
            ),
          );
          Navigator.of(context).pop();
        } else if (state is SurgeryError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.error,
            ),
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          backgroundColor: AppTheme.surface,
          title: const Text('Agendar Cirugia'),
        ),
        body: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            children: [
              // Patient ID (read-only)
              Card(
                child: ListTile(
                  leading: const Icon(Icons.person_outlined,
                      color: AppTheme.primary),
                  title: const Text(
                    'Paciente',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  subtitle: Text(
                    widget.patientId,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spaceMD),

              // Date picker
              Card(
                child: ListTile(
                  onTap: _pickDate,
                  leading: const Icon(Icons.calendar_today,
                      color: AppTheme.primary),
                  title: const Text(
                    'Fecha de cirugia',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  subtitle: Text(
                    _formatDate(),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _selectedDate != null
                          ? AppTheme.textPrimary
                          : AppTheme.textDisabled,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppTheme.textSecondary),
                ),
              ),
              const SizedBox(height: AppTheme.spaceSM),

              // Time picker
              Card(
                child: ListTile(
                  onTap: _pickTime,
                  leading: const Icon(Icons.access_time,
                      color: AppTheme.primary),
                  title: const Text(
                    'Hora de inicio',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  subtitle: Text(
                    _formatTime(),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: _selectedTime != null
                          ? AppTheme.textPrimary
                          : AppTheme.textDisabled,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right,
                      color: AppTheme.textSecondary),
                ),
              ),
              const SizedBox(height: AppTheme.spaceMD),

              // Surgery type dropdown
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceMD,
                    vertical: AppTheme.spaceSM,
                  ),
                  child: DropdownButtonFormField<SurgeryType>(
                    value: _selectedType,
                    decoration: const InputDecoration(
                      labelText: 'Tipo de cirugia',
                      border: InputBorder.none,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: SurgeryType.primary,
                        child: Text('Primaria'),
                      ),
                      DropdownMenuItem(
                        value: SurgeryType.revision,
                        child: Text('Revision'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _selectedType = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spaceMD),

              // Operating room (optional)
              Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceMD,
                    vertical: AppTheme.spaceSM,
                  ),
                  child: TextFormField(
                    controller: _operatingRoomController,
                    decoration: const InputDecoration(
                      labelText: 'ID de Pabellon (opcional)',
                      border: InputBorder.none,
                      prefixIcon: Icon(Icons.meeting_room_outlined),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spaceLG),

              // Submit button
              BlocBuilder<SurgeryCubit, SurgeryState>(
                builder: (context, state) {
                  final isLoading = state is SurgeryScheduling;
                  return SizedBox(
                    height: 52,
                    child: FilledButton(
                      onPressed: isLoading ? null : _submit,
                      child: isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Agendar Cirugia',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppTheme.spaceMD),
            ],
          ),
        ),
      ),
    );
  }
}
