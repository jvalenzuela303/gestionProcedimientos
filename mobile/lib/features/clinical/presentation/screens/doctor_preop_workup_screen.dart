import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../../shared/widgets/shimmer_card.dart';
import '../../domain/candidacy_evaluation_entity.dart';
import '../cubit/candidacy_cubit.dart';
import '../cubit/candidacy_state.dart';

/// Doctor's view of the pre-operative workup checklist for a specific patient.
///
/// Shows all IFSO items with their current status (PENDING / PATIENT_REPORTED /
/// CONFIRMED) as chips. Doctors can confirm PATIENT_REPORTED items via a
/// bottom sheet with optional notes.
class DoctorPreOpWorkupScreen extends StatelessWidget {
  final String patientId;

  const DoctorPreOpWorkupScreen({super.key, required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: WithOfflineBanner(
        child: BlocBuilder<CandidacyCubit, CandidacyState>(
          builder: (context, state) {
            if (state is CandidacyInitial) {
              context
                  .read<CandidacyCubit>()
                  .loadPreOpWorkup(patientId);
              return const _LoadingBody();
            }
            if (state is CandidacyLoading) {
              return const _LoadingBody();
            }
            if (state is CandidacyError) {
              return _ErrorBody(
                message: state.message,
                onRetry: () => context
                    .read<CandidacyCubit>()
                    .loadPreOpWorkup(patientId),
              );
            }
            if (state is CandidacyLoaded) {
              return _LoadedBody(
                evaluation: state.evaluation,
                patientId: patientId,
              );
            }
            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loaded body
// ---------------------------------------------------------------------------

class _LoadedBody extends StatelessWidget {
  final CandidacyEvaluationEntity evaluation;
  final String patientId;

  const _LoadedBody({
    required this.evaluation,
    required this.patientId,
  });

  @override
  Widget build(BuildContext context) {
    final total = evaluation.totalItems;
    final confirmed = evaluation.completedCount;
    final progress = evaluation.completionProgress;

    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          backgroundColor: AppTheme.surface,
          title: Text('Preparación Pre-operatoria'),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Progress summary card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.spaceMD),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Progreso del paciente',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '$confirmed / $total confirmados',
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppTheme.spaceSM),
                      ClipRRect(
                        borderRadius: AppTheme.borderRadiusSM,
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          backgroundColor: AppTheme.surfaceVariant,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(
                            progress >= 1.0
                                ? AppTheme.riskLow
                                : AppTheme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceXS),
                      Text(
                        '${(progress * 100).round()}% completado',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: progress >= 1.0
                              ? AppTheme.riskLow
                              : AppTheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spaceMD),

              // Items grouped by category
              if (evaluation.totalItems == 0)
                const _EmptyChecklist()
              else
                ...evaluation.itemsByCategory.entries.map(
                  (entry) => _DoctorCategoryGroup(
                    category: entry.key,
                    items: entry.value,
                    patientId: patientId,
                  ),
                ),

              const SizedBox(height: AppTheme.spaceLG),
            ]),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Category group — doctor view
// ---------------------------------------------------------------------------

class _DoctorCategoryGroup extends StatelessWidget {
  final String category;
  final List<WorkupItem> items;
  final String patientId;

  const _DoctorCategoryGroup({
    required this.category,
    required this.items,
    required this.patientId,
  });

  String get _label {
    return switch (category) {
      'laboratory' => 'Laboratorio',
      'imaging' => 'Imagenología',
      'evaluation' => 'Evaluaciones Médicas',
      'specialty' => 'Especialidades',
      _ => category,
    };
  }

  IconData get _icon {
    return switch (category) {
      'laboratory' => Icons.science,
      'imaging' => Icons.image_search,
      'evaluation' => Icons.assignment_ind,
      'specialty' => Icons.medical_services,
      _ => Icons.check_circle_outline,
    };
  }

  Color get _color {
    return switch (category) {
      'laboratory' => AppTheme.secondary,
      'imaging' => AppTheme.primary,
      'evaluation' => const Color(0xFF00897B),
      'specialty' => const Color(0xFFE65100),
      _ => AppTheme.textSecondary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final doneCount = items.where((i) => i.completed).length;

    return Card(
      margin: const EdgeInsets.only(bottom: AppTheme.spaceSM),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: _color.withAlpha(25),
                    borderRadius: AppTheme.borderRadiusSM,
                  ),
                  child: Icon(_icon, color: _color, size: 18),
                ),
                const SizedBox(width: AppTheme.spaceSM),
                Expanded(
                  child: Text(
                    _label,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                Text(
                  '$doneCount/${items.length}',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: doneCount == items.length
                        ? AppTheme.riskLow
                        : AppTheme.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const Divider(height: AppTheme.spaceMD),
            ...items.map((item) => _WorkupItemTile(
                  item: item,
                  patientId: patientId,
                )),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Individual workup item tile
// ---------------------------------------------------------------------------

class _WorkupItemTile extends StatelessWidget {
  final WorkupItem item;
  final String patientId;

  const _WorkupItemTile({
    required this.item,
    required this.patientId,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceXS),
      child: Row(
        children: [
          // Status icon
          _statusIcon,
          const SizedBox(width: AppTheme.spaceSM),
          // Item name
          Expanded(
            child: Text(
              item.name,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: item.completed
                    ? AppTheme.textSecondary
                    : AppTheme.textPrimary,
                decoration:
                    item.completed ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
          // Confirm button for non-confirmed items
          if (!item.completed)
            TextButton(
              onPressed: () =>
                  _showConfirmSheet(context, item, patientId),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceSM,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Confirmar',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget get _statusIcon {
    if (item.completed) {
      return const Icon(
        Icons.check_circle_rounded,
        color: AppTheme.riskLow,
        size: 20,
      );
    }
    // For doctor view, completed==false covers PENDING and PATIENT_REPORTED.
    // We don't have fine-grained status in WorkupItem entity yet — treat all
    // non-confirmed as "pending doctor action".
    return Icon(
      Icons.radio_button_unchecked,
      color: AppTheme.textSecondary,
      size: 20,
    );
  }

  void _showConfirmSheet(
      BuildContext context, WorkupItem item, String patientId) {
    final notesController = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: context.read<CandidacyCubit>(),
        child: _ConfirmItemSheet(
          item: item,
          patientId: patientId,
          notesController: notesController,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Confirm item bottom sheet
// ---------------------------------------------------------------------------

class _ConfirmItemSheet extends StatelessWidget {
  final WorkupItem item;
  final String patientId;
  final TextEditingController notesController;

  const _ConfirmItemSheet({
    required this.item,
    required this.patientId,
    required this.notesController,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Confirmar ítem',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: AppTheme.spaceXS),
            Text(
              item.name,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: AppTheme.spaceMD),
            TextField(
              controller: notesController,
              decoration: const InputDecoration(
                labelText: 'Notas clínicas (opcional)',
                hintText: 'Ej: Resultado dentro de parámetros normales',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: const Text(
                  'Confirmar ítem',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                    fontSize: 16,
                  ),
                ),
                onPressed: () {
                  context.read<CandidacyCubit>().confirmItem(
                        patientId,
                        item.id,
                        notesController.text.trim().isEmpty
                            ? null
                            : notesController.text.trim(),
                      );
                  Navigator.of(context).pop();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.riskLow,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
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
// Empty, loading, and error states
// ---------------------------------------------------------------------------

class _EmptyChecklist extends StatelessWidget {
  const _EmptyChecklist();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceLG),
        child: Column(
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 56,
              color: AppTheme.riskLow,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              'No hay ítems en el checklist',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          backgroundColor: AppTheme.surface,
          title: Text('Preparación Pre-operatoria'),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const ShimmerCard(height: 90),
              const SizedBox(height: AppTheme.spaceMD),
              const ShimmerCard(height: 160),
              const SizedBox(height: AppTheme.spaceMD),
              const ShimmerCard(height: 160),
            ]),
          ),
        ),
      ],
    );
  }
}

class _ErrorBody extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorBody({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          backgroundColor: AppTheme.surface,
          title: Text('Preparación Pre-operatoria'),
        ),
        SliverFillRemaining(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spaceLG),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: AppTheme.riskHigh,
                    size: 56,
                  ),
                  const SizedBox(height: AppTheme.spaceMD),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spaceLG),
                  FilledButton.icon(
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                    onPressed: onRetry,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
