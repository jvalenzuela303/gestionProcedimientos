import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../shared/widgets/multi_center_selector.dart';

// ---------------------------------------------------------------------------
// Inline data models — replace with domain entities from repository layer
// ---------------------------------------------------------------------------

class AnalyticsKpi {
  final String label;
  final String value;
  final String? trend; // e.g. "+2.3%"
  final bool trendPositive;
  final IconData icon;

  const AnalyticsKpi({
    required this.label,
    required this.value,
    this.trend,
    required this.trendPositive,
    required this.icon,
  });
}

class CriticalPatient {
  final String id;
  final String name;
  final int riskScore;
  final String riskLevel;
  final int daysSinceLastCheckin;

  const CriticalPatient({
    required this.id,
    required this.name,
    required this.riskScore,
    required this.riskLevel,
    required this.daysSinceLastCheckin,
  });
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

/// Doctor analytics dashboard (Phase 4).
///
/// Sections:
/// 1. Multi-center selector (top of screen).
/// 2. KPI cards: conversion rate, post-op retention, abandonment rate.
/// 3. Bar chart: surgeries per month (last 6 months).
/// 4. Line chart: abandonment rate trend.
/// 5. Table: top patients at critical risk.
///
/// TODO: Inject AnalyticsRepository and remove stub data.
class DoctorAnalyticsScreen extends StatefulWidget {
  const DoctorAnalyticsScreen({super.key});

  @override
  State<DoctorAnalyticsScreen> createState() => _DoctorAnalyticsScreenState();
}

class _DoctorAnalyticsScreenState extends State<DoctorAnalyticsScreen> {
  // Mock centers — replace with doctor profile from repository.
  final List<ClinicalCenter> _centers = const [
    ClinicalCenter(
        id: 'c1', name: 'Clínica Bariátrica Norte', city: 'Santiago'),
    ClinicalCenter(
        id: 'c2', name: 'Hospital Central Sur', city: 'Concepción'),
  ];

  String _selectedCenterId = 'c1';

  // Mock KPIs.
  final List<AnalyticsKpi> _kpis = const [
    AnalyticsKpi(
      label: 'Conversion evaluacion→cirugia',
      value: '73%',
      trend: '+4.2%',
      trendPositive: true,
      icon: Icons.trending_up_rounded,
    ),
    AnalyticsKpi(
      label: 'Retencion postoperatoria',
      value: '88%',
      trend: '-1.1%',
      trendPositive: false,
      icon: Icons.people_outline_rounded,
    ),
    AnalyticsKpi(
      label: 'Tasa de abandono',
      value: '12%',
      trend: '-2.3%',
      trendPositive: true, // Lower abandonment = positive.
      icon: Icons.exit_to_app_rounded,
    ),
  ];

  // Mock surgeries per month keyed by center id.
  // Index 0 = oldest month, index 5 = current month.
  // TODO: Replace with repository call when backend endpoint is available.
  static const Map<String, List<double>> _surgeriesByCenter = {
    'c1': [14, 18, 12, 22, 19, 25],
    'c2': [8,  11, 9,  13, 10, 15],
  };

  /// Returns the 6-month series for the currently selected center.
  List<double> get _surgeriesValues =>
      _surgeriesByCenter[_selectedCenterId] ?? _surgeriesByCenter.values.first;

  List<BarChartGroupData> get _surgeriesData =>
      List.generate(_surgeriesValues.length, (i) => _bar(i, _surgeriesValues[i]));

  /// Cirugías del mes en curso para el centro seleccionado.
  int get _surgeriesThisMonth => _surgeriesValues.last.toInt();

  /// Variación absoluta vs mes anterior.
  int get _surgeriesDelta =>
      _surgeriesValues.last.toInt() - _surgeriesValues[_surgeriesValues.length - 2].toInt();

  String get _surgeriesDeltaLabel {
    final d = _surgeriesDelta;
    return d >= 0 ? '+$d vs mes anterior' : '$d vs mes anterior';
  }

  bool get _surgeriesDeltaPositive => _surgeriesDelta >= 0;

  // Mock abandonment rate trend.
  final List<FlSpot> _abandonmentSpots = const [
    FlSpot(0, 18),
    FlSpot(1, 17),
    FlSpot(2, 15),
    FlSpot(3, 14),
    FlSpot(4, 13),
    FlSpot(5, 12),
  ];

