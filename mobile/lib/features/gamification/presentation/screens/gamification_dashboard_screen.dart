import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import 'package:lottie/lottie.dart';

import '../../domain/gamification_entity.dart';
import '../cubit/gamification_cubit.dart';

/// Gamification dashboard screen.
///
/// Sections:
/// 1. Hero card: total points + tier + circular progress toward next tier.
/// 2. Streak card: days count + animated flame (Lottie).
/// 3. Badge grid: earned (color) and pending (greyscale) badges.
/// 4. Next milestone: progress bar with points remaining.
/// 5. Recent events list: event name + points earned + timestamp.
class GamificationDashboardScreen extends StatefulWidget {
  final String patientId;

  const GamificationDashboardScreen({
    super.key,
    required this.patientId,
  });

  @override
  State<GamificationDashboardScreen> createState() =>
      _GamificationDashboardScreenState();
}

class _GamificationDashboardScreenState
    extends State<GamificationDashboardScreen>
    with TickerProviderStateMixin {
  late AnimationController _progressController;
  late Animation<double> _progressAnimation;
  late AnimationController _badgeCelebrationController;

  @override
  void initState() {
    super.initState();

    _progressController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _progressAnimation = CurvedAnimation(
      parent: _progressController,
      curve: Curves.easeOutCubic,
    );
    _badgeCelebrationController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    );

    context.read<GamificationCubit>().loadProfile(widget.patientId);
  }

  @override
  void dispose() {
    _progressController.dispose();
    _badgeCelebrationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GamificationCubit, GamificationState>(
      listenWhen: (prev, curr) => curr is GamificationLoaded,
      listener: (context, state) {
        if (state is GamificationLoaded) {
          _progressController.forward(from: 0);
          if (state.newlyEarnedBadges.isNotEmpty) {
            _showBadgeCelebration(context, state.newlyEarnedBadges.first);
          }
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: const Color(0xFF0F172A),
          appBar: _buildAppBar(),
          body: _buildBody(context, state),
        );
      },
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: const Color(0xFF0F172A),
      foregroundColor: Colors.white,
      title: const Text(
        'Mi Progreso',
        style: TextStyle(
          fontFamily: 'Inter',
          fontWeight: FontWeight.w700,
          fontSize: 20,
        ),
      ),
      actions: [
        IconButton(
          icon: const Icon(Icons.sync_rounded),
          tooltip: 'Sincronizar',
          onPressed: () => context.read<GamificationCubit>().syncEvents(),
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, GamificationState state) {
    if (state is GamificationLoading || state is GamificationInitial) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF6366F1)),
      );
    }

    if (state is GamificationError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Color(0xFFEF4444), size: 48),
            const SizedBox(height: 16),
            Text(
              state.message,
              style: const TextStyle(
                color: Colors.white70,
                fontFamily: 'Inter',
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => context
                  .read<GamificationCubit>()
                  .loadProfile(widget.patientId),
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1)),
              child: const Text('Reintentar'),
            ),
          ],
        ),
      );
    }

    if (state is GamificationLoaded) {
      return _buildDashboard(context, state.profile);
    }

    return const SizedBox.shrink();
  }

  Widget _buildDashboard(BuildContext context, GamificationProfile profile) {
    return RefreshIndicator(
      color: const Color(0xFF6366F1),
      backgroundColor: const Color(0xFF1E293B),
      onRefresh: () => context
          .read<GamificationCubit>()
          .loadProfile(widget.patientId),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const SizedBox(height: 16),
          _buildHeroCard(profile),
          const SizedBox(height: 16),
          _buildStreakCard(profile),
          const SizedBox(height: 16),
          _buildNextMilestoneCard(profile),
          const SizedBox(height: 24),
          _buildBadgeSection(profile),
          const SizedBox(height: 24),
          _buildRecentEventsSection(profile),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Hero card
  // ---------------------------------------------------------------------------

  Widget _buildHeroCard(GamificationProfile profile) {
    final tierColor = Color(profile.tier.colorValue);
    final nextTier = profile.tier.next;

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF1E293B),
            tierColor.withValues(alpha: 0.15),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: tierColor.withValues(alpha: 0.3),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          // Circular progress ring.
          SizedBox(
            width: 100,
            height: 100,
            child: AnimatedBuilder(
              animation: _progressAnimation,
              builder: (_, __) => CustomPaint(
                painter: _TierProgressPainter(
                  progress: profile.tierProgress * _progressAnimation.value,
                  tierColor: tierColor,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${profile.totalPoints}',
                        style: TextStyle(
                          color: tierColor,
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                        ),
                      ),
                      const Text(
                        'pts',
                        style: TextStyle(
                          color: Colors.white54,
                          fontFamily: 'Inter',
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: tierColor.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    profile.tier.label.toUpperCase(),
                    style: TextStyle(
                      color: tierColor,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                if (nextTier != null) ...[
                  Text(
                    'Siguiente: ${nextTier.label}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Faltan ${profile.nextTierPoints} pts',
                    style: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontFamily: 'Inter',
                      fontSize: 12,
                    ),
                  ),
                ] else ...[
                  const Text(
                    'Nivel maximo alcanzado',
                    style: TextStyle(
                      color: Colors.white,
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Streak card
  // ---------------------------------------------------------------------------

  Widget _buildStreakCard(GamificationProfile profile) {
    final isActiveStreak = profile.streakDays > 0;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActiveStreak
              ? const Color(0xFFF59E0B).withValues(alpha: 0.4)
              : const Color(0xFF334155),
        ),
      ),
      child: Row(
        children: [
          // Lottie animation or static icon.
          SizedBox(
            width: 64,
            height: 64,
            child: isActiveStreak
                ? Lottie.asset(
                    'assets/animations/flame.json',
                    repeat: true,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.local_fire_department_rounded,
                      color: Color(0xFFF59E0B),
                      size: 48,
                    ),
                  )
                : const Icon(
                    Icons.local_fire_department_outlined,
                    color: Color(0xFF475569),
                    size: 48,
                  ),
          ),
          const SizedBox(width: 16),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${profile.streakDays} dias',
                style: TextStyle(
                  color: isActiveStreak
                      ? const Color(0xFFF59E0B)
                      : const Color(0xFF64748B),
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 28,
                ),
              ),
              const Text(
                'Racha consecutiva',
                style: TextStyle(
                  color: Color(0xFF94A3B8),
                  fontFamily: 'Inter',
                  fontSize: 13,
                ),
              ),
              if (profile.streakDays >= 7)
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Text(
                    '+5 pts bonus por dia',
                    style: TextStyle(
                      color: Color(0xFFF59E0B),
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              if (profile.streakDays >= 30)
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Text(
                    '+10 pts bonus por dia',
                    style: TextStyle(
                      color: Color(0xFFEC4899),
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Next milestone card
  // ---------------------------------------------------------------------------

  Widget _buildNextMilestoneCard(GamificationProfile profile) {
    final nextTier = profile.tier.next;
    if (nextTier == null) {
      return const SizedBox.shrink();
    }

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
                'Proxima meta',
                style: TextStyle(
                  color: Colors.white,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
              Text(
                '${profile.totalPoints} / ${nextTier.minPoints} pts',
                style: const TextStyle(
                  color: Color(0xFF64748B),
                  fontFamily: 'Inter',
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _progressAnimation,
            builder: (_, __) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: profile.tierProgress * _progressAnimation.value,
                  backgroundColor: const Color(0xFF334155),
                  color: Color(nextTier.colorValue),
                  minHeight: 10,
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Text(
            'Faltan ${profile.nextTierPoints} puntos para ser ${nextTier.label}',
            style: const TextStyle(
              color: Color(0xFF94A3B8),
              fontFamily: 'Inter',
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Badge section
  // ---------------------------------------------------------------------------

  Widget _buildBadgeSection(GamificationProfile profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Insignias',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.75,
          ),
          itemCount: profile.badges.length,
          itemBuilder: (context, index) =>
              _buildBadgeCard(profile.badges[index]),
        ),
      ],
    );
  }

  Widget _buildBadgeCard(BadgeEntity badge) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: badge.isEarned
            ? const Color(0xFF1E293B)
            : const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: badge.isEarned
              ? const Color(0xFF6366F1).withValues(alpha: 0.5)
              : const Color(0xFF1E293B),
          width: 1.5,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Expanded(
            child: ColorFiltered(
              colorFilter: badge.isEarned
                  ? const ColorFilter.mode(
                      Colors.transparent,
                      BlendMode.multiply,
                    )
                  : const ColorFilter.matrix([
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0, 0, 0, 0.4, 0,
                    ]),
              child: Image.asset(
                badge.iconAsset,
                fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => Icon(
                  badge.isEarned ? Icons.military_tech : Icons.lock_outline,
                  color: badge.isEarned
                      ? const Color(0xFF6366F1)
                      : const Color(0xFF334155),
                  size: 40,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            badge.name,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: badge.isEarned ? Colors.white : const Color(0xFF475569),
              fontFamily: 'Inter',
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
          if (!badge.isEarned) ...[
            const SizedBox(height: 2),
            Text(
              badge.description,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF334155),
                fontFamily: 'Inter',
                fontSize: 9,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Recent events section
  // ---------------------------------------------------------------------------

  Widget _buildRecentEventsSection(GamificationProfile profile) {
    if (profile.recentEvents.isEmpty) return const SizedBox.shrink();

    final dateFormat = DateFormat('d MMM, HH:mm', 'es');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Actividad reciente',
          style: TextStyle(
            color: Colors.white,
            fontFamily: 'Inter',
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        const SizedBox(height: 12),
        ...profile.recentEvents.take(10).map(
              (event) => Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E293B),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFF6366F1).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        _iconForEvent(event.eventType),
                        color: const Color(0xFF818CF8),
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            event.eventType.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontFamily: 'Inter',
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            dateFormat.format(event.createdAt.toLocal()),
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontFamily: 'Inter',
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFF22C55E).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '+${event.pointsEarned} pts',
                        style: const TextStyle(
                          color: Color(0xFF22C55E),
                          fontFamily: 'Inter',
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Badge celebration overlay
  // ---------------------------------------------------------------------------

  void _showBadgeCelebration(BuildContext context, BadgeEntity badge) {
    showDialog(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _BadgeCelebrationDialog(badge: badge),
    );
  }

  IconData _iconForEvent(GamificationEventType type) {
    switch (type) {
      case GamificationEventType.checkIn:
        return Icons.check_circle_outline_rounded;
      case GamificationEventType.photoSubmission:
        return Icons.add_a_photo_rounded;
      case GamificationEventType.milestoneCompleted:
        return Icons.flag_rounded;
      case GamificationEventType.streakBonus:
        return Icons.local_fire_department_rounded;
      case GamificationEventType.appointmentAttended:
        return Icons.medical_services_outlined;
      case GamificationEventType.profileCompleted:
        return Icons.person_outline_rounded;
    }
  }
}

// ---------------------------------------------------------------------------
// Tier progress ring painter
// ---------------------------------------------------------------------------

class _TierProgressPainter extends CustomPainter {
  final double progress;
  final Color tierColor;

  _TierProgressPainter({required this.progress, required this.tierColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 6;
    const strokeWidth = 8.0;

    // Background ring.
    final bgPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Progress arc.
    if (progress > 0) {
      final progressPaint = Paint()
        ..color = tierColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        progressPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_TierProgressPainter old) =>
      old.progress != progress || old.tierColor != tierColor;
}

// ---------------------------------------------------------------------------
// Badge celebration dialog
// ---------------------------------------------------------------------------

class _BadgeCelebrationDialog extends StatefulWidget {
  final BadgeEntity badge;

  const _BadgeCelebrationDialog({required this.badge});

  @override
  State<_BadgeCelebrationDialog> createState() =>
      _BadgeCelebrationDialogState();
}

class _BadgeCelebrationDialogState extends State<_BadgeCelebrationDialog>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _scaleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    );
    _scaleController.forward();
  }

  @override
  void dispose() {
    _scaleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: const Color(0xFF1E293B),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: const Color(0xFF6366F1).withValues(alpha: 0.5),
              width: 2,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Lottie.asset(
                'assets/animations/confetti.json',
                width: 120,
                height: 120,
                repeat: false,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.military_tech,
                  color: Color(0xFFF59E0B),
                  size: 80,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Insignia desbloqueada',
                style: TextStyle(
                  color: Color(0xFF6366F1),
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.badge.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontFamily: 'Inter',
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.badge.description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF94A3B8),
                  fontFamily: 'Inter',
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Continuar',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                      color: Colors.white,
                    ),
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
