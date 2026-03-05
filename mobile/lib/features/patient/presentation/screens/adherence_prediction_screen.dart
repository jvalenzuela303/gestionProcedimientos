import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// ---------------------------------------------------------------------------
// Domain models (inline stubs — replace with DI from adherence repository)
// ---------------------------------------------------------------------------

enum AdherenceRiskLevel {
  bajo,
  medio,
  alto,
  critico;

  String get label {
    switch (this) {
      case AdherenceRiskLevel.bajo:
        return 'BAJO';
      case AdherenceRiskLevel.medio:
        return 'MEDIO';
      case AdherenceRiskLevel.alto:
        return 'ALTO';
      case AdherenceRiskLevel.critico:
        return 'CRITICO';
    }
  }

  Color get color {
    switch (this) {
      case AdherenceRiskLevel.bajo:
        return const Color(0xFF22C55E);
      case AdherenceRiskLevel.medio:
        return const Color(0xFFF59E0B);
      case AdherenceRiskLevel.alto:
        return const Color(0xFFF97316);
      case AdherenceRiskLevel.critico:
        return const Color(0xFFEF4444);
    }
  }

  static AdherenceRiskLevel fromScore(int score) {
    if (score < 25) return AdherenceRiskLevel.bajo;
    if (score < 50) return AdherenceRiskLevel.medio;
    if (score < 75) return AdherenceRiskLevel.alto;
    return AdherenceRiskLevel.critico;
  }
}

class AdherenceFactor {
  final String name;
  final double weight; // 0.0–1.0 contribution to final score.
  final bool isNegative; // true = increases risk, false = decreases risk.
  final String description;

  const AdherenceFactor({
    required this.name,
    required this.weight,
    required this.isNegative,
    required this.description,
  });
}

class AdherenceScoreSnapshot {
  final int riskScore; // 0–100.
  final AdherenceRiskLevel riskLevel;
  final List<AdherenceFactor> factors;
  final DateTime calculatedAt;

  const AdherenceScoreSnapshot({
    required this.riskScore,
    required this.riskLevel,
    required this.factors,
    required this.calculatedAt,
  });
}

// ---------------------------------------------------------------------------
// Screen
// ---------------------------------------------------------------------------

/// Adherence prediction screen (Phase 4).
///
/// Displays:
/// 1. Gauge chart (0–100 risk score) using [fl_chart] RadialBarChart.
/// 2. Risk level badge with color coding.
/// 3. Breakdown of contributing factors as a horizontal bar chart.
/// 4. Contextual CTA based on risk level.
/// 5. Score history trend line chart.
///
/// Data source: backend ML model results stored in [AdherenceScoresTable].
/// TODO: Inject AdherenceRepository and replace mock data.
class AdherencePredictionScreen extends StatefulWidget {
  final String patientId;

  const AdherencePredictionScreen({
    super.key,
    required this.patientId,
  });

  @override
  State<AdherencePredictionScreen> createState() =>
      _AdherencePredictionScreenState();
}

