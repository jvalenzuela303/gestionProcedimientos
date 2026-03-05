import 'package:equatable/equatable.dart';

/// Patient engagement tiers, determined by total accumulated points.
enum GamificationTier {
  principiante,
  comprometido,
  dedicado,
  consistente,
  experto,
  campeon;

  /// Minimum points required to reach this tier.
  int get minPoints {
    switch (this) {
      case GamificationTier.principiante:
        return 0;
      case GamificationTier.comprometido:
        return 100;
      case GamificationTier.dedicado:
        return 250;
      case GamificationTier.consistente:
        return 500;
      case GamificationTier.experto:
        return 1000;
      case GamificationTier.campeon:
        return 2500;
    }
  }

  /// Display label in Spanish.
  String get label {
    switch (this) {
      case GamificationTier.principiante:
        return 'Principiante';
      case GamificationTier.comprometido:
        return 'Comprometido';
      case GamificationTier.dedicado:
        return 'Dedicado';
      case GamificationTier.consistente:
        return 'Consistente';
      case GamificationTier.experto:
        return 'Experto';
      case GamificationTier.campeon:
        return 'Campeon';
    }
  }

  /// Color hex for this tier.
  int get colorValue {
    switch (this) {
      case GamificationTier.principiante:
        return 0xFF64748B; // slate
      case GamificationTier.comprometido:
        return 0xFF22C55E; // green
      case GamificationTier.dedicado:
        return 0xFF3B82F6; // blue
      case GamificationTier.consistente:
        return 0xFF8B5CF6; // violet
      case GamificationTier.experto:
        return 0xFFF59E0B; // amber
      case GamificationTier.campeon:
        return 0xFFEC4899; // pink
    }
  }

  /// Next tier, or null if already at max.
  GamificationTier? get next {
    final values = GamificationTier.values;
    final index = values.indexOf(this);
    if (index == values.length - 1) return null;
    return values[index + 1];
  }
}

/// Types of point-earning events.
enum GamificationEventType {
  checkIn,
  photoSubmission,
  milestoneCompleted,
  streakBonus,
  appointmentAttended,
  profileCompleted;

  int get basePoints {
    switch (this) {
      case GamificationEventType.checkIn:
        return 10;
      case GamificationEventType.photoSubmission:
        return 25;
      case GamificationEventType.milestoneCompleted:
        return 100;
      case GamificationEventType.streakBonus:
        return 5; // Base; multiplied based on streak length.
      case GamificationEventType.appointmentAttended:
        return 50;
      case GamificationEventType.profileCompleted:
        return 30;
    }
  }

  String get label {
    switch (this) {
      case GamificationEventType.checkIn:
        return 'Check-in diario';
      case GamificationEventType.photoSubmission:
        return 'Foto de progreso';
      case GamificationEventType.milestoneCompleted:
        return 'Hito completado';
      case GamificationEventType.streakBonus:
        return 'Bonus de racha';
      case GamificationEventType.appointmentAttended:
        return 'Cita asistida';
      case GamificationEventType.profileCompleted:
        return 'Perfil completado';
    }
  }
}

/// Represents an achievement badge the patient can earn.
class BadgeEntity extends Equatable {
  final String id;
  final String name;
  final String description;
  final String iconAsset;
  final bool isEarned;
  final DateTime? earnedAt;

  const BadgeEntity({
    required this.id,
    required this.name,
    required this.description,
    required this.iconAsset,
    this.isEarned = false,
    this.earnedAt,
  });

  BadgeEntity copyWith({
    String? id,
    String? name,
    String? description,
    String? iconAsset,
    bool? isEarned,
    DateTime? earnedAt,
  }) {
    return BadgeEntity(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      iconAsset: iconAsset ?? this.iconAsset,
      isEarned: isEarned ?? this.isEarned,
      earnedAt: earnedAt ?? this.earnedAt,
    );
  }

  @override
  List<Object?> get props => [id, isEarned, earnedAt];

