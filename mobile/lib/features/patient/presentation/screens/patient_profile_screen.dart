import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../injection/injection.dart';
import '../../../../shared/widgets/app_button.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../data/patient_repository_impl.dart';
import '../../domain/patient_entity.dart';

/// Patient profile screen: clinical summary, badges, settings, logout.
class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key});

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  PatientEntity? _patient;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfile());
  }

  Future<void> _loadProfile() async {
    if (!mounted) return;
    final authState = context.read<AuthBloc>().state;
    if (authState is! Authenticated) return;

    final result = await sl<PatientRepositoryImpl>()
        .getPatientByUserId(authState.user.id);

    if (!mounted) return;
    result.fold(
      (_) {},
      (patient) {
        if (patient != null) setState(() => _patient = patient);
      },
    );
  }

  /// Spanish label for the patient's lifecycle stage.
  String _stageLabel(PatientLifecycleStage stage) {
    switch (stage) {
      case PatientLifecycleStage.candidate:
        return 'Candidato';
      case PatientLifecycleStage.preOp:
        return 'Pre-operatorio';
      case PatientLifecycleStage.postOp:
        return 'Post-operatorio';
      case PatientLifecycleStage.followUp:
        return 'Seguimiento';
      case PatientLifecycleStage.discharged:
        return 'Alta';
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    final email =
        authState is Authenticated ? authState.user.email : '';

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(title: const Text('Mi Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        children: [
          _ProfileHeader(
            name: _patient?.name ?? '',
            email: email,
            stageLabel: _patient != null
                ? _stageLabel(_patient!.lifecycleStage)
                : null,
          ),
          const SizedBox(height: AppTheme.spaceMD),
          _ClinicalSummaryCard(patient: _patient),
          const SizedBox(height: AppTheme.spaceMD),
          _BadgesSection(),
          const SizedBox(height: AppTheme.spaceMD),
          _SettingsSection(),
          const SizedBox(height: AppTheme.spaceLG),
          AppButton(
            label: 'Cerrar sesión',
            onPressed: () {
              // GoRouter redirige a /login automáticamente vía refreshListenable
              context.read<AuthBloc>().add(const LogoutRequested());
            },
            variant: AppButtonVariant.secondary,
            leadingIcon: Icons.logout,
          ),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final String name;
  final String email;
  final String? stageLabel;

  const _ProfileHeader({
    required this.name,
    required this.email,
    this.stageLabel,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = name.isNotEmpty ? name : 'Cargando…';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceLG),
        child: Row(
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: AppTheme.primaryContainer,
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.primaryDark,
                ),
              ),
            ),
            const SizedBox(width: AppTheme.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    displayName,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppTheme.spaceXS),
                  if (stageLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTheme.spaceSM,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryContainer,
                        borderRadius: AppTheme.borderRadiusSM,
                      ),
                      child: Text(
                        stageLabel!,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ),
                  const SizedBox(height: AppTheme.spaceXS),
                  Text(
                    email,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClinicalSummaryCard extends StatelessWidget {
  final PatientEntity? patient;

  const _ClinicalSummaryCard({this.patient});

  @override
  Widget build(BuildContext context) {
    final weight = patient?.weightKg != null
        ? '${patient!.weightKg!.toStringAsFixed(1)} kg'
        : '—';
    final bmi = patient?.bmi != null
        ? patient!.bmi!.toStringAsFixed(1)
        : '—';
    final height = patient?.heightCm != null
        ? '${patient!.heightCm!.toStringAsFixed(0)} cm'
        : '—';
    final streak = patient != null ? '${patient!.currentStreak} días' : '—';
    final points = patient != null ? '${patient!.gamificationScore} pts' : '—';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Resumen Clínico',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppTheme.spaceMD),
            Row(
              children: [
                _StatItem(label: 'Peso actual', value: weight),
                _StatItem(label: 'IMC', value: bmi),
                _StatItem(label: 'Estatura', value: height),
              ],
            ),
            const Divider(height: AppTheme.spaceLG),
            Row(
              children: [
                _StatItem(label: 'Racha actual', value: streak),
                _StatItem(label: 'Puntos', value: points),
                const _StatItem(label: 'Nivel', value: 'Dedicado'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppTheme.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _BadgesSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const badges = [
      (icon: Icons.emoji_events, label: 'Primer paso', earned: true),
      (icon: Icons.local_fire_department, label: 'Guerrero 7d', earned: true),
      (icon: Icons.camera_alt, label: 'Foto Pro', earned: false),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mis Logros',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: AppTheme.spaceMD),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: badges
                  .map((b) => _BadgeItem(
                        icon: b.icon,
                        label: b.label,
                        earned: b.earned,
                      ))
                  .toList(),
            ),
          ],
        ),
      ),
    );
  }
}

class _BadgeItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool earned;

  const _BadgeItem({
    required this.icon,
    required this.label,
    required this.earned,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: earned
                ? AppTheme.primaryContainer
                : AppTheme.surfaceVariant,
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 28,
            color: earned ? AppTheme.primaryDark : AppTheme.textDisabled,
          ),
        ),
        const SizedBox(height: AppTheme.spaceXS),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 11,
            color: earned ? AppTheme.textPrimary : AppTheme.textDisabled,
            fontWeight:
                earned ? FontWeight.w500 : FontWeight.w400,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

class _SettingsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.notifications_outlined),
            title: const Text('Notificaciones'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => context.go(AppRoutes.patientNotifications),
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: const Text('Privacidad y datos'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: const Text('Ayuda'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () {},
          ),
        ],
      ),
    );
  }
}
