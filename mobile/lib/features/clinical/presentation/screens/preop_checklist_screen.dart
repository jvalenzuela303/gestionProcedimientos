import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../../shared/widgets/shimmer_card.dart';
import '../../domain/candidacy_evaluation_entity.dart';
import '../cubit/candidacy_cubit.dart';
import '../cubit/candidacy_state.dart';

/// Pre-operative checklist screen (Phase 3).
///
/// Reuses [CandidacyCubit] — workup items from the candidacy evaluation
/// are grouped by category and shown as an interactive checkbox list.
///
/// Items confirmed by the backend (`WorkupItem.completed == true`) render
/// as permanently checked. Patients can additionally mark uncompleted items
/// locally — those are stored in [_locallyMarked] (in-memory only).
/// A banner reminds the patient that changes are confirmed by the medical team.
class PreopChecklistScreen extends StatefulWidget {
  final String patientId;

  const PreopChecklistScreen({super.key, required this.patientId});

  @override
  State<PreopChecklistScreen> createState() => _PreopChecklistScreenState();
}

class _PreopChecklistScreenState extends State<PreopChecklistScreen> {
  /// Item IDs that the patient has locally marked as completed.
  /// Provides optimistic UI while waiting for backend confirmation.
  /// Does NOT include items already confirmed by the backend.
  final Set<String> _locallyMarked = {};

  /// Toggles local marking and reports to the backend when marking.
  /// Unmark is local-only (pessimistic: once reported it stays reported).
  void _toggleLocal(String itemId, bool isBackendDone) {
    if (isBackendDone) return; // Cannot unmark backend-confirmed items
    final alreadyMarked = _locallyMarked.contains(itemId);
    setState(() {
      if (alreadyMarked) {
        _locallyMarked.remove(itemId);
      } else {
        _locallyMarked.add(itemId);
        // Report to backend — optimistic UI already applied via setState above
        context
            .read<CandidacyCubit>()
            .reportItem(widget.patientId, itemId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: WithOfflineBanner(
        child: BlocBuilder<CandidacyCubit, CandidacyState>(
          builder: (context, state) {
            if (state is CandidacyInitial) {
              // Use pre-op workup endpoint (generates IFSO set on first access)
              context.read<CandidacyCubit>().loadPreOpWorkup(widget.patientId);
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
                    .loadEvaluation(widget.patientId),
              );
            }
            if (state is CandidacyLoaded) {
              return _LoadedBody(
                evaluation: state.evaluation,
                locallyMarked: _locallyMarked,
                onToggleLocal: _toggleLocal,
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
  final Set<String> locallyMarked;
  final void Function(String itemId, bool isBackendDone) onToggleLocal;

  const _LoadedBody({
    required this.evaluation,
    required this.locallyMarked,
    required this.onToggleLocal,
  });

  /// Effective completion count: backend-confirmed + locally-marked.
  int _effectiveCompleted() {
    final backendDone = evaluation.pendingItems.where((i) => i.completed).length;
    final localExtra = evaluation.pendingItems
        .where((i) => !i.completed && locallyMarked.contains(i.id))
        .length;
    return backendDone + localExtra;
  }

  @override
  Widget build(BuildContext context) {
    final total = evaluation.totalItems;
    final completed = _effectiveCompleted();
    final progress = total == 0 ? 1.0 : completed / total;

    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          backgroundColor: AppTheme.surface,
          title: Text('Preparacion Preoperatoria'),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Progress header card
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
                            'Progreso general',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '$completed / $total completados',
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

              // Patient confirmation note
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceSM),
                decoration: BoxDecoration(
                  color: AppTheme.primary.withAlpha(15),
                  borderRadius: AppTheme.borderRadiusSM,
                  border: Border.all(
                      color: AppTheme.primary.withAlpha(60)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppTheme.primary, size: 16),
                    SizedBox(width: AppTheme.spaceXS),
                    Expanded(
                      child: Text(
                        'Puedes marcar los ítems que ya realizaste. '
                        'La confirmación oficial la hará tu equipo médico.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppTheme.primary,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spaceMD),

              // Checklist grouped by category
              if (evaluation.totalItems == 0)
                const _EmptyChecklist()
              else
                ...evaluation.itemsByCategory.entries.map(
                  (entry) => _CategoryGroup(
                    category: entry.key,
                    items: entry.value,
                    locallyMarked: locallyMarked,
                    onToggle: onToggleLocal,
                  ),
                ),

              const SizedBox(height: AppTheme.spaceMD),

              // CTA
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.calendar_month_outlined),
                  label: const Text(
                    'Agendar cita',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  onPressed: () =>
                      context.push(AppRoutes.patientAppointments),
                  style: FilledButton.styleFrom(
                    padding:
                        const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppTheme.borderRadiusMD,
                    ),
                  ),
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
// Category group with interactive checkboxes
// ---------------------------------------------------------------------------

class _CategoryGroup extends StatelessWidget {
  final String category;
  final List<WorkupItem> items;
  final Set<String> locallyMarked;
  final void Function(String itemId, bool isBackendDone) onToggle;

  const _CategoryGroup({
    required this.category,
    required this.items,
    required this.locallyMarked,
    required this.onToggle,
  });

  String get _label {
    return switch (category) {
      'laboratory' => 'Laboratorio',
      'imaging' => 'Imagenologia',
      'evaluation' => 'Evaluaciones Medicas',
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
    final doneCount = items
        .where((i) => i.completed || locallyMarked.contains(i.id))
        .length;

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
            ...items.map((item) {
              final isBackendDone = item.completed;
              final isLocallyDone = locallyMarked.contains(item.id);
              final isChecked = isBackendDone || isLocallyDone;

              return CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: isChecked,
                // Backend-confirmed items are read-only; uncompleted items
                // can be toggled by the patient as local progress tracking.
                onChanged: isBackendDone
                    ? null
                    : (_) => onToggle(item.id, isBackendDone),
                title: Text(
                  item.name,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: isChecked
                        ? AppTheme.textSecondary
                        : AppTheme.textPrimary,
                    decoration:
                        isChecked ? TextDecoration.lineThrough : null,
                  ),
                ),
                // Locally-marked items show in primary (pending confirmation);
                // backend-confirmed items show in green.
                activeColor: isBackendDone
                    ? AppTheme.riskLow
                    : AppTheme.primary,
                checkColor: Colors.white,
                secondary: isLocallyDone && !isBackendDone
                    ? const Tooltip(
                        message: 'Pendiente de confirmación médica',
                        child: Icon(
                          Icons.pending_outlined,
                          size: 14,
                          color: AppTheme.primary,
                        ),
                      )
                    : null,
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty checklist placeholder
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
              'No hay items pendientes',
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

// ---------------------------------------------------------------------------
// Loading and error bodies
// ---------------------------------------------------------------------------

class _LoadingBody extends StatelessWidget {
  const _LoadingBody();

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          backgroundColor: AppTheme.surface,
          title: Text('Preparacion Preoperatoria'),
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
          title: Text('Preparacion Preoperatoria'),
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
