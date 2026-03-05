import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../../shared/widgets/shimmer_card.dart';
import '../../domain/nutrition_entity.dart';
import '../cubit/nutrition_cubit.dart';
import '../cubit/nutrition_state.dart';

// Available meal types for the add-meal form
const _kMealTypes = [
  ('BREAKFAST', 'Desayuno'),
  ('MID_MORNING', 'Media mañana'),
  ('LUNCH', 'Almuerzo'),
  ('AFTERNOON', 'Once'),
  ('DINNER', 'Cena'),
  ('SNACK', 'Snack'),
];

/// Patient-facing nutrition adherence tracking screen.
///
/// Shows today's adherence progress, a 7-day bar chart, and a log-entry
/// bottom sheet. Wrapped in [WithOfflineBanner] so the patient always
/// knows when data might be stale.
class NutritionTrackingScreen extends StatefulWidget {
  final String patientId;

  const NutritionTrackingScreen({super.key, required this.patientId});

  @override
  State<NutritionTrackingScreen> createState() =>
      _NutritionTrackingScreenState();
}

class _NutritionTrackingScreenState
    extends State<NutritionTrackingScreen> {
  @override
  void initState() {
    super.initState();
    context.read<NutritionCubit>().loadLogs(widget.patientId);
  }

  void _showLogBottomSheet(BuildContext ctx) {
    showModalBottomSheet<void>(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: ctx.read<NutritionCubit>(),
        child: _LogBottomSheet(patientId: widget.patientId),
      ),
    );
  }

  void _showAddMealSheet(BuildContext ctx) {
    showModalBottomSheet<void>(
      context: ctx,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: ctx.read<NutritionCubit>(),
        child: _AddMealBottomSheet(patientId: widget.patientId),
      ),
    );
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
              title: const Text('Seguimiento Nutricional'),
              actions: [
                BlocBuilder<NutritionCubit, NutritionState>(
                  builder: (context, state) {
                    if (state is NutritionLoaded &&
                        state.todayLog == null) {
                      return TextButton.icon(
                        icon: const Icon(Icons.add),
                        label: const Text('Registrar'),
                        onPressed: () => _showLogBottomSheet(context),
                      );
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ],
            ),
            SliverPadding(
              padding: const EdgeInsets.all(AppTheme.spaceMD),
              sliver: BlocBuilder<NutritionCubit, NutritionState>(
                builder: (context, state) {
                  if (state is NutritionLoading) {
                    return SliverToBoxAdapter(
                      child: Column(
                        children: [
                          const ShimmerCard(height: 160),
                          const SizedBox(height: AppTheme.spaceMD),
                          const ShimmerCard(height: 200),
                        ],
                      ),
                    );
                  }

                  if (state is NutritionError) {
                    return SliverToBoxAdapter(
                      child: _ErrorCard(
                        message: state.message,
                        onRetry: () => context
                            .read<NutritionCubit>()
                            .loadLogs(widget.patientId),
                      ),
                    );
                  }

                  if (state is NutritionLoaded) {
                    return SliverList(
                      delegate: SliverChildListDelegate([
                        _TodayAdherenceCard(
                          state: state,
                          onLogTap: () => _showLogBottomSheet(context),
                        ),
                        const SizedBox(height: AppTheme.spaceMD),
                        _TodayMealsSection(
                          entries: state.mealEntries,
                          isAddingMeal: state.isAddingMeal,
                          onAddTap: () => _showAddMealSheet(context),
                        ),
                        const SizedBox(height: AppTheme.spaceMD),
                        if (state.lastSevenDays.isNotEmpty)
                          _WeeklyBarChart(
                              logs: state.lastSevenDays),
                        const SizedBox(height: AppTheme.spaceMD),
                        _RecentLogsList(logs: state.logs),
                        const SizedBox(height: AppTheme.spaceLG),
                      ]),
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
// Today's adherence card
// ---------------------------------------------------------------------------

class _TodayAdherenceCard extends StatelessWidget {
  final NutritionLoaded state;
  final VoidCallback onLogTap;

  const _TodayAdherenceCard({
    required this.state,
    required this.onLogTap,
  });

  @override
  Widget build(BuildContext context) {
    final today = state.todayLog;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          children: [
            Text(
              'Adherencia Hoy',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            if (today == null) ...[
              const Icon(
                Icons.restaurant_outlined,
                size: 48,
                color: AppTheme.textDisabled,
              ),
              const SizedBox(height: AppTheme.spaceSM),
              Text(
                'No has registrado tu nutricion de hoy.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: AppTheme.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spaceMD),
              FilledButton.icon(
                icon: const Icon(Icons.add_circle_outline),
                label: const Text('Registrar hoy'),
                onPressed: state.isLogging ? null : onLogTap,
              ),
            ] else ...[
              SizedBox(
                width: 100,
                height: 100,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    CircularProgressIndicator(
                      value: today.adherencePercent / 100,
                      strokeWidth: 12,
                      backgroundColor: AppTheme.surfaceVariant,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        today.adherencePercent >= 80
                            ? AppTheme.riskLow
                            : today.adherencePercent >= 50
                                ? AppTheme.riskMedium
                                : AppTheme.riskHigh,
                      ),
                    ),
                    Text(
                      '${today.adherencePercent}%',
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTheme.spaceSM),
              Text(
                '${today.mealsLogged} de ${today.targetMeals} comidas',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 14,
                  color: AppTheme.textSecondary,
                ),
              ),
              if (today.observations != null &&
                  today.observations!.isNotEmpty) ...[
                const SizedBox(height: AppTheme.spaceXS),
                Text(
                  today.observations!,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    color: AppTheme.textSecondary,
                    fontStyle: FontStyle.italic,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7-day bar chart
// ---------------------------------------------------------------------------

class _WeeklyBarChart extends StatelessWidget {
  final List<NutritionLogEntity> logs;

  const _WeeklyBarChart({required this.logs});

  Color _barColor(int adherence) {
    if (adherence >= 80) return AppTheme.riskLow;
    if (adherence >= 50) return AppTheme.riskMedium;
    return AppTheme.riskHigh;
  }

  @override
  Widget build(BuildContext context) {
    // Build chart from the past 7 days, oldest first (for L→R display)
    final cutoff = DateTime.now().subtract(const Duration(days: 6));
    final days = List.generate(7, (i) {
      final day = cutoff.add(Duration(days: i));
      return DateTime(day.year, day.month, day.day);
    });

    final logMap = <DateTime, NutritionLogEntity>{};
    for (final l in logs) {
      final key = DateTime(l.logDate.year, l.logDate.month, l.logDate.day);
      logMap[key] = l;
    }

    final shortDays = ['Lu', 'Ma', 'Mi', 'Ju', 'Vi', 'Sa', 'Do'];

    final groups = days.asMap().entries.map((entry) {
      final i = entry.key;
      final day = entry.value;
      final log = logMap[day];
      final value = log?.adherencePercent.toDouble() ?? 0.0;
      return BarChartGroupData(
        x: i,
        barRods: [
          BarChartRodData(
            toY: value,
            color: log != null ? _barColor(log.adherencePercent) : AppTheme.surfaceVariant,
            width: 18,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(4),
            ),
          ),
        ],
      );
    }).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ultimos 7 dias',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceMD),
            SizedBox(
              height: 160,
              child: BarChart(
                BarChartData(
                  maxY: 100,
                  minY: 0,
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
                        getTitlesWidget: (val, _) {
                          final i = val.toInt();
                          if (i < 0 || i >= days.length) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            shortDays[days[i].weekday - 1],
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
                        reservedSize: 32,
                        interval: 25,
                        getTitlesWidget: (val, _) => Text(
                          '${val.toInt()}%',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ),
                    ),
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    enabled: true,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipColor: (_) => AppTheme.darkCharcoal,
                      getTooltipItem: (group, groupIndex, rod, rodIndex) {
                        return BarTooltipItem(
                          '${rod.toY.toInt()}%',
                          const TextStyle(
                            color: Colors.white,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        );
                      },
                    ),
                  ),
                  barGroups: groups,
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
// Recent logs list
// ---------------------------------------------------------------------------

class _RecentLogsList extends StatelessWidget {
  final List<NutritionLogEntity> logs;

  const _RecentLogsList({required this.logs});

  @override
  Widget build(BuildContext context) {
    if (logs.isEmpty) return const SizedBox.shrink();

    final sorted = [...logs]
      ..sort((a, b) => b.logDate.compareTo(a.logDate));
    final recent = sorted.take(10).toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Ultimas entradas',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            ...recent.map((log) => _LogRow(log: log)),
          ],
        ),
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  final NutritionLogEntity log;

  const _LogRow({required this.log});

  @override
  Widget build(BuildContext context) {
    final color = log.adherencePercent >= 80
        ? AppTheme.riskLow
        : log.adherencePercent >= 50
            ? AppTheme.riskMedium
            : AppTheme.riskHigh;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 80,
            child: Text(
              DateFormat('dd/MM').format(log.logDate),
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: AppTheme.borderRadiusSM,
              child: LinearProgressIndicator(
                value: log.adherencePercent / 100,
                minHeight: 8,
                backgroundColor: AppTheme.surfaceVariant,
                valueColor: AlwaysStoppedAnimation<Color>(color),
              ),
            ),
          ),
          const SizedBox(width: AppTheme.spaceSM),
          SizedBox(
            width: 42,
            child: Text(
              '${log.adherencePercent}%',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: AppTheme.spaceXS),
          SizedBox(
            width: 52,
            child: Text(
              '${log.mealsLogged}/${log.targetMeals} com.',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Log bottom sheet
// ---------------------------------------------------------------------------

class _LogBottomSheet extends StatefulWidget {
  final String patientId;

  const _LogBottomSheet({required this.patientId});

  @override
  State<_LogBottomSheet> createState() => _LogBottomSheetState();
}

class _LogBottomSheetState extends State<_LogBottomSheet> {
  double _adherence = 80;
  int _meals = 5;
  final _observationsController = TextEditingController();

  @override
  void dispose() {
    _observationsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<NutritionCubit, NutritionState>(
      listener: (context, state) {
        if (state is NutritionLoaded && !state.isLogging) {
          Navigator.of(context).pop();
        } else if (state is NutritionError) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.message),
              backgroundColor: AppTheme.error,
            ),
          );
          Navigator.of(context).pop();
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLG),
          ),
        ),
        padding: EdgeInsets.only(
          left: AppTheme.spaceMD,
          right: AppTheme.spaceMD,
          top: AppTheme.spaceMD,
          bottom: MediaQuery.of(context).viewInsets.bottom +
              AppTheme.spaceLG,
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
            Text(
              'Registrar nutricion de hoy',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppTheme.spaceMD),

            // Adherence slider
            Text(
              'Adherencia al plan: ${_adherence.round()}%',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            Slider(
              value: _adherence,
              min: 0,
              max: 100,
              divisions: 20,
              label: '${_adherence.round()}%',
              activeColor: _adherence >= 80
                  ? AppTheme.riskLow
                  : _adherence >= 50
                      ? AppTheme.riskMedium
                      : AppTheme.riskHigh,
              onChanged: (v) => setState(() => _adherence = v),
            ),

            // Meals counter
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              'Comidas del dia',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: AppTheme.spaceSM),
            Row(
              children: [
                IconButton.filled(
                  icon: const Icon(Icons.remove),
                  onPressed: _meals > 0
                      ? () => setState(() => _meals--)
                      : null,
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.surfaceVariant,
                    foregroundColor: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: AppTheme.spaceSM),
                Text(
                  '$_meals',
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: AppTheme.spaceSM),
                IconButton.filled(
                  icon: const Icon(Icons.add),
                  onPressed: _meals < 10
                      ? () => setState(() => _meals++)
                      : null,
                  style: IconButton.styleFrom(
                    backgroundColor: AppTheme.primary,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(width: AppTheme.spaceSM),
                Text(
                  'de 6 recomendadas',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),

            // Observations
            const SizedBox(height: AppTheme.spaceMD),
            TextFormField(
              controller: _observationsController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Observaciones (opcional)',
                hintText: 'Ej. Tuve nauseas al almuerzo...',
              ),
            ),

            const SizedBox(height: AppTheme.spaceMD),

            // Save button
            BlocBuilder<NutritionCubit, NutritionState>(
              builder: (context, state) {
                final isLogging =
                    state is NutritionLoaded && state.isLogging;
                return SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    onPressed: isLogging
                        ? null
                        : () {
                            context.read<NutritionCubit>().logToday(
                                  widget.patientId,
                                  adherencePercent: _adherence.round(),
                                  mealsLogged: _meals,
                                  observations: _observationsController
                                          .text
                                          .trim()
                                          .isEmpty
                                      ? null
                                      : _observationsController.text
                                          .trim(),
                                );
                          },
                    child: isLogging
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Guardar'),
                  ),
                );
              },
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

// ---------------------------------------------------------------------------
// Today's meal entries section (Phase 6)
// ---------------------------------------------------------------------------

class _TodayMealsSection extends StatelessWidget {
  final List<MealEntryEntity> entries;
  final bool isAddingMeal;
  final VoidCallback onAddTap;

  const _TodayMealsSection({
    required this.entries,
    required this.isAddingMeal,
    required this.onAddTap,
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Comidas de hoy',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                FilledButton.tonalIcon(
                  icon: isAddingMeal
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.add, size: 16),
                  label: const Text('Registrar'),
                  onPressed: isAddingMeal ? null : onAddTap,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceMD, vertical: 8),
                    textStyle: const TextStyle(
                        fontFamily: 'Inter', fontSize: 13),
                  ),
                ),
              ],
            ),
            if (entries.isEmpty) ...[
              const SizedBox(height: AppTheme.spaceMD),
              Center(
                child: Text(
                  'Aun no has registrado comidas hoy.',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: AppTheme.textDisabled),
                ),
              ),
              const SizedBox(height: AppTheme.spaceSM),
            ] else ...[
              const SizedBox(height: AppTheme.spaceSM),
              ...entries.map((e) => _MealEntryTile(entry: e)),
            ],
          ],
        ),
      ),
    );
  }
}

class _MealEntryTile extends StatelessWidget {
  final MealEntryEntity entry;

  const _MealEntryTile({required this.entry});

  IconData get _mealIcon {
    return switch (entry.mealType) {
      'BREAKFAST' => Icons.free_breakfast_outlined,
      'MID_MORNING' => Icons.coffee_outlined,
      'LUNCH' => Icons.lunch_dining_outlined,
      'AFTERNOON' => Icons.local_cafe_outlined,
      'DINNER' => Icons.dinner_dining_outlined,
      _ => Icons.restaurant_outlined,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppTheme.primaryContainer,
              borderRadius: AppTheme.borderRadiusSM,
            ),
            child: Icon(_mealIcon, size: 18, color: AppTheme.primaryDark),
          ),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.foodName,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  entry.quantity != null && entry.quantity!.isNotEmpty
                      ? '${entry.mealTypeLabel} · ${entry.quantity}'
                      : entry.mealTypeLabel,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    color: AppTheme.textSecondary,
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
// Add meal bottom sheet (Phase 6)
// ---------------------------------------------------------------------------

class _AddMealBottomSheet extends StatefulWidget {
  final String patientId;

  const _AddMealBottomSheet({required this.patientId});

  @override
  State<_AddMealBottomSheet> createState() => _AddMealBottomSheetState();
}

class _AddMealBottomSheetState extends State<_AddMealBottomSheet> {
  String _selectedMealType = 'BREAKFAST';
  final _foodController = TextEditingController();
  final _quantityController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _foodController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<NutritionCubit, NutritionState>(
      listenWhen: (prev, curr) =>
          prev is NutritionLoaded &&
          curr is NutritionLoaded &&
          !curr.isAddingMeal &&
          (prev as NutritionLoaded).mealEntries.length <
              (curr as NutritionLoaded).mealEntries.length,
      listener: (context, state) {
        Navigator.of(context).pop();
      },
      child: Container(
        decoration: const BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusLG),
          ),
        ),
        padding: EdgeInsets.only(
          left: AppTheme.spaceMD,
          right: AppTheme.spaceMD,
          top: AppTheme.spaceMD,
          bottom:
              MediaQuery.of(context).viewInsets.bottom + AppTheme.spaceLG,
        ),
        child: SingleChildScrollView(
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
              Text(
                'Registrar comida',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: AppTheme.spaceMD),

              // Meal type selector
              Text(
                'Momento del dia',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: AppTheme.spaceSM),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _kMealTypes.map(((String val, String label) pair) {
                  final selected = _selectedMealType == pair.$1;
                  return ChoiceChip(
                    label: Text(pair.$2),
                    selected: selected,
                    onSelected: (_) =>
                        setState(() => _selectedMealType = pair.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: AppTheme.spaceMD),

              // Food name
              TextFormField(
                controller: _foodController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Alimento o plato *',
                  hintText: 'Ej. Pollo a la plancha, Ensalada...',
                ),
              ),
              const SizedBox(height: AppTheme.spaceSM),

              // Quantity
              TextFormField(
                controller: _quantityController,
                decoration: const InputDecoration(
                  labelText: 'Cantidad (opcional)',
                  hintText: 'Ej. 150g, 1 taza...',
                ),
              ),
              const SizedBox(height: AppTheme.spaceSM),

              // Notes
              TextFormField(
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Nota (opcional)',
                  hintText: 'Ej. Muy salado, comí poco...',
                ),
              ),
              const SizedBox(height: AppTheme.spaceMD),

              // Save button
              BlocBuilder<NutritionCubit, NutritionState>(
                builder: (context, state) {
                  final isLoading = state is NutritionLoaded &&
                      state.isAddingMeal;
                  return SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      onPressed: isLoading ||
                              _foodController.text.trim().isEmpty
                          ? null
                          : () {
                              context.read<NutritionCubit>().addMealEntry(
                                    widget.patientId,
                                    mealType: _selectedMealType,
                                    foodName: _foodController.text.trim(),
                                    quantity: _quantityController.text
                                            .trim()
                                            .isEmpty
                                        ? null
                                        : _quantityController.text.trim(),
                                    notes: _notesController.text.trim().isEmpty
                                        ? null
                                        : _notesController.text.trim(),
                                  );
                            },
                      child: isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Guardar comida'),
                    ),
                  );
                },
              ),
            ],
          ),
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
                Expanded(child: Text(message)),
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
