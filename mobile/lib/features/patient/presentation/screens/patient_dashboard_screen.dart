import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/router/app_router.dart';
import '../../../../injection/injection.dart';
import '../../../../shared/widgets/offline_banner.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../gamification/domain/gamification_entity.dart';
import '../../../gamification/presentation/cubit/gamification_cubit.dart';
import '../../data/patient_repository_impl.dart';
import '../../domain/patient_entity.dart';

/// Patient home dashboard: streak, gamification score, next appointment, quick actions.
///
/// On first render, checks whether the authenticated user already has a patient
/// profile. If not (first login after registration), navigates to the profile
/// setup screen so they can complete their clinical data.
class PatientDashboardScreen extends StatefulWidget {
  const PatientDashboardScreen({super.key});

  @override
  State<PatientDashboardScreen> createState() => _PatientDashboardScreenState();
}

class _PatientDashboardScreenState extends State<PatientDashboardScreen> {
  PatientEntity? _patient;

  @override
  void initState() {
    super.initState();
    // Check after the first frame so the widget tree is fully mounted and
    // GoRouter navigation is safe to call.
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkPatientProfile());
  }

  /// Loads the patient profile for the current user.
  /// If no profile exists (first time login), redirects to the registration flow.
  /// On success, stores the patient entity to display their name.
  Future<void> _checkPatientProfile() async {
    if (!mounted) return;

    final authState = context.read<AuthBloc>().state;
    if (authState is! Authenticated) return;

    final repo = sl<PatientRepositoryImpl>();
    final result = await repo.getPatientByUserId(authState.user.id);

    if (!mounted) return;
    result.fold(
      (failure) {
        // Network / offline error — show snackbar, stay on dashboard.
        // Do NOT redirect to registration (user likely has a profile but
        // is temporarily offline or the server returned a 5xx).
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(failure.message),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Reintentar',
              textColor: Colors.white,
              onPressed: _checkPatientProfile,
            ),
          ),
        );
      },
      (patient) {
        if (patient == null) {
          // Server confirmed: no patient profile for this account yet.
          // Redirect to the registration/setup flow.
          context.go(AppRoutes.patientRegistration);
        } else {
          setState(() => _patient = patient);
        }
      },
    );
  }

  /// Returns the patient's first name, or 'Paciente' as fallback.
  String get _firstName {
    final name = _patient?.name.trim() ?? '';
    if (name.isEmpty) return 'Paciente';
    return name.split(' ').first;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: AppTheme.background,
        body: WithOfflineBanner(
          child: CustomScrollView(
            slivers: [
              _buildAppBar(context),
              SliverPadding(
                padding: const EdgeInsets.all(AppTheme.spaceMD),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    _StreakCard(),
                    const SizedBox(height: AppTheme.spaceMD),
                    _GamificationCard(),
                    const SizedBox(height: AppTheme.spaceMD),
                    _NextAppointmentCard(),
                    const SizedBox(height: AppTheme.spaceMD),
                    _QuickActionsGrid(patientId: _patient?.id ?? ''),
                    const SizedBox(height: AppTheme.spaceLG),
                  ]),
                ),
              ),
            ],
          ),
        ),
    );
  }

  SliverAppBar _buildAppBar(BuildContext context) {
    return SliverAppBar(
      floating: true,
      backgroundColor: AppTheme.surface,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: const BoxDecoration(
              color: AppTheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.person,
              color: AppTheme.primaryDark,
              size: 20,
            ),
          ),
          const SizedBox(width: AppTheme.spaceSM),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hola, $_firstName',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              Text(
                'Tu programa bariátrico',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ],
      ),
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
}

