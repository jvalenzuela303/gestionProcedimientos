import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../../shared/widgets/shimmer_card.dart';
import '../../domain/followup_entity.dart';
import '../bloc/followup_bloc.dart';

/// Patient follow-up dashboard: milestone timeline, weight chart,
/// symptom reporter, complication alerts.
class FollowupDashboardScreen extends StatelessWidget {
  const FollowupDashboardScreen({super.key});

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
              title: const Text('Seguimiento'),
              actions: [
                IconButton(
                  icon: const Icon(Icons.add_circle_outline),
                  onPressed: () =>
                      _showSymptomSheet(context),
                  tooltip: 'Reportar sintoma',
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppTheme.spaceMD),
              sliver: BlocBuilder<FollowupBloc, FollowupState>(
                builder: (context, state) {
                  if (state is FollowupLoading) {
                    return const SliverToBoxAdapter(
                      child: ShimmerDashboard(),
                    );
                  }
                  if (state is FollowupError) {
                    return SliverToBoxAdapter(
                      child: _ErrorCard(
                          message: state.failure.message),
                    );
                  }
                  if (state is FollowupLoaded) {
                    return SliverList(
                      delegate: SliverChildListDelegate([
                        _ComplicationAlert(
                            milestones: state.milestones),
                        const SizedBox(height: AppTheme.spaceMD),
                        _MilestoneTimeline(
                            milestones: state.milestones),
                        const SizedBox(height: AppTheme.spaceMD),
                        _WeightChart(
                            milestones: state.milestones),
                        const SizedBox(height: AppTheme.spaceLG),
                      ]),
                    );
                  }
                  return const SliverToBoxAdapter(
                      child: SizedBox.shrink());
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showSymptomSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<FollowupBloc>(),
        child: const _SymptomReportSheet(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Complication Alert
// ---------------------------------------------------------------------------

class _ComplicationAlert extends StatelessWidget {
  final List<FollowupMilestoneEntity> milestones;

  const _ComplicationAlert({required this.milestones});

  @override
  Widget build(BuildContext context) {
    final overdue = milestones.where((m) => m.isOverdue).toList();
    if (overdue.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      decoration: BoxDecoration(
        color: AppTheme.riskHigh.withAlpha(15),
        borderRadius: AppTheme.borderRadiusMD,
        border: Border.all(
            color: AppTheme.riskHigh.withAlpha(80)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppTheme.riskHigh, size: 22),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Text(
              'Tienes ${overdue.length} hito(s) pendiente(s) vencido(s). '
              'Por favor contacta a tu médico.',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: AppTheme.riskHigh,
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
// Milestone Timeline
// ---------------------------------------------------------------------------

class _MilestoneTimeline extends StatelessWidget {
  final List<FollowupMilestoneEntity> milestones;

  const _MilestoneTimeline({required this.milestones});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hitos de Seguimiento',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            if (milestones.isEmpty)
              Center(
                child: Column(
                  children: [
                    const Icon(Icons.timeline,
                        size: 40, color: AppTheme.textDisabled),
                    const SizedBox(height: AppTheme.spaceSM),
                    Text(
                      'Los hitos aparecerán después de tu cirugía.',
                      style: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(color: AppTheme.textSecondary),
                    ),
                  ],
                ),
              )
            else
              ...milestones.map((m) => _MilestoneTile(
                    milestone: m,
                    onTap: () => context.push(
                      '/patient/followup/milestone/${m.id}',
                    ),
                  )),
          ],
        ),
      ),
    );
  }
}

class _MilestoneTile extends StatelessWidget {
  final FollowupMilestoneEntity milestone;
  final VoidCallback onTap;

  const _MilestoneTile({
    required this.milestone,
    required this.onTap,
  });

  Color get _statusColor {
    switch (milestone.status) {
      case MilestoneStatus.completed:
        return AppTheme.riskLow;
      case MilestoneStatus.inProgress:
        return AppTheme.secondary;
      case MilestoneStatus.overdue:
        return AppTheme.riskHigh;
      case MilestoneStatus.pending:
        return AppTheme.textDisabled;
    }
  }

  IconData get _statusIcon {
    switch (milestone.status) {
      case MilestoneStatus.completed:
        return Icons.check_circle;
      case MilestoneStatus.inProgress:
        return Icons.pending;
      case MilestoneStatus.overdue:
        return Icons.error;
      case MilestoneStatus.pending:
        return Icons.radio_button_unchecked;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          vertical: AppTheme.spaceXS),
      child: InkWell(
        onTap: onTap,
        borderRadius: AppTheme.borderRadiusSM,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceSM),
          child: Row(
            children: [
              Icon(_statusIcon,
                  color: _statusColor, size: 24),
              const SizedBox(width: AppTheme.spaceSM),
              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      milestone.label,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (milestone.checklist.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value:
                            milestone.checklistProgress,
                        backgroundColor:
                            AppTheme.surfaceVariant,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(
                                _statusColor),
                        minHeight: 4,
                        borderRadius:
                            AppTheme.borderRadiusSM,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${milestone.completedChecklistCount}/'
                        '${milestone.checklist.length} tareas',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
              Text(
                '${milestone.dueDate.day}/${milestone.dueDate.month}',
                style: Theme.of(context)
                    .textTheme
                    .bodySmall,
              ),
              const Icon(Icons.chevron_right,
                  color: AppTheme.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Weight Chart
// ---------------------------------------------------------------------------

class _WeightChart extends StatelessWidget {
  final List<FollowupMilestoneEntity> milestones;

  const _WeightChart({required this.milestones});

  @override
  Widget build(BuildContext context) {
    final weightData = milestones
        .where((m) => m.weightAtMilestone != null)
        .toList()
      ..sort((a, b) => a.monthNumber.compareTo(b.monthNumber));

    if (weightData.isEmpty) return const SizedBox.shrink();

    final spots = weightData
        .asMap()
        .entries
        .map((e) => FlSpot(
              e.key.toDouble(),
              e.value.weightAtMilestone!,
            ))
        .toList();

    final minY =
        (spots.map((s) => s.y).reduce((a, b) => a < b ? a : b) - 5)
            .clamp(0.0, double.infinity);
    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b) + 5;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Evolucion de Peso',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  minY: minY,
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: AppTheme.surfaceVariant,
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 ||
                              i >= weightData.length) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            weightData[i].label,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 10,
                              color: AppTheme.textSecondary,
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) => Text(
                          '${v.toInt()} kg',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        reservedSize: 44,
                      ),
                    ),
                    topTitles: const AxisTitles(
                        sideTitles:
                            SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles:
                            SideTitles(showTitles: false)),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: AppTheme.secondary,
                      barWidth: 3,
                      dotData: FlDotData(
                        getDotPainter: (_, __, ___, ____) =>
                            FlDotCirclePainter(
                          radius: 5,
                          color: AppTheme.secondary,
                          strokeWidth: 2,
                          strokeColor: Colors.white,
                        ),
                      ),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.secondary.withAlpha(25),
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
// Symptom report bottom sheet
// ---------------------------------------------------------------------------

class _SymptomReportSheet extends StatefulWidget {
  const _SymptomReportSheet();

  @override
  State<_SymptomReportSheet> createState() =>
      _SymptomReportSheetState();
}

class _SymptomReportSheetState
    extends State<_SymptomReportSheet> {
  String _selectedSymptom = 'Nauseas';
  int _severity = 3;
  final _notesController = TextEditingController();

  static const _symptoms = [
    'Nauseas', 'Vomitos', 'Dolor abdominal',
    'Fatiga', 'Mareos', 'Reflujo',
    'Dificultad para tragar', 'Estreñimiento', 'Otro',
  ];

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.surfaceVariant,
                borderRadius: AppTheme.borderRadiusSM,
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          Text('Reportar Sintoma',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppTheme.spaceMD),
          DropdownButtonFormField<String>(
            value: _selectedSymptom,
            decoration:
                const InputDecoration(labelText: 'Sintoma'),
            items: _symptoms
                .map((s) =>
                    DropdownMenuItem(value: s, child: Text(s)))
                .toList(),
            onChanged: (v) {
              if (v != null)
                setState(() => _selectedSymptom = v);
            },
          ),
          const SizedBox(height: AppTheme.spaceMD),
          Text(
            'Intensidad: $_severity/10',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          Slider(
            value: _severity.toDouble(),
            min: 1,
            max: 10,
            divisions: 9,
            label: _severity.toString(),
            activeColor: _severity <= 4
                ? AppTheme.riskLow
                : _severity <= 7
                    ? AppTheme.riskMedium
                    : AppTheme.riskHigh,
            onChanged: (v) =>
                setState(() => _severity = v.round()),
          ),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Notas adicionales (opcional)',
            ),
          ),
          const SizedBox(height: AppTheme.spaceMD),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                // Dispatch to BLoC — milestoneId would come from context
                Navigator.pop(context);
              },
              child: const Text('Registrar Sintoma'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;

  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: AppTheme.error),
            const SizedBox(width: AppTheme.spaceSM),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
  }
}
