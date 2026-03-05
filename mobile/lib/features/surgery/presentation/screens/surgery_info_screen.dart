import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../../shared/widgets/shimmer_card.dart';
import '../../domain/surgery_entity.dart';
import '../cubit/surgery_cubit.dart';
import '../cubit/surgery_state.dart';

/// Patient-facing screen that shows the next scheduled surgery or surgery
/// history. The screen is read-only for patients; scheduling is done by
/// doctors via [SurgeryScheduleScreen].
class SurgeryInfoScreen extends StatefulWidget {
  final String patientId;

  const SurgeryInfoScreen({super.key, required this.patientId});

  @override
  State<SurgeryInfoScreen> createState() => _SurgeryInfoScreenState();
}

class _SurgeryInfoScreenState extends State<SurgeryInfoScreen> {
  @override
  void initState() {
    super.initState();
    context.read<SurgeryCubit>().loadPatientSurgeries(widget.patientId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: WithOfflineBanner(
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              backgroundColor: AppTheme.surface,
              title: const Text('Mi Cirugia'),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppTheme.spaceMD),
              sliver: BlocBuilder<SurgeryCubit, SurgeryState>(
                builder: (context, state) {
                  if (state is SurgeryLoading) {
                    return SliverToBoxAdapter(
                      child: Column(
                        children: [
                          const ShimmerCard(height: 180),
                          const SizedBox(height: AppTheme.spaceMD),
                          const ShimmerCard(height: 220),
                        ],
                      ),
                    );
                  }

                  if (state is SurgeryEmpty) {
                    return SliverToBoxAdapter(child: _EmptyState());
                  }

                  if (state is SurgeryLoaded) {
                    final next = state.nextSurgery;
                    if (next != null) {
                      return SliverList(
                        delegate: SliverChildListDelegate([
                          _SurgeryHeroCard(surgery: next),
                          const SizedBox(height: AppTheme.spaceMD),
                          const _PreOpInstructions(),
                          const SizedBox(height: AppTheme.spaceMD),
                          _SurgeonCard(surgery: next),
                          const SizedBox(height: AppTheme.spaceLG),
                        ]),
                      );
                    }
                    // All surgeries are completed or cancelled — show history
                    return SliverList(
                      delegate: SliverChildListDelegate([
                        _SurgeryHistoryList(surgeries: state.surgeries),
                        const SizedBox(height: AppTheme.spaceLG),
                      ]),
                    );
                  }

                  if (state is SurgeryError) {
                    return SliverToBoxAdapter(
                      child: _ErrorCard(
                        message: state.message,
                        onRetry: () => context
                            .read<SurgeryCubit>()
                            .loadPatientSurgeries(widget.patientId),
                      ),
                    );
                  }

                  return const SliverToBoxAdapter(child: SizedBox.shrink());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty state
// ---------------------------------------------------------------------------

class _EmptyState extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.local_hospital_outlined,
              size: 72,
              color: AppTheme.textDisabled,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            Text(
              'Sin cirugia agendada',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(color: AppTheme.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              'Tu medico coordinara la fecha una vez que completes '
              'la preparacion preoperatoria.',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Hero card: next surgery
// ---------------------------------------------------------------------------

class _SurgeryHeroCard extends StatelessWidget {
  final SurgeryEntity surgery;

  const _SurgeryHeroCard({required this.surgery});

  @override
  Widget build(BuildContext context) {
    final days = surgery.daysUntilSurgery;
    final daysLabel = days == 0
        ? 'Hoy'
        : days == 1
            ? 'Mañana'
            : days > 0
                ? 'Faltan $days dias'
                : 'Hace ${days.abs()} dias';

    final dateFormatted = DateFormat("dd 'de' MMMM, yyyy", 'es')
        .format(surgery.scheduledAt);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1A237E), Color(0xFF6A1B9A)],
        ),
        borderRadius: AppTheme.borderRadiusMD,
      ),
      padding: const EdgeInsets.all(AppTheme.spaceLG),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.event, color: Colors.white70, size: 18),
              const SizedBox(width: AppTheme.spaceXS),
              Text(
                'Proxima cirugia',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: Colors.white.withAlpha(180),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spaceSM),
          Text(
            dateFormatted,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppTheme.spaceSM),
          Text(
            surgery.typeLabel,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              color: Colors.white.withAlpha(210),
            ),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          Row(
            children: [
              _StatusChip(
                label: 'Agendada',
                color: AppTheme.riskLow,
              ),
              const SizedBox(width: AppTheme.spaceSM),
              _StatusChip(
                label: daysLabel,
                color: const Color(0xFF0288D1),
              ),
            ],
          ),
        ],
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
        horizontal: AppTheme.spaceSM,
        vertical: AppTheme.spaceXS,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(50),
        borderRadius: AppTheme.borderRadiusSM,
        border: Border.all(color: color.withAlpha(120)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Pre-op instructions card
// ---------------------------------------------------------------------------

class _PreOpInstructions extends StatelessWidget {
  const _PreOpInstructions();

  static const List<String> _instructions = [
    'No comer ni beber 12 horas antes de la cirugia',
    'Suspender anticoagulantes segun indicacion medica',
    'Llegar acompañado por un familiar o persona de confianza',
    'Traer todos los examenes y resultados recientes',
    'No usar esmalte de uñas ni maquillaje el dia de la cirugia',
  ];

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Instrucciones pre-operatorias',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            ..._instructions.map(
              (instruction) => Padding(
                padding:
                    const EdgeInsets.only(bottom: AppTheme.spaceSM),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      color: AppTheme.riskLow,
                      size: 20,
                    ),
                    const SizedBox(width: AppTheme.spaceSM),
                    Expanded(
                      child: Text(
                        instruction,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          color: AppTheme.textPrimary,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surgeon info card
// ---------------------------------------------------------------------------

class _SurgeonCard extends StatelessWidget {
  final SurgeryEntity surgery;

  const _SurgeonCard({required this.surgery});

  @override
  Widget build(BuildContext context) {
    // Show a shortened surgeon ID for display — take first 8 chars max
    final shortId = surgery.surgeonId.length > 8
        ? surgery.surgeonId.substring(0, 8)
        : surgery.surgeonId;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(AppTheme.spaceMD),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.primaryContainer,
            borderRadius: AppTheme.borderRadiusSM,
          ),
          child: const Icon(
            Icons.medical_services_outlined,
            color: AppTheme.primaryDark,
          ),
        ),
        title: const Text(
          'Medico Cirujano',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          'ID del cirujano: $shortId...',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Surgery history list (when no scheduled surgery)
// ---------------------------------------------------------------------------

class _SurgeryHistoryList extends StatelessWidget {
  final List<SurgeryEntity> surgeries;

  const _SurgeryHistoryList({required this.surgeries});

  Color _statusColor(SurgeryStatus status) {
    return switch (status) {
      SurgeryStatus.completed => AppTheme.riskLow,
      SurgeryStatus.cancelled => AppTheme.riskHigh,
      SurgeryStatus.inProgress => AppTheme.secondary,
      SurgeryStatus.scheduled => AppTheme.primary,
    };
  }

  String _statusLabel(SurgeryStatus status) {
    return switch (status) {
      SurgeryStatus.completed => 'Completada',
      SurgeryStatus.cancelled => 'Cancelada',
      SurgeryStatus.inProgress => 'En curso',
      SurgeryStatus.scheduled => 'Agendada',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Historial de Cirugias',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            ...surgeries.map(
              (s) => ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(
                  Icons.local_hospital,
                  color: _statusColor(s.status),
                ),
                title: Text(
                  s.typeLabel,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  DateFormat('dd/MM/yyyy').format(s.scheduledAt),
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceSM,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor(s.status).withAlpha(25),
                    borderRadius: AppTheme.borderRadiusSM,
                  ),
                  child: Text(
                    _statusLabel(s.status),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: _statusColor(s.status),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Error card
// ---------------------------------------------------------------------------

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.error_outline, color: AppTheme.error),
                const SizedBox(width: AppTheme.spaceSM),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceMD),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
                onPressed: onRetry,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