class _StreakCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.brandGradient,
          borderRadius: AppTheme.borderRadiusMD,
        ),
        padding: const EdgeInsets.all(AppTheme.spaceLG),
        child: Row(
          children: [
            const Icon(Icons.local_fire_department,
                color: Colors.orange, size: 40),
            const SizedBox(width: AppTheme.spaceMD),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '7 dias seguidos',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spaceXS),
                  Text(
                    'Sigue asi — mañana cumples 1 semana de racha.',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 13,
                      color: Colors.white.withAlpha(200),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.spaceSM,
                vertical: AppTheme.spaceXS,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withAlpha(30),
                borderRadius: AppTheme.borderRadiusSM,
              ),
              child: const Text(
                '+5 pts/dia',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GamificationCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    const score = 340;
    const nextMilestone = 500;
    const progress = score / nextMilestone;
    const tier = 'Dedicado';

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.spaceMD),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Puntos totales',
                        style:
                            Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 2),
                    Text(
                      '$score pts',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(color: AppTheme.primary),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTheme.spaceSM,
                    vertical: AppTheme.spaceXS,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryContainer,
                    borderRadius: AppTheme.borderRadiusSM,
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.star,
                          color: AppTheme.primaryDark, size: 14),
                      const SizedBox(width: 4),
                      Text(
                        tier,
                        style: const TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceMD),
            ClipRRect(
              borderRadius: AppTheme.borderRadiusSM,
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 8,
                backgroundColor: AppTheme.surfaceVariant,
                valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.primary),
              ),
            ),
            const SizedBox(height: AppTheme.spaceXS),
            Text(
              '${nextMilestone - score} pts para Consistente',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _NextAppointmentCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.all(AppTheme.spaceMD),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.secondaryDark.withAlpha(20),
            borderRadius: AppTheme.borderRadiusSM,
          ),
          child: const Icon(Icons.event, color: AppTheme.secondary),
        ),
        title: const Text('Próxima Cita'),
        subtitle: const Text(
          'Consulta de seguimiento - Dr. García\n25 Feb 2026 • 10:00 AM',
          style: TextStyle(height: 1.5),
        ),
        trailing: TextButton(
          onPressed: () => context.go(AppRoutes.patientAppointments),
          child: const Text('Ver'),
        ),
      ),
    );
  }
}

class _QuickActionsGrid extends StatelessWidget {
  final String patientId;
  const _QuickActionsGrid({required this.patientId});

  @override
  Widget build(BuildContext context) {
    final actions = [
      _QuickAction(
        icon: Icons.assignment_outlined,
        label: 'Check-in',
        color: AppTheme.primary,
        onTap: () => _showCheckInSheet(context, patientId),
      ),
      _QuickAction(
        icon: Icons.camera_alt_outlined,
        label: 'Foto evolución',
        color: AppTheme.secondary,
        onTap: () {
          if (patientId.isNotEmpty) {
            context.push(
              AppRoutes.patientPhotosCapture,
              extra: patientId,
            );
          }
        },
      ),
      _QuickAction(
        icon: Icons.monitor_heart_outlined,
        label: 'Síntomas',
        color: AppTheme.riskMedium,
        onTap: () => context.go(AppRoutes.patientFollowup),
      ),
      _QuickAction(
        icon: Icons.emoji_events_outlined,
        label: 'Logros',
        color: const Color(0xFFAD1457),
        onTap: () {
          if (patientId.isNotEmpty) {
            context.go(
              AppRoutes.patientGamification,
              extra: patientId,
            );
          }
        },
      ),
      _QuickAction(
        icon: Icons.local_hospital,
        label: 'Mi Cirugia',
        color: AppTheme.error,
        onTap: () => context.push(
          AppRoutes.patientSurgery,
          extra: patientId,
        ),
      ),
      _QuickAction(
        icon: Icons.restaurant,
        label: 'Nutricion',
        color: AppTheme.riskLow,
        onTap: () => context.push(
          AppRoutes.patientNutrition,
          extra: patientId,
        ),
      ),
      _QuickAction(
        icon: Icons.checklist_rounded,
        label: 'Pre-op',
        color: const Color(0xFF6A1B9A),
        onTap: () => context.push(
          AppRoutes.patientPreOpChecklist,
          extra: patientId,
        ),
      ),
      _QuickAction(
        icon: Icons.verified_user_outlined,
        label: 'Candidatura',
        color: AppTheme.secondary,
        onTap: () => context.push(
          AppRoutes.patientCandidacy,
          extra: patientId,
        ),
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppTheme.spaceSM,
      mainAxisSpacing: AppTheme.spaceSM,
      childAspectRatio: 1.6,
      children: actions,
    );
  }
}

// ---------------------------------------------------------------------------
// Check-in helpers
// ---------------------------------------------------------------------------

void _showCheckInSheet(BuildContext context, String patientId) {
  if (patientId.isEmpty) return;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider<GamificationCubit>(
      create: (_) => sl<GamificationCubit>(),
      child: _CheckInSheet(patientId: patientId),
    ),
  );
}

