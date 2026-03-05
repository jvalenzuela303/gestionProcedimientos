import 'package:dartz/dartz.dart' hide State;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../injection/injection.dart';
import '../../../../shared/widgets/app_text_field.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../../shared/widgets/shimmer_card.dart';
import '../../data/patient_repository_impl.dart';
import '../../domain/patient_entity.dart';

/// Doctor patient list with search, lifecycle/risk filters, and real API data.
class PatientListScreen extends StatefulWidget {
  const PatientListScreen({super.key});

  @override
  State<PatientListScreen> createState() => _PatientListScreenState();
}

class _PatientListScreenState extends State<PatientListScreen> {
  final _searchController = TextEditingController();
  String? _riskFilter;
  late Future<Either<Failure, List<PatientEntity>>> _future;

  @override
  void initState() {
    super.initState();
    _loadPatients();
  }

  void _loadPatients() {
    _future = sl<PatientRepositoryImpl>().getAllPatients();
  }

  void _reload() => setState(_loadPatients);

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<PatientEntity> _filter(List<PatientEntity> all) {
    var list = all;
    final query = _searchController.text.toLowerCase();
    if (query.isNotEmpty) {
      list = list
          .where((p) => p.name.toLowerCase().contains(query))
          .toList();
    }
    if (_riskFilter != null) {
      list = list.where((p) => _riskLevel(p) == _riskFilter).toList();
    }
    return list;
  }

  /// Deriva el nivel de riesgo a partir del IMC del paciente.
  String _riskLevel(PatientEntity p) {
    final bmi = p.bmi;
    if (bmi == null) return 'medio';
    if (bmi >= 45) return 'alto';
    if (bmi >= 35) return 'medio';
    return 'bajo';
  }

  String _stageLabel(PatientLifecycleStage s) {
    switch (s) {
      case PatientLifecycleStage.candidate:
        return 'Candidato';
      case PatientLifecycleStage.preOp:
        return 'Pre-quirurgico';
      case PatientLifecycleStage.postOp:
        return 'Post-operatorio';
      case PatientLifecycleStage.followUp:
        return 'Seguimiento';
      case PatientLifecycleStage.discharged:
        return 'Alta medica';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Mis Pacientes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.doctorNewPatient),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Agregar paciente'),
      ),
      body: WithOfflineBanner(
        child: Column(
          children: [
            _buildSearchAndFilters(),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    return FutureBuilder<Either<Failure, List<PatientEntity>>>(
      future: _future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const ShimmerList(itemCount: 6, itemHeight: 80);
        }
        return snapshot.data!.fold(
          (failure) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppTheme.spaceLG),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.cloud_off_outlined,
                      size: 48, color: AppTheme.textDisabled),
                  const SizedBox(height: AppTheme.spaceSM),
                  Text(failure.message,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium),
                  const SizedBox(height: AppTheme.spaceMD),
                  OutlinedButton.icon(
                    onPressed: _reload,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            ),
          ),
          (all) {
            final patients = _filter(all);
            if (patients.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.people_outline,
                        size: 48, color: AppTheme.textDisabled),
                    const SizedBox(height: AppTheme.spaceSM),
                    Text(
                      all.isEmpty
                          ? 'No hay pacientes registrados.'
                          : 'No se encontraron pacientes.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppTheme.textSecondary,
                          ),
                    ),
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () async => _reload(),
              child: ListView.separated(
                padding: const EdgeInsets.all(AppTheme.spaceMD),
                itemCount: patients.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: AppTheme.spaceSM),
                itemBuilder: (_, i) {
                  final p = patients[i];
                  return _PatientListTile(
                    id: p.id,
                    name: p.name,
                    stage: _stageLabel(p.lifecycleStage),
                    risk: _riskLevel(p),
                    bmi: p.bmi,
                    onTap: () => context.push('/doctor/patients/${p.id}'),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSearchAndFilters() {
    return Container(
      color: AppTheme.surface,
      padding: const EdgeInsets.fromLTRB(
        AppTheme.spaceMD,
        AppTheme.spaceSM,
        AppTheme.spaceMD,
        AppTheme.spaceMD,
      ),
      child: Column(
        children: [
          AppTextField(
            label: 'Buscar paciente',
            hint: 'Nombre...',
            controller: _searchController,
            prefixIcon: Icons.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppTheme.spaceSM),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: 'Todos',
                  selected: _riskFilter == null,
                  onTap: () => setState(() => _riskFilter = null),
                ),
                const SizedBox(width: AppTheme.spaceXS),
                _FilterChip(
                  label: 'Alto riesgo',
                  selected: _riskFilter == 'alto',
                  color: AppTheme.riskHigh,
                  onTap: () => setState(() => _riskFilter = 'alto'),
                ),
                const SizedBox(width: AppTheme.spaceXS),
                _FilterChip(
                  label: 'Riesgo medio',
                  selected: _riskFilter == 'medio',
                  color: AppTheme.riskMedium,
                  onTap: () => setState(() => _riskFilter = 'medio'),
                ),
                const SizedBox(width: AppTheme.spaceXS),
                _FilterChip(
                  label: 'Bajo riesgo',
                  selected: _riskFilter == 'bajo',
                  color: AppTheme.riskLow,
                  onTap: () => setState(() => _riskFilter = 'bajo'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color? color;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = color ?? AppTheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceSM,
          vertical: AppTheme.spaceXS,
        ),
        decoration: BoxDecoration(
          color: selected ? activeColor.withAlpha(25) : AppTheme.surfaceVariant,
          borderRadius: AppTheme.borderRadiusSM,
          border: Border.all(
            color: selected ? activeColor : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
            color: selected ? activeColor : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _PatientListTile extends StatelessWidget {
  final String id;
  final String name;
  final String stage;
  final String risk;
  final double? bmi;
  final VoidCallback onTap;

  const _PatientListTile({
    required this.id,
    required this.name,
    required this.stage,
    required this.risk,
    required this.bmi,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final riskColor = AppTheme.riskColor(risk);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppTheme.borderRadiusMD,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          child: Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: riskColor.withAlpha(25),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'P',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: riskColor,
                  ),
                ),
              ),
              const SizedBox(width: AppTheme.spaceMD),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Text(stage,
                            style: Theme.of(context).textTheme.bodySmall),
                        if (bmi != null) ...[
                          const SizedBox(width: AppTheme.spaceSM),
                          Text(
                            '• IMC ${bmi!.toStringAsFixed(1)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceXS, vertical: 2),
                    decoration: BoxDecoration(
                      color: riskColor,
                      borderRadius: AppTheme.borderRadiusSM,
                    ),
                    child: Text(
                      risk.toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppTheme.spaceXS),
                  const Icon(Icons.chevron_right,
                      color: AppTheme.textDisabled, size: 18),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
