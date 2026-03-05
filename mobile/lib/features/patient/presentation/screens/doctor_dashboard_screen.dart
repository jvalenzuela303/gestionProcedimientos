import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../../shared/widgets/shimmer_card.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';

/// Doctor main dashboard: KPI cards, adherence chart, at-risk patient list.
class DoctorDashboardScreen extends StatefulWidget {
  const DoctorDashboardScreen({super.key});

  @override
  State<DoctorDashboardScreen> createState() => _DoctorDashboardScreenState();
}

class _DoctorDashboardScreenState extends State<DoctorDashboardScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // Simulated loading — replace with BLoC/repository call
    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _loading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: AppTheme.background,
        body: WithOfflineBanner(
          child: CustomScrollView(
            slivers: [
              _buildAppBar(),
              SliverPadding(
                padding: const EdgeInsets.all(AppTheme.spaceMD),
                sliver: SliverList(
                  delegate: SliverChildListDelegate(
                    _loading ? _buildSkeleton() : _buildContent(),
                  ),
                ),
              ),
            ],
          ),
        ),
    );
  }

  SliverAppBar _buildAppBar() {
    return SliverAppBar(
      floating: true,
      backgroundColor: AppTheme.surface,
      title: const Text('Dashboard Médico'),
      actions: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () {},
        ),
        IconButton(
          icon: const Icon(Icons.logout_rounded),
          tooltip: 'Cerrar sesión',
          onPressed: () => _confirmLogout(context),
        ),
        const SizedBox(width: AppTheme.spaceXS),
      ],
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cerrar sesión'),
        content: const Text('¿Deseas cerrar tu sesión?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    // GoRouter tiene refreshListenable que redirige a /login automáticamente
    // cuando el estado cambia a Unauthenticated — no hay que navegar manualmente.
    if (confirmed == true && context.mounted) {
      context.read<AuthBloc>().add(const LogoutRequested());
    }
  }

  List<Widget> _buildSkeleton() => [
        const ShimmerDashboard(),
      ];

  List<Widget> _buildContent() => [
        _buildKpiRow(),
        const SizedBox(height: AppTheme.spaceMD),
        _AdherenceChart(),
        const SizedBox(height: AppTheme.spaceMD),
        _AtRiskPatientList(),
        const SizedBox(height: AppTheme.spaceLG),
      ];

  Widget _buildKpiRow() {
    return Row(
      children: const [
        Expanded(child: _KpiCard(
          label: 'Total\nPacientes',
          value: '48',
          icon: Icons.people,
          color: AppTheme.primary,
        )),
        SizedBox(width: AppTheme.spaceSM),
        Expanded(child: _KpiCard(
          label: 'Pendientes\nEvaluacion',
          value: '7',
          icon: Icons.pending_actions,
          color: AppTheme.riskMedium,
        )),
        SizedBox(width: AppTheme.spaceSM),
        Expanded(child: _KpiCard(
          label: 'Tasa\nAdherencia',
          value: '82%',
          icon: Icons.trending_up,
          color: AppTheme.riskLow,
        )),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _KpiCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: AppTheme.spaceSM),
            Text(
              value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

/// Adherence trend chart (weekly, 8 weeks) using fl_chart LineChart.
class _AdherenceChart extends StatelessWidget {
  // Simulated adherence data: weekly percentage 0-100
  static const _data = [68.0, 72.0, 78.0, 75.0, 80.0, 83.0, 79.0, 82.0];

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
                  'Adherencia al Tratamiento',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  'Ultimas 8 semanas',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceMD),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  minY: 50,
                  maxY: 100,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: 10,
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
                        interval: 1,
                        getTitlesWidget: (v, _) {
                          const labels = [
                            'S1', 'S2', 'S3', 'S4',
                            'S5', 'S6', 'S7', 'S8'
                          ];
                          final i = v.toInt();
                          if (i < 0 || i >= labels.length) {
                            return const SizedBox.shrink();
                          }
                          return Text(
                            labels[i],
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          );
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 10,
                        getTitlesWidget: (v, _) => Text(
                          '${v.toInt()}%',
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 10,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        reservedSize: 36,
                      ),
                    ),
                    topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false)),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: _data
                          .asMap()
                          .entries
                          .map((e) =>
                              FlSpot(e.key.toDouble(), e.value))
                          .toList(),
                      isCurved: true,
                      color: AppTheme.primary,
                      barWidth: 2.5,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.primary.withAlpha(25),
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

/// List of patients with high or medium risk requiring attention.
class _AtRiskPatientList extends StatelessWidget {
  static const _patients = [
    (name: 'Carlos M.', risk: 'alto', lastCheck: '5 dias', stage: 'Post-operatorio'),
    (name: 'Ana R.', risk: 'medio', lastCheck: '2 dias', stage: 'Seguimiento 3m'),
    (name: 'Roberto P.', risk: 'alto', lastCheck: '8 dias', stage: 'Pre-quirurgico'),
  ];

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
                  'Pacientes en Riesgo',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                TextButton(
                  onPressed: () => context.go(AppRoutes.doctorPatients),
                  child: const Text('Ver todos'),
                ),
              ],
            ),
            ..._patients.map((p) => _AtRiskPatientTile(
                  name: p.name,
                  risk: p.risk,
                  lastCheck: p.lastCheck,
                  stage: p.stage,
                )),
          ],
        ),
      ),
    );
  }
}

class _AtRiskPatientTile extends StatelessWidget {
  final String name;
  final String risk;
  final String lastCheck;
  final String stage;

  const _AtRiskPatientTile({
    required this.name,
    required this.risk,
    required this.lastCheck,
    required this.stage,
  });

  @override
  Widget build(BuildContext context) {
    final riskColor = AppTheme.riskColor(risk);
    final riskBg = AppTheme.riskBackgroundColor(risk);
    final riskLabel = risk == 'alto' ? 'Alto' : 'Medio';

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTheme.spaceXS),
      child: InkWell(
        onTap: () {},
        borderRadius: AppTheme.borderRadiusSM,
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spaceSM),
          decoration: BoxDecoration(
            color: riskBg,
            borderRadius: AppTheme.borderRadiusSM,
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: riskColor.withAlpha(30),
                child: Text(
                  name[0],
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: riskColor,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spaceSM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '$stage • Ultimo check-in: $lastCheck',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTheme.spaceXS,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: riskColor,
                  borderRadius: AppTheme.borderRadiusSM,
                ),
                child: Text(
                  riskLabel,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