class _AdherencePredictionScreenState
    extends State<AdherencePredictionScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _gaugeController;
  late Animation<double> _gaugeAnimation;

  // Mock data — replace with repository call.
  final AdherenceScoreSnapshot _currentScore = AdherenceScoreSnapshot(
    riskScore: 42,
    riskLevel: AdherenceRiskLevel.medio,
    factors: const [
      AdherenceFactor(
        name: 'Racha de check-ins',
        weight: 0.35,
        isNegative: false,
        description: '5 dias consecutivos de seguimiento',
      ),
      AdherenceFactor(
        name: 'Asistencia a citas',
        weight: 0.28,
        isNegative: false,
        description: '80% de citas asistidas en los ultimos 3 meses',
      ),
      AdherenceFactor(
        name: 'Dias sin check-in',
        weight: 0.22,
        isNegative: true,
        description: '2 periodos sin actividad de mas de 3 dias',
      ),
      AdherenceFactor(
        name: 'Tendencia de peso',
        weight: 0.15,
        isNegative: true,
        description: 'Estancamiento de peso en las ultimas 4 semanas',
      ),
    ],
    calculatedAt: DateTime(2024, 1, 1), // Placeholder — replace with repository data
  );

  final List<AdherenceScoreSnapshot> _history = const [];

  // Generates mock score history for the trend chart.
  List<FlSpot> get _historySpots {
    final mockScores = [68, 62, 55, 48, 50, 44, 42];
    return List.generate(
      mockScores.length,
      (i) => FlSpot(i.toDouble(), mockScores[i].toDouble()),
    );
  }

  @override
  void initState() {
    super.initState();
    _gaugeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _gaugeAnimation = CurvedAnimation(
      parent: _gaugeController,
      curve: Curves.easeOutCubic,
    );
    _gaugeController.forward();
  }

  @override
  void dispose() {
    _gaugeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        title: const Text(
          'Prediccion de adherencia',
          style: TextStyle(
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Actualizar',
            onPressed: () {
              _gaugeController.forward(from: 0);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          _buildGaugeCard(),
          const SizedBox(height: 16),
          _buildCtaCard(),
          const SizedBox(height: 16),
          _buildFactorsCard(),
          const SizedBox(height: 16),
          _buildHistoryChart(),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Gauge card
  // ---------------------------------------------------------------------------

  Widget _buildGaugeCard() {
    final level = _currentScore.riskLevel;
    final score = _currentScore.riskScore;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: level.color.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Column(
        children: [
          SizedBox(
            height: 180,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Gauge arc using AnimatedBuilder + CustomPaint.
                AnimatedBuilder(
                  animation: _gaugeAnimation,
                  builder: (_, __) => CustomPaint(
                    size: const Size(180, 180),
                    painter: _GaugePainter(
                      progress: (score / 100.0) * _gaugeAnimation.value,
                      riskColor: level.color,
                    ),
                  ),
                ),
                // Center text.
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _gaugeAnimation,
                      builder: (_, __) => Text(
                        '${(score * _gaugeAnimation.value).round()}',
                        style: TextStyle(
                          color: level.color,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                          fontSize: 48,
                        ),
                      ),
                    ),
                    const Text(
                      'RIESGO',
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: level.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              'RIESGO ${level.label}',
              style: TextStyle(
                color: level.color,
                fontFamily: 'Inter',
                fontWeight: FontWeight.w800,
                fontSize: 16,
                letterSpacing: 1.5,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Calculado: ${DateFormat('d MMM yyyy, HH:mm', 'es').format(DateTime.now())}',
            style: const TextStyle(
              color: Color(0xFF475569),
              fontFamily: 'Inter',
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // CTA card
  // ---------------------------------------------------------------------------

  Widget _buildCtaCard() {
    final (icon, title, subtitle, buttonLabel, buttonColor) =
        _ctaForLevel(_currentScore.riskLevel);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, color: _currentScore.riskLevel.color, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontFamily: 'Inter',
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 36,
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  (IconData, String, String, String, Color) _ctaForLevel(
      AdherenceRiskLevel level) {
    switch (level) {
      case AdherenceRiskLevel.bajo:
        return (
          Icons.emoji_events_rounded,
          'Lo estas haciendo muy bien',
          'Sigue con tus check-ins diarios. Tu progreso es excelente.',
          'Ver mis logros',
          const Color(0xFF22C55E),
        );
      case AdherenceRiskLevel.medio:
        return (
          Icons.calendar_today_rounded,
          'Recuerda tu proxima cita',
          'Mantener tus citas programadas reduce el riesgo de abandono.',
          'Ver mis citas',
          const Color(0xFFF59E0B),
        );
      case AdherenceRiskLevel.alto:
        return (
          Icons.warning_amber_rounded,
          'Tu coordinadora puede ayudarte',
          'Hay factores que estan aumentando tu riesgo. No estas solo/a.',
          'Contactar coordinadora',
          const Color(0xFFF97316),
        );
      case AdherenceRiskLevel.critico:
        return (
          Icons.emergency_rounded,
          'Requiere atencion inmediata',
          'Tu equipo clinico ha sido notificado. Por favor responde al contacto.',
          'Llamar ahora',
          const Color(0xFFEF4444),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Contributing factors
  // ---------------------------------------------------------------------------

  Widget _buildFactorsCard() {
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
            'Factores que influyen en tu score',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          ..._currentScore.factors.map((factor) => _buildFactorRow(factor)),
        ],
      ),
    );
  }

  Widget _buildFactorRow(AdherenceFactor factor) {
    final barColor = factor.isNegative
        ? const Color(0xFFEF4444)
        : const Color(0xFF22C55E);

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                factor.isNegative
                    ? Icons.trending_up_rounded
                    : Icons.trending_down_rounded,
                color: barColor,
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  factor.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              Text(
                '${(factor.weight * 100).round()}%',
                style: TextStyle(
                  color: barColor,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            factor.description,
            style: const TextStyle(
              color: Color(0xFF64748B),
              fontFamily: 'Inter',
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: factor.weight,
              backgroundColor: const Color(0xFF334155),
              color: barColor,
              minHeight: 6,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // History trend chart
  // ---------------------------------------------------------------------------

  Widget _buildHistoryChart() {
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
            'Historial de riesgo (7 semanas)',
            style: TextStyle(
              color: Colors.white,
              fontFamily: 'Inter',
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Una tendencia a la baja indica mejora en adherencia',
            style: TextStyle(
              color: Color(0xFF64748B),
              fontFamily: 'Inter',
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: 100,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 25,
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
                      interval: 25,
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
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      interval: 1,
                      getTitlesWidget: (val, _) {
                        final labels = ['S1', 'S2', 'S3', 'S4', 'S5', 'S6', 'Hoy'];
                        final index = val.toInt();
                        if (index < 0 || index >= labels.length) {
                          return const SizedBox.shrink();
                        }
                        return Text(
                          labels[index],
                          style: const TextStyle(
                            color: Color(0xFF475569),
                            fontSize: 10,
                            fontFamily: 'Inter',
                          ),
                        );
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: _historySpots,
                    isCurved: true,
                    curveSmoothness: 0.35,
                    color: const Color(0xFF6366F1),
                    barWidth: 3,
                    isStrokeCapRound: true,
                    dotData: FlDotData(
                      show: true,
                      getDotPainter: (spot, _, __, ___) =>
                          FlDotCirclePainter(
                        radius: 4,
                        color: const Color(0xFF6366F1),
                        strokeWidth: 2,
                        strokeColor: const Color(0xFF0F172A),
                      ),
                    ),
                    belowBarData: BarAreaData(
                      show: true,
                      color: const Color(0xFF6366F1).withValues(alpha: 0.1),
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
}

// ---------------------------------------------------------------------------
// Gauge painter
// ---------------------------------------------------------------------------

/// Renders a semicircular gauge arc from left to right.
/// The arc sweeps 180 degrees (pi radians) representing 0–100 risk.
class _GaugePainter extends CustomPainter {
  final double progress; // 0.0 – 1.0
  final Color riskColor;

  static const double _startAngle = math.pi; // 180 degrees (left)
  static const double _sweepTotal = math.pi; // 180 degrees (right)

  _GaugePainter({required this.progress, required this.riskColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.75);
    final radius = size.width * 0.42;
    const strokeWidth = 18.0;

    // Background arc.
    final bgPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      _startAngle,
      _sweepTotal,
      false,
      bgPaint,
    );

    // Risk zone ticks (25, 50, 75).
    final tickPaint = Paint()
      ..color = const Color(0xFF1E293B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    for (final pct in [0.25, 0.5, 0.75]) {
      final angle = _startAngle + _sweepTotal * pct;
      final outerPoint = Offset(
        center.dx + (radius + strokeWidth / 2) * math.cos(angle),
        center.dy + (radius + strokeWidth / 2) * math.sin(angle),
      );
      final innerPoint = Offset(
        center.dx + (radius - strokeWidth / 2) * math.cos(angle),
        center.dy + (radius - strokeWidth / 2) * math.sin(angle),
      );
      canvas.drawLine(innerPoint, outerPoint, tickPaint);
    }

    // Progress arc.
    if (progress > 0.005) {
      final progressPaint = Paint()
        ..shader = SweepGradient(
          startAngle: _startAngle,
          endAngle: _startAngle + _sweepTotal * progress,
          colors: [
            const Color(0xFF22C55E),
            const Color(0xFFF59E0B),
            riskColor,
          ],
          stops: const [0.0, 0.5, 1.0],
          transform: GradientRotation(_startAngle),
        ).createShader(
            Rect.fromCircle(center: center, radius: radius))
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        _startAngle,
        _sweepTotal * progress,
        false,
        progressPaint,
      );
    }

    // Needle.
    final needleAngle = _startAngle + _sweepTotal * progress;
    final needleEnd = Offset(
      center.dx + (radius) * math.cos(needleAngle),
      center.dy + (radius) * math.sin(needleAngle),
    );
    final needlePaint = Paint()
      ..color = riskColor
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(center, needleEnd, needlePaint);

    // Center dot.
    canvas.drawCircle(center, 6, Paint()..color = riskColor);
    canvas.drawCircle(
      center,
      4,
      Paint()..color = const Color(0xFF0F172A),
    );
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.progress != progress || old.riskColor != riskColor;
}