class _CheckInSheet extends StatelessWidget {
  final String patientId;
  const _CheckInSheet({required this.patientId});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GamificationCubit, GamificationState>(
      listenWhen: (_, curr) =>
          curr is GamificationLoaded || curr is GamificationError,
      listener: (ctx, state) {
        if (state is GamificationLoaded) {
          Future.delayed(const Duration(milliseconds: 1800), () {
            if (ctx.mounted) Navigator.of(ctx).pop();
          });
        }
      },
      builder: (ctx, state) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.only(
            left: 24,
            right: 24,
            top: 16,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 32,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 24),
              if (state is GamificationLoading)
                _buildLoading()
              else if (state is GamificationLoaded)
                _buildSuccess(ctx, state)
              else if (state is GamificationError)
                _buildError(ctx, state.message)
              else
                _buildInitial(ctx),
            ],
          ),
        );
      },
    );
  }

  Widget _buildInitial(BuildContext context) {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Buenos días'
        : hour < 18
            ? 'Buenas tardes'
            : 'Buenas noches';

    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: AppTheme.primary.withAlpha(20),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.assignment_turned_in_outlined,
            color: AppTheme.primary,
            size: 36,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '$greeting 👋',
          style: const TextStyle(
            fontFamily: 'Inter',
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Registra tu check-in diario y gana\n+10 puntos en tu programa.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            color: AppTheme.textSecondary,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 28),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            icon: const Icon(Icons.check_circle_outline),
            label: const Text(
              'Registrar check-in',
              style: TextStyle(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
            onPressed: () => context
                .read<GamificationCubit>()
                .recordEvent(
                  patientId: patientId,
                  eventType: GamificationEventType.checkIn,
                ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(
            'Ahora no',
            style: TextStyle(
              fontFamily: 'Inter',
              color: AppTheme.textSecondary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          CircularProgressIndicator(),
          SizedBox(height: 16),
          Text(
            'Registrando check-in...',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              color: AppTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSuccess(BuildContext context, GamificationLoaded state) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: const BoxDecoration(
              color: Color(0xFFE8F5E9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle_rounded,
              color: Color(0xFF2E7D32),
              size: 48,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            '¡Check-in completado!',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primary.withAlpha(20),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '+10 pts · Total: ${state.profile.totalPoints} pts',
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTheme.primary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Nivel: ${state.profile.tier.label}',
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, String message) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppTheme.riskHigh,
            size: 48,
          ),
          const SizedBox(height: 12),
          const Text(
            'No se pudo registrar',
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Inter',
              fontSize: 13,
              color: AppTheme.textSecondary,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => context
                      .read<GamificationCubit>()
                      .recordEvent(
                        patientId: patientId,
                        eventType: GamificationEventType.checkIn,
                      ),
                  child: const Text('Reintentar'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: AppTheme.borderRadiusMD,
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spaceMD),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: color.withAlpha(25),
                  borderRadius: AppTheme.borderRadiusSM,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(width: AppTheme.spaceSM),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary,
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
