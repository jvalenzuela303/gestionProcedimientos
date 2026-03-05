import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../domain/followup_entity.dart';
import '../bloc/followup_bloc.dart';

/// Milestone detail screen: full checklist, symptom history,
/// weight capture, and completion action.
class MilestoneDetailScreen extends StatelessWidget {
  final String milestoneId;

  const MilestoneDetailScreen({super.key, required this.milestoneId});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<FollowupBloc, FollowupState>(
      listener: (context, state) {
        if (state is FollowupLoaded && state.message != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message!),
              backgroundColor: AppTheme.riskLow,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      builder: (context, state) {
        if (state is FollowupLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        if (state is FollowupLoaded) {
          final milestone = state.milestones.firstWhere(
            (m) => m.id == milestoneId,
            orElse: () => FollowupMilestoneEntity(
              id: milestoneId,
              patientId: '',
              monthNumber: 1,
              dueDate: DateTime.now(),
              status: MilestoneStatus.pending,
              updatedAt: DateTime.now(),
            ),
          );
          return _MilestoneContent(milestone: milestone);
        }
        if (state is FollowupError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Hito')),
            body: Center(child: Text(state.failure.message)),
          );
        }
        return const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

class _MilestoneContent extends StatelessWidget {
  final FollowupMilestoneEntity milestone;

  const _MilestoneContent({required this.milestone});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: Text('Hito ${milestone.label}'),
        actions: [
          if (milestone.status != MilestoneStatus.completed)
            TextButton(
              onPressed: () =>
                  context.read<FollowupBloc>().add(
                        FollowupMilestoneCompleted(milestone.id),
                      ),
              child: const Text(
                'Completar',
                style: TextStyle(color: AppTheme.primary),
              ),
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        children: [
          _StatusHeader(milestone: milestone),
          const SizedBox(height: AppTheme.spaceMD),
          _WeightCapture(milestone: milestone),
          const SizedBox(height: AppTheme.spaceMD),
          _ChecklistSection(milestone: milestone),
          const SizedBox(height: AppTheme.spaceMD),
          _SymptomHistory(milestone: milestone),
          const SizedBox(height: AppTheme.spaceLG),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Status header
// ---------------------------------------------------------------------------

class _StatusHeader extends StatelessWidget {
  final FollowupMilestoneEntity milestone;

  const _StatusHeader({required this.milestone});

  @override
  Widget build(BuildContext context) {
    final isComplete =
        milestone.status == MilestoneStatus.completed;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isComplete
                    ? AppTheme.riskLow.withAlpha(20)
                    : AppTheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                isComplete ? Icons.check_circle : Icons.pending,
                color: isComplete
                    ? AppTheme.riskLow
                    : AppTheme.primary,
                size: 28,
              ),
            ),
            const SizedBox(width: AppTheme.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    milestone.label,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    'Vence: ${milestone.dueDate.day}/'
                    '${milestone.dueDate.month}/'
                    '${milestone.dueDate.year}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (milestone.completedAt != null)
                    Text(
                      'Completado: ${milestone.completedAt!.day}/'
                      '${milestone.completedAt!.month}/'
                      '${milestone.completedAt!.year}',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 12,
                        color: AppTheme.riskLow,
                      ),
                    ),
                ],
              ),
            ),
            if (milestone.checklist.isNotEmpty)
              Column(
                children: [
                  Text(
                    '${(milestone.checklistProgress * 100).toInt()}%',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.primary,
                    ),
                  ),
                  const Text(
                    'Completado',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      color: AppTheme.textSecondary,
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
// Weight capture
// ---------------------------------------------------------------------------

class _WeightCapture extends StatefulWidget {
  final FollowupMilestoneEntity milestone;

  const _WeightCapture({required this.milestone});

  @override
  State<_WeightCapture> createState() => _WeightCaptureState();
}

class _WeightCaptureState extends State<_WeightCapture> {
  final _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.milestone.weightAtMilestone != null) {
      _controller.text =
          widget.milestone.weightAtMilestone!.toString();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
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
              'Peso en este hito',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    keyboardType:
                        const TextInputType.numberWithOptions(
                            decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'^\d{0,3}\.?\d{0,1}'))
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Peso (kg)',
                      suffixText: 'kg',
                    ),
                  ),
                ),
                const SizedBox(width: AppTheme.spaceMD),
                AppButton(
                  label: 'Guardar',
                  onPressed: () {
                    final weight =
                        double.tryParse(_controller.text);
                    if (weight != null) {
                      context.read<FollowupBloc>().add(
                            FollowupWeightRecorded(
                              milestoneId:
                                  widget.milestone.id,
                              weightKg: weight,
                            ),
                          );
                    }
                  },
                  expanded: false,
                  width: 100,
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
// Checklist section
// ---------------------------------------------------------------------------

class _ChecklistSection extends StatelessWidget {
  final FollowupMilestoneEntity milestone;

  const _ChecklistSection({required this.milestone});

  @override
  Widget build(BuildContext context) {
    if (milestone.checklist.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Lista de Tareas',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            ...milestone.checklist.map(
              (item) => CheckboxListTile(
                value: item.completed,
                onChanged: (v) {
                  context.read<FollowupBloc>().add(
                        FollowupChecklistItemToggled(
                          milestoneId: milestone.id,
                          itemId: item.id,
                          completed: v ?? false,
                        ),
                      );
                },
                title: Text(
                  item.label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    decoration: item.completed
                        ? TextDecoration.lineThrough
                        : null,
                    color: item.completed
                        ? AppTheme.textDisabled
                        : AppTheme.textPrimary,
                  ),
                ),
                activeColor: AppTheme.primary,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Symptom history
// ---------------------------------------------------------------------------

class _SymptomHistory extends StatelessWidget {
  final FollowupMilestoneEntity milestone;

  const _SymptomHistory({required this.milestone});

  @override
  Widget build(BuildContext context) {
    if (milestone.symptoms.isEmpty) return const SizedBox.shrink();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Sintomas Reportados',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            ...milestone.symptoms.map(
              (s) => Padding(
                padding: const EdgeInsets.symmetric(
                    vertical: AppTheme.spaceXS),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: _severityColor(s.severity)
                            .withAlpha(25),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Text(
                          '${s.severity}',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color:
                                _severityColor(s.severity),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppTheme.spaceSM),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.symptom,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (s.notes != null)
                            Text(
                              s.notes!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall,
                            ),
                        ],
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

  Color _severityColor(int severity) {
    if (severity <= 3) return AppTheme.riskLow;
    if (severity <= 6) return AppTheme.riskMedium;
    return AppTheme.riskHigh;
  }
}