  // Mock critical patients.
  final List<CriticalPatient> _criticalPatients = const [
    CriticalPatient(
      id: 'p1',
      name: 'A. Herrera',
      riskScore: 88,
      riskLevel: 'CRITICO',
      daysSinceLastCheckin: 12,
    ),
    CriticalPatient(
      id: 'p2',
      name: 'M. Torres',
      riskScore: 79,
      riskLevel: 'ALTO',
      daysSinceLastCheckin: 8,
    ),
    CriticalPatient(
      id: 'p3',
      name: 'R. Gutierrez',
      riskScore: 76,
      riskLevel: 'ALTO',
      daysSinceLastCheckin: 5,
    ),
    CriticalPatient(
      id: 'p4',
      name: 'L. Morales',
      riskScore: 71,
      riskLevel: 'ALTO',
      daysSinceLastCheckin: 4,
    ),
  ];

  static BarChartGroupData _bar(int x, double y) {
    return BarChartGroupData(
      x: x,
      barRods: [
        BarChartRodData(
          toY: y,
          color: const Color(0xFF6366F1),
          width: 22,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
        ),
      ],
    );
  }

  final List<String> _monthLabels = () {
    final now = DateTime.now();
    return List.generate(6, (i) {
      final d = DateTime(now.year, now.month - 5 + i);
      return DateFormat('MMM', 'es').format(d);
    });
  }();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: _buildAppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _buildMonthSurgeriesHero(),
          const SizedBox(height: 12),
          _buildKpiRow(),
          const SizedBox(height: 20),
          _buildSurgeriesChart(),
          const SizedBox(height: 16),
          _buildAbandonmentChart(),
          const SizedBox(height: 16),
          _buildCriticalPatientsTable(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF0F172A),
      foregroundColor: Colors.white,
      title: const Text(
        'Analitica del centro',
        style: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: 18,
        ),
      ),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: MultiCenterSelector(
            centers: _centers,
            initialCenterId: _selectedCenterId,
            onCenterSelected: (center) {
              setState(() => _selectedCenterId = center.id);
              // TODO: Reload analytics for the selected center.
            },
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Hero: cirugías del mes actual
  // ---------------------------------------------------------------------------

  Widget _buildMonthSurgeriesHero() {
    final now = DateTime.now();
    final monthName = DateFormat('MMMM yyyy', 'es').format(now);
    final deltaColor = _surgeriesDeltaPositive
        ? const Color(0xFF22C55E)
        : const Color(0xFFEF4444);
    final deltaIcon = _surgeriesDeltaPositive
        ? Icons.arrow_upward_rounded
        : Icons.arrow_downward_rounded;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4F46E5).withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          // Icono
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.medical_services_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          // Textos
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cirugías en ${monthName[0].toUpperCase()}${monthName.substring(1)}',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$_surgeriesThisMonth',
                      style: const TextStyle(
                        color: Colors.white,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w800,
                        fontSize: 42,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'cirugías',
                      style: TextStyle(
                        color: Colors.white70,
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(deltaIcon, color: deltaColor, size: 14),
                    const SizedBox(width: 3),
                    Text(
                      _surgeriesDeltaLabel,
                      style: TextStyle(
                        color: deltaColor,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Mini sparkline de los últimos 3 meses
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'Últimos 3 m.',
                style: TextStyle(
                  color: Colors.white54,
                  fontFamily: 'Inter',
                  fontSize: 10,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(3, (i) {
                  final val = _surgeriesValues[_surgeriesValues.length - 3 + i];
                  final maxVal = _surgeriesValues
                      .sublist(_surgeriesValues.length - 3)
                      .reduce((a, b) => a > b ? a : b);
                  final barH = (val / maxVal) * 36;
                  final isLast = i == 2;
                  return Padding(
                    padding: const EdgeInsets.only(left: 4),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          val.toInt().toString(),
                          style: TextStyle(
                            color: isLast
                                ? Colors.white
                                : Colors.white54,
                            fontFamily: 'Inter',
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Container(
                          width: 18,
                          height: barH,
                          decoration: BoxDecoration(
                            color: isLast
                                ? Colors.white
                                : Colors.white.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _monthLabels[_monthLabels.length - 3 + i]
                              .substring(0, 3),
                          style: const TextStyle(
                            color: Colors.white54,
                            fontFamily: 'Inter',
                            fontSize: 9,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // KPI cards
  // ---------------------------------------------------------------------------

  Widget _buildKpiRow() {
    return Column(
      children: _kpis.map((kpi) => _buildKpiCard(kpi)).toList(),
    );
  }

  Widget _buildKpiCard(AnalyticsKpi kpi) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF6366F1).withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(kpi.icon, color: const Color(0xFF818CF8), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              kpi.label,
              style: const TextStyle(
                color: Color(0xFF94A3B8),
                fontFamily: 'Inter',
                fontSize: 13,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                kpi.value,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                ),
              ),
              if (kpi.trend != null)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      kpi.trendPositive
                          ? Icons.arrow_drop_up_rounded
                          : Icons.arrow_drop_down_rounded,
                      color: kpi.trendPositive
                          ? const Color(0xFF22C55E)
                          : const Color(0xFFEF4444),
                      size: 18,
                    ),
                    Text(
                      kpi.trend!,
                      style: TextStyle(
                        color: kpi.trendPositive
                            ? const Color(0xFF22C55E)
                            : const Color(0xFFEF4444),
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Surgeries bar chart
  // ---------------------------------------------------------------------------

  Widget _buildSurgeriesChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Cirugias por mes',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Ultimos 6 meses',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontFamily: 'Inter',
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                maxY: 30,
                barGroups: _surgeriesData,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 10,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: const Color(0xFF334155),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (val, _) {
                        final i = val.toInt();
                        if (i < 0 || i >= _monthLabels.length) {
                          return const SizedBox.shrink();
                        }
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            _monthLabels[i],
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 11,
                              fontFamily: 'Inter',
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 28,
                      interval: 10,
                      getTitlesWidget: (val, _) => Text(
                        val.toInt().toString(),
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 10,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                barTouchData: BarTouchData(
                  enabled: true,
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (group) => const Color(0xFF334155),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${rod.toY.toInt()} cirugias',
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Abandonment trend line chart
  // ---------------------------------------------------------------------------

  Widget _buildAbandonmentChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Evolucion tasa de abandono',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Porcentaje mensual de abandono de tratamiento',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontFamily: 'Inter',
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 140,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: 25,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 5,
                  getDrawingHorizontalLine: (_) => FlLine(
                    color: const Color(0xFF334155),
                    strokeWidth: 1,
                  ),
                ),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 30,
                      interval: 5,
                      getTitlesWidget: (val, _) => Text(
                        '${val.toInt()}%',
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 10,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (val, _) {
                        final i = val.toInt();
                        if (i < 0 || i >= _monthLabels.length) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          _monthLabels[i],
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 10,
                            fontFamily: 'Inter',
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: _abandonmentSpots,
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: const Color(0xFFEF4444),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (_, __, ___, ____) =>
                          FlDotCirclePainter(
                        radius: 4,
                        color: const Color(0xFFEF4444),
                        strokeWidth: 2,
                        strokeColor: const Color(0xFF0F172A),
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFFEF4444).withValues(alpha: 0.08),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Critical patients table
  // ---------------------------------------------------------------------------

  Widget _buildCriticalPatientsTable() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pacientes en riesgo critico',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  '${_criticalPatients.length}',
                  style: const TextStyle(
                    color: Color(0xFFEF4444),
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Table header.
          Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: const [
                Expanded(
                  flex: 3,
                  child: Text(
                    'Paciente',
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Score',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Inactivo',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      color: Color(0xFF64748B),
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Divider(color: Color(0xFF334155)),
          ..._criticalPatients
              .map((p) => _buildPatientRow(p)),
        ],
      ),
    );
  }

  Widget _buildPatientRow(CriticalPatient patient) {
    final levelColor = patient.riskLevel == 'CRITICO'
        ? const Color(0xFFEF4444)
        : const Color(0xFFF97316);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: levelColor.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      patient.name.substring(0, 1),
                      style: TextStyle(
                        color: levelColor,
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        patient.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: levelColor.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          patient.riskLevel,
                          style: TextStyle(
                            color: levelColor,
                            fontFamily: 'Inter',
                            fontWeight: FontWeight.w700,
                            fontSize: 9,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Center(
              child: Text(
                '${patient.riskScore}/100',
                style: TextStyle(
                  color: levelColor,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          Expanded(
            flex: 2,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(
                  Icons.access_time_rounded,
                  color: Color(0xFF64748B),
                  size: 13,
                ),
                const SizedBox(width: 4),
                Text(
                  '${patient.daysSinceLastCheckin}d',
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontFamily: 'Inter',
                    fontSize: 12,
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
