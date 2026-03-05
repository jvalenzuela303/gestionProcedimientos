import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../clinical/domain/clinical_record_entity.dart';
import '../../../clinical/presentation/screens/clinical_record_screen.dart';

/// Doctor's view of a patient: clinical summary, history, upcoming appointments,
/// and adherence abandon risk score.
class PatientDetailScreen extends StatelessWidget {
  final String patientId;

  const PatientDetailScreen({super.key, required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Detalle del Paciente'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {},
            tooltip: 'Editar paciente',
          ),
          PopupMenuButton(
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'clinical',
                child: Text('Ver historia clinica'),
              ),
              const PopupMenuItem(
                value: 'contact',
                child: Text('Contactar paciente'),
              ),
            ],
            onSelected: (value) {
              if (value == 'clinical') {
                context.push(
                  '/doctor/patients/$patientId/clinical',
                );
              }
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        children: [
          _PatientHeader(patientId: patientId),
          const SizedBox(height: AppTheme.spaceMD),
          _AbandonRiskCard(),
          const SizedBox(height: AppTheme.spaceMD),
          _ClinicalSummary(),
          const SizedBox(height: AppTheme.spaceMD),
          _UpcomingAppointments(patientId: patientId),
          const SizedBox(height: AppTheme.spaceMD),
          _QuickActions(patientId: patientId),
          const SizedBox(height: AppTheme.spaceLG),
        ],
      ),
    );
  }
}

class _PatientHeader extends StatelessWidget {
  final String patientId;

  const _PatientHeader({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 32,
                  backgroundColor: AppTheme.primaryContainer,
                  child: const Icon(Icons.person,
                      size: 32, color: AppTheme.primaryDark),
                ),
                const SizedBox(width: AppTheme.spaceMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Carlos Mendoza',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTheme.spaceSM,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              AppTheme.riskHigh.withAlpha(20),
                          borderRadius:
                              AppTheme.borderRadiusSM,
                          border: Border.all(
                              color: AppTheme.riskHigh
                                  .withAlpha(80)),
                        ),
                        child: const Text(
                          'Post-operatorio',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppTheme.riskHigh,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: AppTheme.spaceLG),
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceAround,
              children: const [
                _DataPoint(label: 'Edad', value: '42 años'),
                _DataPoint(label: 'Peso', value: '88 kg'),
                _DataPoint(label: 'IMC', value: '29.5'),
                _DataPoint(label: 'Racha', value: '2 dias'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DataPoint extends StatelessWidget {
  final String label;
  final String value;

  const _DataPoint({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.primary,
          ),
        ),
        Text(label,
            style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Abandon risk score
// ---------------------------------------------------------------------------

class _AbandonRiskCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const score = 78; // 0-100, higher = higher risk
    final color = score >= 70
        ? AppTheme.riskHigh
        : score >= 40
            ? AppTheme.riskMedium
            : AppTheme.riskLow;
    final label = score >= 70
        ? 'Riesgo Alto de Abandono'
        : score >= 40
            ? 'Riesgo Moderado'
            : 'Riesgo Bajo';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.analytics_outlined,
                    color: color, size: 20),
                const SizedBox(width: AppTheme.spaceXS),
                Text(
                  'Score de Riesgo (ML)',
                  style:
                      Theme.of(context).textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceMD),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                      const SizedBox(
                          height: AppTheme.spaceSM),
                      ClipRRect(
                        borderRadius:
                            AppTheme.borderRadiusSM,
                        child: LinearProgressIndicator(
                          value: score / 100,
                          minHeight: 10,
                          backgroundColor:
                              AppTheme.surfaceVariant,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(
                                  color),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Factores: sin check-in 5 dias, '
                        'peso sin registrar, cita pendiente',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppTheme.spaceMD),
                Text(
                  '$score',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Clinical summary
// ---------------------------------------------------------------------------

class _ClinicalSummary extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resumen Clinico',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppTheme.spaceMD),
            const _SummaryRow(
                label: 'Cirugia', value: 'Manga Gastrica - 15 Nov 2025'),
            const _SummaryRow(
                label: 'Comorbilidades',
                value: 'DM2, HTA, SAHOS'),
            const _SummaryRow(
                label: 'Medico asignado',
                value: 'Dr. Alejandro Garcia'),
            const _SummaryRow(
                label: 'Ultimo check-in',
                value: 'Hace 5 dias'),
            const _SummaryRow(
                label: 'Puntos gamificacion',
                value: '180 pts - Comprometido'),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          vertical: AppTheme.spaceXS),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Upcoming appointments
// ---------------------------------------------------------------------------

class _UpcomingAppointments extends StatelessWidget {
  final String patientId;

  const _UpcomingAppointments({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                Text('Proximas Citas',
                    style: Theme.of(context)
                        .textTheme
                        .titleSmall),
                TextButton(
                  onPressed: () =>
                      context.go(AppRoutes.doctorSchedule),
                  child: const Text('Ver agenda'),
                ),
              ],
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color:
                      AppTheme.primaryContainer,
                  borderRadius: AppTheme.borderRadiusSM,
                ),
                child: const Icon(Icons.event,
                    color: AppTheme.primaryDark,
                    size: 20),
              ),
              title: const Text('Consulta de seguimiento'),
              subtitle:
                  const Text('25 Feb 2026 • 10:00 AM'),
              trailing: TextButton(
                onPressed: () {},
                child: const Text('Detalle'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quick actions
// ---------------------------------------------------------------------------

class _QuickActions extends StatelessWidget {
  final String patientId;

  const _QuickActions({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppButton(
          label: 'Ver Historia Clinica',
          onPressed: () => context.push(
              '/doctor/patients/$patientId/clinical'),
          variant: AppButtonVariant.primary,
          leadingIcon: Icons.folder_open_outlined,
        ),
        const SizedBox(height: AppTheme.spaceSM),
        AppButton(
          label: 'Agregar Nota Clinica',
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => AddClinicalRecordSheet(
              patientId: patientId,
              initialType: ClinicalRecordType.note,
            ),
          ),
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.note_add_outlined,
        ),
        const SizedBox(height: AppTheme.spaceSM),
        AppButton(
          label: 'Programar Cita',
          onPressed: () =>
              context.go(AppRoutes.doctorSchedule),
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.calendar_today_outlined,
        ),
        const SizedBox(height: AppTheme.spaceSM),
        AppButton(
          label: 'Preparacion Pre-operatoria',
          onPressed: () => context.push(
            '/doctor/patients/$patientId/pre-op-workup',
          ),
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.checklist_rounded,
        ),
        const SizedBox(height: AppTheme.spaceSM),
        AppButton(
          label: 'Programar Cirugia',
          onPressed: () => context.push(
            AppRoutes.doctorSurgerySchedule,
            extra: patientId,
          ),
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.event_available_outlined,
        ),
        const SizedBox(height: AppTheme.spaceSM),
        AppButton(
          label: 'Resumen Clinico IA',
          onPressed: () => context.push(
            '/doctor/patients/$patientId/clinical-summary',
          ),
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.psychology_outlined,
        ),
        const SizedBox(height: AppTheme.spaceSM),
        AppButton(
          label: 'Riesgo de Abandono',
          onPressed: () => context.push(
            '/doctor/patients/$patientId/dropout-risk',
          ),
          variant: AppButtonVariant.secondary,
          leadingIcon: Icons.person_off_outlined,
        ),
      ],
    );
  }
}
