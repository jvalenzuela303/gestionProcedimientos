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

/// Displays the candidacy evaluation for bariatric surgery (Phase 2).
///
/// Shows:
/// - Status hero card (APTO / PENDIENTE / NO APTO)
/// - BMI section with IFSO threshold comparison
/// - Pending workup items grouped by category
/// - CTA to appointments screen
class CandidacyEvaluationScreen extends StatelessWidget {
  final String patientId;

  const CandidacyEvaluationScreen({super.key, required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: WithOfflineBanner(
        child: BlocBuilder<CandidacyCubit, CandidacyState>(
          builder: (context, state) {
            if (state is CandidacyInitial) {
              context.read<CandidacyCubit>().loadEvaluation(patientId);
              return const _LoadingBody();
            }
            if (state is CandidacyLoading) {
              return const _LoadingBody();
            }
            if (state is CandidacyError) {
              return _ErrorBody(
                message: state.message,
                onRetry: () =>
                    context.read<CandidacyCubit>().loadEvaluation(patientId),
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

  const _LoadedBody({required this.evaluation, required this.patientId});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const SliverAppBar(
          floating: true,
          backgroundColor: AppTheme.surface,
          title: Text('Evaluacion de Candidatura'),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              _StatusHeroCard(statusType: evaluation.statusType),
              const SizedBox(height: AppTheme.spaceMD),
              if (evaluation.bmi != null)
                _BmiSection(
                  bmi: evaluation.bmi!,
                  bmiThreshold: evaluation.bmiThreshold,
                ),
              if (evaluation.bmi != null)
                const SizedBox(height: AppTheme.spaceMD),
              if (evaluation.reasoning.isNotEmpty)
                _ReasoningCard(reasoning: evaluation.reasoning),
              if (evaluation.reasoning.isNotEmpty)
                const SizedBox(height: AppTheme.spaceMD),
              _AiEvaluationCard(
                evaluation: evaluation,
                patientId: patientId,
              ),
              const SizedBox(height: AppTheme.spaceMD),
              if (evaluation.pendingItems.isNotEmpty) ...[
                _WorkupSection(itemsByCategory: evaluation.itemsByCategory),
                const SizedBox(height: AppTheme.spaceMD),
              ],
              _CtaButton(
                onTap: () => context.push(AppRoutes.patientAppointments),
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
// Status hero card
// ---------------------------------------------------------------------------

class _StatusHeroCard extends StatelessWidget {
  final CandidacyStatusType statusType;

  const _StatusHeroCard({required this.statusType});

  Color get _bgColor {
    return switch (statusType) {
      CandidacyStatusType.eligible => const Color(0xFFE8F5E9),
      CandidacyStatusType.pending => const Color(0xFFFFF3E0),
      CandidacyStatusType.notEligible => const Color(0xFFFFEBEE),
    };
  }

  Color get _accentColor {
    return switch (statusType) {
      CandidacyStatusType.eligible => AppTheme.riskLow,
      CandidacyStatusType.pending => AppTheme.riskMedium,
      CandidacyStatusType.notEligible => AppTheme.riskHigh,
    };
  }

  IconData get _icon {
    return switch (statusType) {
      CandidacyStatusType.eligible => Icons.check_circle,
      CandidacyStatusType.pending => Icons.pending,
      CandidacyStatusType.notEligible => Icons.cancel,
    };
  }

  String get _title {
    return switch (statusType) {
      CandidacyStatusType.eligible => 'Apto para Cirugia',
      CandidacyStatusType.pending => 'Evaluacion Pendiente',
      CandidacyStatusType.notEligible => 'No Apto en este momento',
    };
  }

  String get _subtitle {
    return switch (statusType) {
      CandidacyStatusType.eligible =>
        'Cumples todos los criterios para proceder con la cirugia bariatrica.',
      CandidacyStatusType.pending =>
        'Hay items pendientes que debes completar antes de ser aprobado.',
      CandidacyStatusType.notEligible =>
        'En este momento no cumples los criterios. Tu medico te orientara.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceLG),
      decoration: BoxDecoration(
        color: _bgColor,
        borderRadius: AppTheme.borderRadiusMD,
        border: Border.all(color: _accentColor.withAlpha(60)),
      ),
      child: Row(
        children: [
          Icon(_icon, color: _accentColor, size: 48),
          const SizedBox(width: AppTheme.spaceMD),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: _accentColor,
                  ),
                ),
                const SizedBox(height: AppTheme.spaceXS),
                Text(
                  _subtitle,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// BMI section
// ---------------------------------------------------------------------------

class _BmiSection extends StatelessWidget {
  final double bmi;
  final double? bmiThreshold;

  const _BmiSection({required this.bmi, this.bmiThreshold});

  String get _bmiCategory {
    if (bmi >= 40) return 'Obesidad Clase III';
    if (bmi >= 35) return 'Obesidad Clase II';
    if (bmi >= 30) return 'Obesidad Clase I';
    if (bmi >= 25) return 'Sobrepeso';
    return 'Peso normal';
  }

  @override
  Widget build(BuildContext context) {
    final meetsThreshold =
        bmiThreshold == null || bmi >= bmiThreshold!;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Indice de Masa Corporal (IMC)',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: AppTheme.spaceMD),
            Row(
              children: [
                Expanded(
                  child: _BmiIndicator(
                    label: 'Tu IMC',
                    value: bmi.toStringAsFixed(1),
                    color: AppTheme.primary,
                  ),
                ),
                if (bmiThreshold != null) ...[
                  const SizedBox(width: AppTheme.spaceMD),
                  Expanded(
                    child: _BmiIndicator(
                      label: 'Umbral IFSO',
                      value: bmiThreshold!.toStringAsFixed(1),
                      color: AppTheme.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Row(
              children: [
                Icon(
                  meetsThreshold
                      ? Icons.check_circle_outline
                      : Icons.info_outline,
                  size: 16,
                  color: meetsThreshold
                      ? AppTheme.riskLow
                      : AppTheme.riskMedium,
                ),
                const SizedBox(width: AppTheme.spaceXS),
                Text(
                  _bmiCategory,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: meetsThreshold
                        ? AppTheme.riskLow
                        : AppTheme.riskMedium,
                    fontWeight: FontWeight.w500,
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

class _BmiIndicator extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _BmiIndicator({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMD,
        vertical: AppTheme.spaceSM,
      ),
      decoration: BoxDecoration(
        color: color.withAlpha(20),
        borderRadius: AppTheme.borderRadiusSM,
        border: Border.all(color: color.withAlpha(60)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 11,
              color: AppTheme.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Reasoning card
// ---------------------------------------------------------------------------

class _ReasoningCard extends StatelessWidget {
  final String reasoning;

  const _ReasoningCard({required this.reasoning});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.lightbulb_outline,
                  color: AppTheme.secondary,
                  size: 18,
                ),
                const SizedBox(width: AppTheme.spaceXS),
                const Text(
                  'Evaluacion clinica',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              reasoning,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Workup items section grouped by category
// ---------------------------------------------------------------------------

class _WorkupSection extends StatelessWidget {
  final Map<String, List<WorkupItem>> itemsByCategory;

  const _WorkupSection({required this.itemsByCategory});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Items de Preparacion',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: AppTheme.spaceMD),
            ...itemsByCategory.entries.map(
              (entry) => _WorkupCategoryGroup(
                category: entry.key,
                items: entry.value,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkupCategoryGroup extends StatelessWidget {
  final String category;
  final List<WorkupItem> items;

  const _WorkupCategoryGroup({
    required this.category,
    required this.items,
  });

  String get _categoryLabel {
    return switch (category) {
      'laboratory' => 'Laboratorio',
      'imaging' => 'Imagenologia',
      'evaluation' => 'Evaluacion',
      'specialty' => 'Especialidades',
      _ => category,
    };
  }

  IconData get _categoryIcon {
    return switch (category) {
      'laboratory' => Icons.science,
      'imaging' => Icons.image_search,
      'evaluation' => Icons.assignment_ind,
      'specialty' => Icons.medical_services,
      _ => Icons.check_circle_outline,
    };
  }

  Color get _categoryColor {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding:
              const EdgeInsets.symmetric(vertical: AppTheme.spaceXS),
          child: Row(
            children: [
              Icon(_categoryIcon, color: _categoryColor, size: 16),
              const SizedBox(width: AppTheme.spaceXS),
              Text(
                _categoryLabel,
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _categoryColor,
                ),
              ),
            ],
          ),
        ),
        ...items.map((item) => _WorkupItemTile(item: item)),
        const Divider(height: AppTheme.spaceMD),
      ],
    );
  }
}

class _WorkupItemTile extends StatelessWidget {
  final WorkupItem item;

  const _WorkupItemTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        item.completed
            ? Icons.check_circle
            : Icons.radio_button_unchecked,
        color: item.completed ? AppTheme.riskLow : AppTheme.textDisabled,
        size: 20,
      ),
      title: Text(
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
    );
  }
}

// ---------------------------------------------------------------------------
// CTA button
// ---------------------------------------------------------------------------

class _CtaButton extends StatelessWidget {
  final VoidCallback onTap;

  const _CtaButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton.icon(
        icon: const Icon(Icons.calendar_month_outlined),
        label: const Text(
          'Ver mis citas',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        onPressed: onTap,
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: AppTheme.borderRadiusMD,
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// AI evaluation card
// ---------------------------------------------------------------------------

/// Dispatcher: shows the "request AI" prompt or the AI-enhanced results.
class _AiEvaluationCard extends StatelessWidget {
  final CandidacyEvaluationEntity evaluation;
  final String patientId;

  const _AiEvaluationCard({
    required this.evaluation,
    required this.patientId,
  });

  @override
  Widget build(BuildContext context) {
    if (evaluation.aiEnhanced) {
      return _AiEnhancedCard(evaluation: evaluation);
    }
    return _AiRequestCard(patientId: patientId);
  }
}

/// Shown when AI analysis has NOT yet been requested — prompts the user.
class _AiRequestCard extends StatelessWidget {
  final String patientId;

  const _AiRequestCard({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.psychology_outlined,
                  color: AppTheme.secondary,
                  size: 18,
                ),
                const SizedBox(width: AppTheme.spaceXS),
                const Text(
                  'Analisis con Inteligencia Artificial',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceSM),
            const Text(
              'Obtén un análisis clínico detallado asistido por Llama 3. '
              'La IA evalua tus datos de forma anónima y complementa la '
              'evaluación clínica del equipo médico.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: AppTheme.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppTheme.spaceMD),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text(
                  'Solicitar análisis con IA',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: () =>
                    context.read<CandidacyCubit>().requestAiEvaluation(patientId),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  side: const BorderSide(color: AppTheme.secondary),
                  foregroundColor: AppTheme.secondary,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppTheme.borderRadiusMD,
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

/// Shown when AI analysis has been fetched — displays reasoning, confidence,
/// human-review flag, and clinical alerts from Llama 3.
class _AiEnhancedCard extends StatelessWidget {
  final CandidacyEvaluationEntity evaluation;

  const _AiEnhancedCard({required this.evaluation});

  @override
  Widget build(BuildContext context) {
    final confidence = evaluation.aiConfidenceScore ?? 0.0;
    final confPercent = (confidence * 100).round();
    final confColor = confidence >= 0.75
        ? AppTheme.riskLow
        : confidence >= 0.50
            ? AppTheme.riskMedium
            : AppTheme.riskHigh;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Row(
              children: [
                const Icon(Icons.psychology, color: AppTheme.secondary, size: 18),
                const SizedBox(width: AppTheme.spaceXS),
                const Expanded(
                  child: Text(
                    'Análisis con Inteligencia Artificial',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppTheme.secondary.withAlpha(25),
                    borderRadius: AppTheme.borderRadiusSM,
                    border: Border.all(
                        color: AppTheme.secondary.withAlpha(80)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_outlined,
                          size: 12, color: AppTheme.secondary),
                      const SizedBox(width: 4),
                      Text(
                        'Llama 3',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // ── Human review warning ─────────────────────────────────────
            if (evaluation.requiresHumanReview) ...[
              const SizedBox(height: AppTheme.spaceSM),
              Container(
                padding: const EdgeInsets.all(AppTheme.spaceSM),
                decoration: BoxDecoration(
                  color: AppTheme.riskMedium.withAlpha(20),
                  borderRadius: AppTheme.borderRadiusSM,
                  border: Border.all(
                      color: AppTheme.riskMedium.withAlpha(80)),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline,
                        color: AppTheme.riskMedium, size: 16),
                    SizedBox(width: AppTheme.spaceXS),
                    Expanded(
                      child: Text(
                        'Este caso requiere revisión clínica adicional '
                        'por el equipo médico.',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppTheme.riskMedium,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            // ── Confidence score ─────────────────────────────────────────
            const SizedBox(height: AppTheme.spaceMD),
            Row(
              children: [
                const Text(
                  'Confianza del modelo: ',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
                Text(
                  '$confPercent%',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: confColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceXS),
            ClipRRect(
              borderRadius: AppTheme.borderRadiusSM,
              child: LinearProgressIndicator(
                value: confidence,
                minHeight: 6,
                backgroundColor: AppTheme.surfaceVariant,
                valueColor: AlwaysStoppedAnimation<Color>(confColor),
              ),
            ),

            // ── AI reasoning ─────────────────────────────────────────────
            if (evaluation.aiReasoning != null &&
                evaluation.aiReasoning!.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spaceMD),
              const Text(
                'Razonamiento clínico',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.spaceXS),
              Text(
                evaluation.aiReasoning!,
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: AppTheme.textSecondary,
                  height: 1.5,
                ),
              ),
            ],

            // ── Clinical alerts ──────────────────────────────────────────
            if (evaluation.alertas.isNotEmpty) ...[
              const SizedBox(height: AppTheme.spaceMD),
              const Text(
                'Alertas clínicas',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.spaceXS),
              ...evaluation.alertas.map(
                (alerta) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppTheme.riskMedium,
                        size: 14,
                      ),
                      const SizedBox(width: AppTheme.spaceXS),
                      Expanded(
                        child: Text(
                          alerta,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                            height: 1.4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // ── Disclaimer ───────────────────────────────────────────────
            const SizedBox(height: AppTheme.spaceMD),
            const Text(
              'La evaluación con IA complementa pero no reemplaza el '
              'juicio clínico del equipo médico.',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: AppTheme.textDisabled,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading body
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
          title: Text('Evaluacion de Candidatura'),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const ShimmerCard(height: 120),
              const SizedBox(height: AppTheme.spaceMD),
              const ShimmerCard(height: 100),
              const SizedBox(height: AppTheme.spaceMD),
              const ShimmerCard(height: 200),
            ]),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Error body
// ---------------------------------------------------------------------------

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
          title: Text('Evaluacion de Candidatura'),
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
