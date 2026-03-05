import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/clinical_center_entity.dart';
import '../cubit/admin_cubit.dart';

/// Screen for configuring clinical centers: max daily surgeries and time zone.
///
/// Each center card has inline controls. Changes are saved per-center
/// via [AdminCubit.updateCenterConfig].
class AdminCenterConfigScreen extends StatefulWidget {
  const AdminCenterConfigScreen({super.key});

  @override
  State<AdminCenterConfigScreen> createState() =>
      _AdminCenterConfigScreenState();
}

class _AdminCenterConfigScreenState extends State<AdminCenterConfigScreen> {
  @override
  void initState() {
    super.initState();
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
        title: const Text('Configurar Centros'),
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

          if (state is AdminError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      size: 56, color: AppTheme.riskMedium),
                  const SizedBox(height: AppTheme.spaceMD),
                  Text(state.message,
                      style: const TextStyle(color: AppTheme.textSecondary)),
                  const SizedBox(height: AppTheme.spaceLG),
                  ElevatedButton.icon(
                    onPressed: () => context.read<AdminCubit>().loadAll(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }

          final centers =
              state is AdminLoaded ? state.centers : <ClinicalCenterEntity>[];

          if (centers.isEmpty) {
            return const Center(
              child: Text(
                'No hay centros registrados',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  color: AppTheme.textSecondary,
                ),
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            itemCount: centers.length,
            separatorBuilder: (_, __) =>
                const SizedBox(height: AppTheme.spaceMD),
            itemBuilder: (ctx, i) => _CenterConfigCard(center: centers[i]),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Per-center configuration card
// ---------------------------------------------------------------------------

class _CenterConfigCard extends StatefulWidget {
  final ClinicalCenterEntity center;

  const _CenterConfigCard({required this.center});

  @override
  State<_CenterConfigCard> createState() => _CenterConfigCardState();
}

class _CenterConfigCardState extends State<_CenterConfigCard> {
  late int _maxDailySurgeries;
  late String _timeZone;

  /// Supported time zones shown in the dropdown.
  static const _timeZones = [
    'America/Santiago',
    'America/Lima',
    'America/Bogota',
    'America/Buenos_Aires',
    'America/Mexico_City',
    'America/New_York',
    'Europe/Madrid',
    'UTC',
  ];

  @override
  void initState() {
    super.initState();
    _maxDailySurgeries = widget.center.maxDailySurgeries;
    _timeZone = _timeZones.contains(widget.center.timeZone)
        ? widget.center.timeZone
        : _timeZones.first;
  }

  bool get _hasChanges =>
      _maxDailySurgeries != widget.center.maxDailySurgeries ||
      _timeZone != widget.center.timeZone;

  void _save() {
    context.read<AdminCubit>().updateCenterConfig(
          widget.center.id,
          maxDailySurgeries: _maxDailySurgeries,
          timeZone: _timeZone,
        );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryContainer,
                    borderRadius: AppTheme.borderRadiusMD,
                  ),
                  child: const Icon(Icons.local_hospital,
                      color: AppTheme.secondaryDark, size: 22),
                ),
                const SizedBox(width: AppTheme.spaceMD),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.center.name,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (widget.center.address != null)
                        Text(
                          widget.center.address!,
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
                    color: widget.center.isActive
                        ? AppTheme.riskLow.withAlpha(25)
                        : AppTheme.textDisabled.withAlpha(25),
                    borderRadius: AppTheme.borderRadiusSM,
                  ),
                  child: Text(
                    widget.center.isActive ? 'Activo' : 'Inactivo',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: widget.center.isActive
                          ? AppTheme.riskLow
                          : AppTheme.textDisabled,
                    ),
                  ),
                ),
              ],
            ),
            const Divider(height: AppTheme.spaceLG),

            // Max daily surgeries stepper
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Cirugias maximas por dia',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Actualmente: ${widget.center.maxDailySurgeries}',
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                      onPressed: _maxDailySurgeries > 1
                          ? () => setState(
                              () => _maxDailySurgeries--)
                          : null,
                      icon: const Icon(Icons.remove_circle_outline),
                      color: AppTheme.primary,
                    ),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '$_maxDailySurgeries',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: _maxDailySurgeries < 20
                          ? () => setState(
                              () => _maxDailySurgeries++)
                          : null,
                      icon: const Icon(Icons.add_circle_outline),
                      color: AppTheme.primary,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceSM),

            // Time zone dropdown
            DropdownButtonFormField<String>(
              value: _timeZone,
              decoration: const InputDecoration(
                labelText: 'Zona horaria',
                prefixIcon: Icon(Icons.access_time_outlined),
              ),
              items: _timeZones
                  .map((tz) => DropdownMenuItem<String>(
                        value: tz,
                        child: Text(tz, style: const TextStyle(fontSize: 14)),
                      ))
                  .toList(),
              onChanged: (v) {
                if (v != null) setState(() => _timeZone = v);
              },
            ),
            const SizedBox(height: AppTheme.spaceMD),

            // Save button
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _hasChanges ? _save : null,
                child: const Text(
                  'Guardar',
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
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
