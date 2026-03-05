import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../cubit/dropout_risk_cubit.dart';
import '../cubit/dropout_risk_state.dart';

/// Displays the hybrid dropout risk prediction for a patient.
///
/// Shows deterministic score (0–100), risk level badge, active risk factors,
/// and AI-generated retention strategies when available.
class DropoutRiskScreen extends StatefulWidget {
  final String patientId;

  const DropoutRiskScreen({super.key, required this.patientId});

  @override
  State<DropoutRiskScreen> createState() => _DropoutRiskScreenState();
}

class _DropoutRiskScreenState extends State<DropoutRiskScreen> {
  @override
  void initState() {
    super.initState();
    context.read<DropoutRiskCubit>().loadRisk(widget.patientId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Riesgo de Abandono'),
        actions: [
          BlocBuilder<DropoutRiskCubit, DropoutRiskState>(
            builder: (ctx, state) {
              if (state is DropoutRiskLoaded) {
                return IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Actualizar predicción',
                  onPressed: () =>
                      ctx.read<DropoutRiskCubit>().loadRisk(widget.patientId),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocBuilder<DropoutRiskCubit, DropoutRiskState>(
        builder: (context, state) {
          if (state is DropoutRiskLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is DropoutRiskError) {
            return _ErrorView(
              message: state.message,
              onRetry: () =>
                  context.read<DropoutRiskCubit>().loadRisk(widget.patientId),
            );
          }
          if (state is DropoutRiskLoaded) {
            return _RiskView(risk: state.risk);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Error view
// ---------------------------------------------------------------------------

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorView({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: AppTheme.error),
            const SizedBox(height: AppTheme.spaceMD),
            Text('Error al cargar predicción',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: AppTheme.spaceSM),
            Text(message,
                textAlign: TextAlign.center,
                style: Theme.of(context)
                    .textTheme
                    .bodySmall
                    ?.copyWith(color: AppTheme.textSecondary)),
            const SizedBox(height: AppTheme.spaceMD),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Main risk view
// ---------------------------------------------------------------------------

class _RiskView extends StatelessWidget {
  final DropoutRiskEntity risk;

  const _RiskView({required this.risk});

  @override
  Widget build(BuildContext context) {
    final riskColor = _riskColor(risk.riskLevel);

    return ListView(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      children: [
        // GDPR compliance banner
        _ComplianceBanner(),

        const SizedBox(height: AppTheme.spaceMD),

        // Score card
        _ScoreCard(risk: risk, riskColor: riskColor),

        const SizedBox(height: AppTheme.spaceMD),

        // Active risk factors
        if (risk.activeRiskFactors.isNotEmpty)
          _FactorsCard(factors: risk.activeRiskFactors),

        const SizedBox(height: AppTheme.spaceMD),

        // Retention strategies (AI)
        if (risk.retentionStrategies != null &&
            risk.retentionStrategies!.isNotEmpty)
          _RetentionCard(strategies: risk.retentionStrategies!),

        // Intervention recommendations
        if (risk.requiresIntervention) ...[
          const SizedBox(height: AppTheme.spaceMD),
          _InterventionCard(riskLevel: risk.riskLevel),
        ],

        const SizedBox(height: AppTheme.spaceLG),

        // Footer
        Text(
          'Evaluado: ${_formatDate(risk.assessedAt)}'
          '${risk.aiRecommendationGenerated ? '\nEstrategias IA generadas (pendiente revisión médica)' : ''}',
          style: Theme.of(context)
              .textTheme
              .labelSmall
              ?.copyWith(color: AppTheme.textSecondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTheme.spaceLG),
      ],
    );
  }

  Color _riskColor(String level) => switch (level) {
        'LOW' => AppTheme.success,
        'MODERATE' => AppTheme.warning,
        'HIGH' => Colors.deepOrange,
        'CRITICAL' => AppTheme.error,
        _ => AppTheme.textSecondary,
      };

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
}

// ---------------------------------------------------------------------------
// Sub-widgets
// ---------------------------------------------------------------------------

class _ComplianceBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMD, vertical: AppTheme.spaceSM),
      decoration: BoxDecoration(
        color: AppTheme.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        border: Border.all(color: AppTheme.primary.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, size: 16, color: AppTheme.primary),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Text(
              'Predicción combinada: reglas determinísticas + IA. '
              'Requiere valoración médica antes de intervenir.',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppTheme.primary,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreCard extends StatelessWidget {
  final DropoutRiskEntity risk;
  final Color riskColor;

  const _ScoreCard({required this.risk, required this.riskColor});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceLG),
        child: Column(
          children: [
            // Score circle
            SizedBox(
              width: 100,
              height: 100,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: risk.riskScore / 100.0,
                    strokeWidth: 8,
                    backgroundColor: riskColor.withOpacity(0.15),
                    valueColor: AlwaysStoppedAnimation(riskColor),
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${risk.riskScore}',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: riskColor),
                        ),
                        Text('/100',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: AppTheme.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.spaceMD),
            // Risk level chip
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceMD, vertical: AppTheme.spaceSM),
              decoration: BoxDecoration(
                color: riskColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                'Riesgo ${risk.riskLevelLabel.toUpperCase()}',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: riskColor,
                      fontWeight: FontWeight.bold,
                    ),
              ),
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              _riskDescription(risk.riskLevel),
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppTheme.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  String _riskDescription(String level) => switch (level) {
        'LOW' => 'Sin acción adicional requerida en este momento.',
        'MODERATE' => 'Se recomienda contacto proactivo en los próximos 14 días.',
        'HIGH' => 'Requiere contacto urgente dentro de 72 horas.',
        'CRITICAL' => 'Intervención inmediata — escalar al cirujano.',
        _ => '',
      };
}

class _FactorsCard extends StatelessWidget {
  final List<String> factors;

  const _FactorsCard({required this.factors});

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
                const Icon(Icons.warning_amber_outlined,
                    size: 18, color: AppTheme.warning),
                const SizedBox(width: AppTheme.spaceSM),
                Text(
                  'Factores de riesgo activos',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppTheme.warning,
                      ),
                ),
              ],
            ),
            const Divider(height: AppTheme.spaceMD),
            ...factors.map((factor) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.circle,
                          size: 6, color: AppTheme.warning),
                      const SizedBox(width: AppTheme.spaceSM),
                      Expanded(
                          child: Text(factor,
                              style: Theme.of(context).textTheme.bodySmall)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }
}

class _RetentionCard extends StatelessWidget {
  final String strategies;

  const _RetentionCard({required this.strategies});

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
                const Icon(Icons.psychology_outlined,
                    size: 18, color: AppTheme.secondary),
                const SizedBox(width: AppTheme.spaceSM),
                Expanded(
                  child: Text(
                    'Estrategias de retención (IA)',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.secondary,
                        ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppTheme.warning.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    'Pendiente revisión',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: AppTheme.warning,
                        ),
                  ),
                ),
              ],
            ),
            const Divider(height: AppTheme.spaceMD),
            Text(strategies,
                style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _InterventionCard extends StatelessWidget {
  final String riskLevel;

  const _InterventionCard({required this.riskLevel});

  @override
  Widget build(BuildContext context) {
    final isUrgent = riskLevel == 'HIGH' || riskLevel == 'CRITICAL';
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      decoration: BoxDecoration(
        color: (isUrgent ? AppTheme.error : AppTheme.warning).withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        border: Border.all(
            color: (isUrgent ? AppTheme.error : AppTheme.warning)
                .withOpacity(0.4)),
      ),
      child: Row(
        children: [
          Icon(
            isUrgent ? Icons.emergency_outlined : Icons.schedule_outlined,
            color: isUrgent ? AppTheme.error : AppTheme.warning,
          ),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isUrgent ? 'Intervención requerida' : 'Seguimiento proactivo',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isUrgent ? AppTheme.error : AppTheme.warning,
                      ),
                ),
                Text(
                  isUrgent
                      ? 'Contacte al paciente dentro de las próximas 72 horas.'
                      : 'Programe contacto proactivo en los próximos 14 días.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
