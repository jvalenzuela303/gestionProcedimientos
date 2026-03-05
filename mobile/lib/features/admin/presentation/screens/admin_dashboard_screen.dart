import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../cubit/admin_cubit.dart';
import '../widgets/subscription_payment_modal.dart';

// Color teal para la tarjeta de suscripcion — consistente con el modal
const Color _kSubscriptionColor = Color(0xFF00838F);

/// Admin home screen: shows summary counts and navigation cards.
class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  @override
  void initState() {
    super.initState();
    context.read<AdminCubit>().loadAll();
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
    if (confirmed == true && context.mounted) {
      context.read<AuthBloc>().add(const LogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        backgroundColor: AppTheme.surface,
        title: const Text('Panel de Administracion'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Cerrar sesión',
            onPressed: () => _confirmLogout(context),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: BlocBuilder<AdminCubit, AdminState>(
        builder: (context, state) {
          final doctorCount =
              state is AdminLoaded ? state.doctors.length : null;
          final centerCount =
              state is AdminLoaded ? state.centers.length : null;

          return ListView(
            padding: const EdgeInsets.all(AppTheme.spaceMD),
            children: [
              _SummaryRow(
                doctorCount: doctorCount,
                centerCount: centerCount,
                isLoading: state is AdminLoading,
              ),
              const SizedBox(height: AppTheme.spaceLG),
              const Text(
                'Gestion',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: AppTheme.spaceMD),
              _ActionCard(
                icon: Icons.people,
                color: AppTheme.primary,
                title: 'Gestionar Medicos',
                subtitle: doctorCount != null
                    ? '$doctorCount medicos registrados'
                    : 'Crear y asignar medicos a centros',
                onTap: () => context.go(AppRoutes.adminDoctors),
              ),
              const SizedBox(height: AppTheme.spaceMD),
              _ActionCard(
                icon: Icons.local_hospital,
                color: AppTheme.secondary,
                title: 'Configurar Centros',
                subtitle: centerCount != null
                    ? '$centerCount centros activos'
                    : 'Ajustar capacidad y zona horaria',
                onTap: () => context.go(AppRoutes.adminCenterConfig),
              ),
              const SizedBox(height: AppTheme.spaceMD),
              _ActionCard(
                icon: Icons.credit_card_rounded,
                color: _kSubscriptionColor,
                title: 'Suscripcion y Pagos',
                subtitle: 'Gestiona tu plan y metodo de pago',
                onTap: () => showSubscriptionPaymentModal(context),
              ),
              if (state is AdminError) ...[
                const SizedBox(height: AppTheme.spaceMD),
                _ErrorBanner(
                  message: state.message,
                  onRetry: () => context.read<AdminCubit>().loadAll(),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final int? doctorCount;
  final int? centerCount;
  final bool isLoading;

  const _SummaryRow({
    required this.doctorCount,
    required this.centerCount,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Medicos',
            value: isLoading ? '...' : (doctorCount?.toString() ?? '-'),
            icon: Icons.people_outline,
            color: AppTheme.primary,
          ),
        ),
        const SizedBox(width: AppTheme.spaceMD),
        Expanded(
          child: _StatCard(
            label: 'Centros',
            value: isLoading ? '...' : (centerCount?.toString() ?? '-'),
            icon: Icons.local_hospital_outlined,
            color: AppTheme.secondary,
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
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
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: AppTheme.borderRadiusMD,
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: AppTheme.spaceMD),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary,
                  ),
                ),
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppTheme.spaceMD,
          vertical: AppTheme.spaceSM,
        ),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withAlpha(25),
            borderRadius: AppTheme.borderRadiusMD,
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 13,
            color: AppTheme.textSecondary,
          ),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppTheme.textSecondary),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorBanner({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spaceMD),
      decoration: BoxDecoration(
        color: AppTheme.error.withAlpha(20),
        borderRadius: AppTheme.borderRadiusMD,
        border: Border.all(color: AppTheme.error.withAlpha(80)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppTheme.error),
          const SizedBox(width: AppTheme.spaceSM),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                color: AppTheme.error,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text('Reintentar'),
          ),
        ],
      ),
    );
  }
}
