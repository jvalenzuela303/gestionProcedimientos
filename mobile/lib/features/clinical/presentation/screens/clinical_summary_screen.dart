import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../cubit/clinical_summary_cubit.dart';
import '../cubit/clinical_summary_state.dart';

/// Displays the AI-generated executive clinical summary for a patient.
///
/// The backend may take 2–8 seconds to respond (Ollama inference).
/// Shows a loading animation while waiting.
///
/// If AI was unavailable ([aiGenerated] = false), a warning banner is displayed.
class ClinicalSummaryScreen extends StatefulWidget {
  final String patientId;

  const ClinicalSummaryScreen({super.key, required this.patientId});

  @override
  State<ClinicalSummaryScreen> createState() => _ClinicalSummaryScreenState();
}

class _ClinicalSummaryScreenState extends State<ClinicalSummaryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<ClinicalSummaryCubit>().generateSummary(widget.patientId);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Resumen Clínico IA'),
        actions: [
          BlocBuilder<ClinicalSummaryCubit, ClinicalSummaryState>(
            builder: (ctx, state) {
              if (state is ClinicalSummaryLoaded) {
                return IconButton(
                  icon: const Icon(Icons.refresh),
                  tooltip: 'Regenerar resumen',
                  onPressed: () => ctx
                      .read<ClinicalSummaryCubit>()
                      .generateSummary(widget.patientId),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ],
      ),
      body: BlocBuilder<ClinicalSummaryCubit, ClinicalSummaryState>(
        builder: (context, state) {
          if (state is ClinicalSummaryLoading) {
            return const _AiLoadingView();
          }
          if (state is ClinicalSummaryError) {
            return _ErrorView(
              message: state.message,
              onRetry: () => context
                  .read<ClinicalSummaryCubit>()
                  .generateSummary(widget.patientId),
            );
          }
          if (state is ClinicalSummaryLoaded) {
            return _SummaryView(summary: state.summary);
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Loading view — AI inference in progress
// ---------------------------------------------------------------------------

class _AiLoadingView extends StatelessWidget {
  const _AiLoadingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceLG),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(strokeWidth: 3),
            const SizedBox(height: AppTheme.spaceMD),
            Text(
              'Analizando datos clínicos...',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              'El motor de IA puede tardar entre 2 y 8 segundos.',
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
            Text('Error al generar el resumen',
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
// Main summary view
// ---------------------------------------------------------------------------

class _SummaryView extends StatelessWidget {
  final ClinicalSummaryEntity summary;

  const _SummaryView({required this.summary});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      children: [
        // AI warning banner (if fallback was applied)
        if (!summary.aiGenerated)
          _WarningBanner(
            message:
                'El motor de IA no estuvo disponible. Se muestra un resumen '
                'determinístico. Revise manualmente el historial del paciente.',
          ),

        // Compliance banner (always)
        _ComplianceBanner(),

        const SizedBox(height: AppTheme.spaceMD),

        // Header card: phase + confidence
        _HeaderCard(summary: summary),

        const SizedBox(height: AppTheme.spaceMD),

        // Executive summary
        _SectionCard(
          icon: Icons.summarize_outlined,
          title: 'Resumen ejecutivo',
          color: AppTheme.primary,
          child: Text(
            summary.resumenEjecutivo,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),

        const SizedBox(height: AppTheme.spaceMD),

        // Achievements
        if (summary.logrosPrincipales.isNotEmpty)
          _BulletListCard(
            icon: Icons.emoji_events_outlined,
            title: 'Logros principales',
            color: AppTheme.success,
            items: summary.logrosPrincipales,
            bulletColor: AppTheme.success,
          ),

        const SizedBox(height: AppTheme.spaceSM),

        // Active alerts
        if (summary.alertasActivas.isNotEmpty)
          _BulletListCard(
            icon: Icons.warning_amber_outlined,
            title: 'Alertas activas',
            color: AppTheme.warning,
            items: summary.alertasActivas,
            bulletColor: AppTheme.warning,
          ),

        const SizedBox(height: AppTheme.spaceSM),

        // Immediate recommendations
        if (summary.recomendacionesInmediatas.isNotEmpty)
          _BulletListCard(
            icon: Icons.medical_services_outlined,
            title: 'Recomendaciones inmediatas',
            color: AppTheme.secondary,
            items: summary.recomendacionesInmediatas,
            bulletColor: AppTheme.secondary,
          ),

        const SizedBox(height: AppTheme.spaceSM),

        // Next steps
        if (summary.proximosPasos.isNotEmpty)
          _BulletListCard(
            icon: Icons.arrow_forward_outlined,
            title: 'Próximos pasos',
            color: AppTheme.primary,
            items: summary.proximosPasos,
            bulletColor: AppTheme.primary,
          ),

        const SizedBox(height: AppTheme.spaceLG),

        // Footer: generation info
        _FooterInfo(summary: summary),

        const SizedBox(height: AppTheme.spaceLG),
      ],
    );
  }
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
          const Icon(Icons.verified_user_outlined,
              size: 16, color: AppTheme.primary),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Text(
              'Este resumen requiere revisión médica obligatoria. '
              'No constituye una decisión clínica autónoma. (GDPR Art. 22)',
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

class _WarningBanner extends StatelessWidget {
  final String message;

  const _WarningBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppTheme.spaceMD),
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      decoration: BoxDecoration(
        color: AppTheme.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppTheme.radiusMD),
        border: Border.all(color: AppTheme.warning.withOpacity(0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_outlined,
              size: 20, color: AppTheme.warning),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppTheme.warning),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final ClinicalSummaryEntity summary;

  const _HeaderCard({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Row(
          children: [
            // Phase chip
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Fase clínica',
                      style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(height: 4),
                  Chip(
                    label: Text(summary.faseLabel),
                    backgroundColor: AppTheme.primary.withOpacity(0.12),
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
            // Confidence circle
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('Confianza IA',
                    style: Theme.of(context).textTheme.labelSmall),
                const SizedBox(height: 4),
                _ConfidenceCircle(score: summary.confidenceScore),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfidenceCircle extends StatelessWidget {
  final double score;

  const _ConfidenceCircle({required this.score});

  @override
  Widget build(BuildContext context) {
    final color = score >= 0.75
        ? AppTheme.success
        : score >= 0.6
            ? AppTheme.warning
            : AppTheme.error;

    return SizedBox(
      width: 56,
      height: 56,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: score,
            strokeWidth: 5,
            backgroundColor: color.withOpacity(0.2),
            valueColor: AlwaysStoppedAnimation(color),
          ),
          Center(
            child: Text(
              '${(score * 100).round()}%',
              style: Theme.of(context)
                  .textTheme
                  .labelMedium
                  ?.copyWith(fontWeight: FontWeight.bold, color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final Widget child;

  const _SectionCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.child,
  });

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
                Icon(icon, size: 18, color: color),
                const SizedBox(width: AppTheme.spaceSM),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ],
            ),
            const Divider(height: AppTheme.spaceMD),
            child,
          ],
        ),
      ),
    );
  }
}

class _BulletListCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color color;
  final List<String> items;
  final Color bulletColor;

  const _BulletListCard({
    required this.icon,
    required this.title,
    required this.color,
    required this.items,
    required this.bulletColor,
  });

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      icon: icon,
      title: title,
      color: color,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: items
            .map((item) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.circle, size: 6, color: bulletColor),
                      const SizedBox(width: AppTheme.spaceSM),
                      Expanded(
                        child: Text(item,
                            style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _FooterInfo extends StatelessWidget {
  final ClinicalSummaryEntity summary;

  const _FooterInfo({required this.summary});

  @override
  Widget build(BuildContext context) {
    return Text(
      '${summary.aiGenerated ? "Generado por Llama 3" : "Resumen determinístico"}'
      ' • ${_formatDate(summary.generatedAt)}'
      '${summary.aiRecommendationId != null ? '\nAudit ID: ${summary.aiRecommendationId!.substring(0, 8)}...' : ''}',
      style: Theme.of(context)
          .textTheme
          .labelSmall
          ?.copyWith(color: AppTheme.textSecondary),
      textAlign: TextAlign.center,
    );
  }

  String _formatDate(DateTime dt) {
    return '${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year} '
        '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }
}