  // ---------------------------------------------------------------------------
  // Known badge definitions.
  // ---------------------------------------------------------------------------

  static const BadgeEntity firstStep = BadgeEntity(
    id: 'first_step',
    name: 'Primer Paso',
    description: 'Completaste tu primer check-in',
    iconAsset: 'assets/icons/badge_first_step.png',
  );

  static const BadgeEntity weekWarrior = BadgeEntity(
    id: 'week_warrior',
    name: 'Guerrero Semanal',
    description: 'Mantuviste una racha de 7 dias seguidos',
    iconAsset: 'assets/icons/badge_week_warrior.png',
  );

  static const BadgeEntity photoPro = BadgeEntity(
    id: 'photo_pro',
    name: 'Photo Pro',
    description: 'Enviaste 10 fotos de progreso',
    iconAsset: 'assets/icons/badge_photo_pro.png',
  );

  static const BadgeEntity consistenteBadge = BadgeEntity(
    id: 'consistente',
    name: 'Constante',
    description: 'Mantuviste una racha de 30 dias seguidos',
    iconAsset: 'assets/icons/badge_consistente.png',
  );

  static const BadgeEntity milestoneMaster = BadgeEntity(
    id: 'milestone_master',
    name: 'Maestro de Hitos',
    description: 'Completaste 3 hitos de tu tratamiento',
    iconAsset: 'assets/icons/badge_milestone_master.png',
  );

  static List<BadgeEntity> get allBadges => [
        firstStep,
        weekWarrior,
        photoPro,
        consistenteBadge,
        milestoneMaster,
      ];
}

/// A single point-earning event in the patient's history.
class GamificationEvent extends Equatable {
  final String id;
  final String patientId;
  final GamificationEventType eventType;
  final int pointsEarned;
  final DateTime createdAt;
  final String syncStatus;

  const GamificationEvent({
    required this.id,
    required this.patientId,
    required this.eventType,
    required this.pointsEarned,
    required this.createdAt,
    this.syncStatus = 'pending',
  });

  @override
  List<Object?> get props => [id, patientId, eventType, pointsEarned, createdAt];
}

/// The complete gamification profile of a patient.
///
/// This is the primary aggregate root for the Gamification feature.
class GamificationProfile extends Equatable {
  final String patientId;
  final int totalPoints;
  final GamificationTier tier;
  final List<BadgeEntity> badges;
  final int streakDays;
  final List<GamificationEvent> recentEvents;

  const GamificationProfile({
    required this.patientId,
    required this.totalPoints,
    required this.tier,
    required this.badges,
    required this.streakDays,
    required this.recentEvents,
  });

  /// Points needed to reach the next tier (0 if at max tier).
  int get nextTierPoints {
    final next = tier.next;
    if (next == null) return 0;
    return next.minPoints - totalPoints;
  }

  /// Progress fraction (0.0 – 1.0) toward the next tier.
  double get tierProgress {
    final next = tier.next;
    if (next == null) return 1.0;
    final range = next.minPoints - tier.minPoints;
    if (range <= 0) return 1.0;
    return ((totalPoints - tier.minPoints) / range).clamp(0.0, 1.0);
  }

  GamificationProfile copyWith({
    String? patientId,
    int? totalPoints,
    GamificationTier? tier,
    List<BadgeEntity>? badges,
    int? streakDays,
    List<GamificationEvent>? recentEvents,
  }) {
    return GamificationProfile(
      patientId: patientId ?? this.patientId,
      totalPoints: totalPoints ?? this.totalPoints,
      tier: tier ?? this.tier,
      badges: badges ?? this.badges,
      streakDays: streakDays ?? this.streakDays,
      recentEvents: recentEvents ?? this.recentEvents,
    );
  }

  @override
  List<Object?> get props => [
        patientId,
        totalPoints,
        tier,
        badges,
        streakDays,
        recentEvents,
      ];
}
