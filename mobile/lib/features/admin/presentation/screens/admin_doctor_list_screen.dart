import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/doctor_entity.dart';
import '../cubit/admin_cubit.dart';

/// Screen listing all doctors in the tenant with center assignments.
///
/// - FAB navigates to [AdminNewDoctorScreen].
/// - Long-press on a doctor card shows an assign-to-center dialog.
class AdminDoctorListScreen extends StatefulWidget {
  const AdminDoctorListScreen({super.key});

  @override
  State<AdminDoctorListScreen> createState() => _AdminDoctorListScreenState();
}

class _AdminDoctorListScreenState extends State<AdminDoctorListScreen> {
  @override
  void initState() {
    super.initState();
    // Load data if not already loaded (e.g. navigated directly to this tab).
    final state = context.read<AdminCubit>().state;
    if (state is AdminInitial) {
      context.read<AdminCubit>().loadAll();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        title: const Text('Medicos'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push(AppRoutes.adminNewDoctor),
        backgroundColor: AppTheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: BlocConsumer<AdminCubit, AdminState>(
        listener: (context, state) {
          if (state is AdminOperationSuccess) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppTheme.riskLow,
              ),
            );
          } else if (state is AdminError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: AppTheme.error,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is AdminLoading || state is AdminInitial) {
            return const Center(
              child: CircularProgressIndicator(color: AppTheme.primary),
            );
          }

          if (state is AdminError && state is! AdminLoaded) {
            return _ErrorView(
              message: state.message,
              onRetry: () => context.read<AdminCubit>().loadAll(),
            );
          }

          final doctors =
              state is AdminLoaded ? state.doctors : <DoctorEntity>[];
          final centers =
              state is AdminLoaded ? state.centers : [];

          if (doctors.isEmpty) {
            return _EmptyView(
              onAdd: () => context.push(AppRoutes.adminNewDoctor),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            itemCount: doctors.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AppTheme.spaceSM),
            itemBuilder: (ctx, i) => _DoctorCard(
              doctor: doctors[i],
              onLongPress: () => _showAssignCenterDialog(
                ctx,
                doctors[i],
                centers,
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAssignCenterDialog(
    BuildContext context,
    DoctorEntity doctor,
    List centers,
  ) {
    String? selectedCenterId;
    final availableCenters = centers
        .where((c) =>
            !doctor.centers.any((dc) => dc.centerId == c.id && dc.isActive))
        .toList();

    if (availableCenters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('El medico ya esta asignado a todos los centros'),
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('Asignar a centro: ${doctor.displayName ?? doctor.email}'),
          content: DropdownButton<String>(
            isExpanded: true,
            hint: const Text('Seleccionar centro'),
            value: selectedCenterId,
            items: availableCenters
                .map((c) => DropdownMenuItem<String>(
                      value: c.id as String,
                      child: Text(c.name as String),
                    ))
                .toList(),
            onChanged: (v) => setDialogState(() => selectedCenterId = v),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: selectedCenterId == null
                  ? null
                  : () {
                      Navigator.of(ctx).pop();
                      final today = DateTime.now();
                      final fromStr =
                          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
                      context.read<AdminCubit>().assignDoctorToCenter(
                            doctor.id,
                            selectedCenterId!,
                            fromStr,
                          );
                    },
              child: const Text('Asignar'),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Doctor card
// ---------------------------------------------------------------------------

class _DoctorCard extends StatelessWidget {
  final DoctorEntity doctor;
  final VoidCallback onLongPress;

  const _DoctorCard({required this.doctor, required this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onLongPress: onLongPress,
        borderRadius: AppTheme.borderRadiusMD,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppTheme.primaryContainer,
                    child: Text(
                      (doctor.displayName ?? doctor.email)
                          .substring(0, 1)
                          .toUpperCase(),
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w700,
                        color: AppTheme.primaryDark,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTheme.spaceMD),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          doctor.displayName ?? doctor.email,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          doctor.email,
                          style: const TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceSM, vertical: 3),
                    decoration: BoxDecoration(
                      color: doctor.isActive
                          ? AppTheme.riskLow.withAlpha(25)
                          : AppTheme.textDisabled.withAlpha(25),
                      borderRadius: AppTheme.borderRadiusSM,
                    ),
                    child: Text(
                      doctor.isActive ? 'Activo' : 'Inactivo',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: doctor.isActive
                            ? AppTheme.riskLow
                            : AppTheme.textDisabled,
                      ),
                    ),
                  ),
                ],
              ),
              if (doctor.specialty != null) ...[
                const SizedBox(height: AppTheme.spaceSM),
                Row(
                  children: [
                    const Icon(Icons.medical_services_outlined,
                        size: 14, color: AppTheme.textSecondary),
                    const SizedBox(width: 4),
                    Text(
                      doctor.specialty!,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
              if (doctor.centers.isNotEmpty) ...[
                const SizedBox(height: AppTheme.spaceSM),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: doctor.centers
                      .map((c) => _CenterChip(center: c))
                      .toList(),
                ),
              ],
              const SizedBox(height: AppTheme.spaceXS),
              const Text(
                'Mantener presionado para asignar centro',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 10,
                  color: AppTheme.textDisabled,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CenterChip extends StatelessWidget {
  final DoctorCenterInfo center;

  const _CenterChip({required this.center});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: AppTheme.spaceSM, vertical: 3),
      decoration: BoxDecoration(
        color: center.isActive
            ? AppTheme.primaryContainer
            : AppTheme.surfaceVariant,
        borderRadius: AppTheme.borderRadiusSM,
      ),
      child: Text(
        center.centerName,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: center.isActive ? AppTheme.primaryDark : AppTheme.textDisabled,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Empty / error states
// ---------------------------------------------------------------------------

class _EmptyView extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyView({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.people_outline,
              size: 64, color: AppTheme.textDisabled),
          const SizedBox(height: AppTheme.spaceMD),
          const Text(
            'Sin medicos registrados',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: AppTheme.spaceSM),
          const Text(
            'Crea el primer medico usando el boton +',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spaceLG),
          ElevatedButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Crear Medico'),
          ),
        ],
      ),
    );
  }
}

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
            const Icon(Icons.error_outline,
                size: 56, color: AppTheme.riskMedium),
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
            ElevatedButton.icon(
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
