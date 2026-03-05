import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import 'package:uuid/uuid.dart';

import '../../../core/errors/failures.dart';
import '../domain/gamification_entity.dart';
import '../domain/gamification_repository.dart';

/// Implementation of [GamificationRepository].
///
/// Scoring rules:
/// - Check-in: +10 pts
/// - Photo submission: +25 pts
/// - Milestone completed: +100 pts
/// - Streak bonus day 8+: +5 pts/day
/// - Streak bonus day 31+: +10 pts/day
/// - Appointment attended: +50 pts
/// - Profile completed: +30 pts
///
/// Badge evaluation runs after every [recordEvent] call.
/// All state is persisted locally; sync is asynchronous.
class GamificationRepositoryImpl implements GamificationRepository {
  final Dio _dio;
  final Logger _logger;
  final Uuid _uuid;

  // In-memory store (replace with Drift DAO once app_database is generated).
  // TODO: Inject GamificationDao from Drift.
  final Map<String, GamificationProfile> _profileStore = {};
  final Map<String, List<GamificationEvent>> _eventsStore = {};
  final Map<String, List<BadgeEntity>> _badgeStore = {};
  final Map<String, DateTime?> _lastCheckInStore = {};

  GamificationRepositoryImpl({
    required Dio dio,
    Logger? logger,
    Uuid? uuid,
  })  : _dio = dio,
        _logger = logger ?? Logger(),
        _uuid = uuid ?? const Uuid();

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  @override
  Future<Either<Failure, GamificationProfile>> getProfile(
      String patientId) async {
    try {
      final profile = _profileStore[patientId] ?? _createDefaultProfile(patientId);
      _profileStore[patientId] = profile;
      return Right(profile);
    } catch (e) {
      return Left(CacheFailure(message: 'Error al cargar perfil: $e'));
    }
  }

  @override
  Future<Either<Failure, GamificationProfile>> recordEvent({
    required String patientId,
    required GamificationEventType eventType,
  }) async {
    try {
      final profileResult = await getProfile(patientId);
      return profileResult.fold(
        (f) => Left(f),
        (profile) async {
          // Calculate points for this event.
          final int pointsEarned = _calculatePoints(
            eventType: eventType,
            streakDays: profile.streakDays,
          );

          // Create event record.
          final event = GamificationEvent(
            id: _uuid.v4(),
            patientId: patientId,
            eventType: eventType,
            pointsEarned: pointsEarned,
            createdAt: DateTime.now().toUtc(),
          );

          // Update events store.
          // TODO: Replace with driftDao.insertGamificationEvent(event).
          final events = _eventsStore[patientId] ?? [];
          events.insert(0, event);
          _eventsStore[patientId] = events;

          // Update streak if this is a check-in.
          int newStreak = profile.streakDays;
          if (eventType == GamificationEventType.checkIn) {
            newStreak = _calculateNewStreak(patientId, profile.streakDays);
            _lastCheckInStore[patientId] = DateTime.now().toUtc();
          }

          // Calculate new total points and tier.
          final int newTotal = profile.totalPoints + pointsEarned;
          final GamificationTier newTier = _calculateTier(newTotal);

          // Build updated profile.
          GamificationProfile updated = profile.copyWith(
            totalPoints: newTotal,
            tier: newTier,
            streakDays: newStreak,
            recentEvents: events.take(20).toList(),
          );

          // Evaluate badges after every mutation.
          updated = await _evaluateBadges(updated);

          // Persist.
          _profileStore[patientId] = updated;
          _logger.i(
            'Event recorded: ${eventType.label} +$pointsEarned pts | '
            'Total: $newTotal | Tier: ${newTier.label} | Streak: $newStreak',
          );

          return Right(updated);
        },
      );
    } catch (e) {
      return Left(CacheFailure(message: 'Error al registrar evento: $e'));
    }
  }

  @override
  Future<Either<Failure, int>> syncPendingEvents() async {
    int synced = 0;
    try {
      for (final patientId in _eventsStore.keys) {
        final pending = _eventsStore[patientId]
                ?.where((e) => e.syncStatus == 'pending')
                .toList() ??
            [];

        for (final event in pending) {
          try {
            await _dio.post('/gamification/events', data: {
              'patientId': event.patientId,
              'eventType': event.eventType.name,
              'pointsEarned': event.pointsEarned,
              'createdAt': event.createdAt.toIso8601String(),
            });
            // TODO: Update syncStatus in Drift.
            synced++;
          } on DioException catch (e) {
            _logger.w('Sync failed for event ${event.id}: ${e.message}');
          }
        }
      }
      return Right(synced);
    } catch (e) {
      return Left(ServerFailure(message: 'Error al sincronizar eventos: $e'));
    }
  }

  @override
  Future<Either<Failure, List<BadgeEntity>>> getBadges(
      String patientId) async {
    try {
      final profile = _profileStore[patientId] ?? _createDefaultProfile(patientId);
      return Right(profile.badges);
    } catch (e) {
      return Left(CacheFailure(message: 'Error al cargar insignias: $e'));
    }
  }

  @override
  Future<Either<Failure, List<GamificationEvent>>> getRecentEvents(
      String patientId) async {
    try {
      final events = _eventsStore[patientId] ?? [];
      return Right(events.take(20).toList());
    } catch (e) {
      return Left(CacheFailure(message: 'Error al cargar eventos: $e'));
    }
  }

  @override
  Future<Either<Failure, int>> getStreak(String patientId) async {
    try {
      final profile = _profileStore[patientId];
      return Right(profile?.streakDays ?? 0);
    } catch (e) {
      return Left(CacheFailure(message: 'Error al cargar racha: $e'));
    }
  }

  // ---------------------------------------------------------------------------
  // Scoring engine
  // ---------------------------------------------------------------------------

  /// Calculates points for [eventType] considering current [streakDays].
  int _calculatePoints({
    required GamificationEventType eventType,
    required int streakDays,
  }) {
    int points = eventType.basePoints;

    // Streak bonus applies only to streak-bonus events.
    if (eventType == GamificationEventType.streakBonus) {
      if (streakDays >= 30) {
        points = 10; // Day 31+: +10/day.
      } else if (streakDays >= 7) {
        points = 5; // Day 8+: +5/day.
      } else {
        points = 0; // No bonus in first 7 days.
      }
    }

    return points;
  }

  /// Determines the [GamificationTier] for the given [points].
  GamificationTier _calculateTier(int points) {
    if (points >= GamificationTier.campeon.minPoints) {
      return GamificationTier.campeon;
    } else if (points >= GamificationTier.experto.minPoints) {
      return GamificationTier.experto;
    } else if (points >= GamificationTier.consistente.minPoints) {
      return GamificationTier.consistente;
    } else if (points >= GamificationTier.dedicado.minPoints) {
      return GamificationTier.dedicado;
    } else if (points >= GamificationTier.comprometido.minPoints) {
      return GamificationTier.comprometido;
    } else {
      return GamificationTier.principiante;
    }
  }

  /// Updates streak count based on last check-in date.
  int _calculateNewStreak(String patientId, int currentStreak) {
    final lastCheckIn = _lastCheckInStore[patientId];
    if (lastCheckIn == null) return 1;

    final now = DateTime.now().toUtc();
    final today = DateTime(now.year, now.month, now.day);
    final lastDay = DateTime(
      lastCheckIn.year,
      lastCheckIn.month,
      lastCheckIn.day,
    );

    final diff = today.difference(lastDay).inDays;

    if (diff == 0) {
      // Already checked in today — streak unchanged.
      return currentStreak;
    } else if (diff == 1) {
      // Consecutive day — increment streak.
      return currentStreak + 1;
    } else {
      // Gap > 1 day — reset streak.
      return 1;
    }
  }

  // ---------------------------------------------------------------------------
  // Badge evaluation engine
  // ---------------------------------------------------------------------------

  /// Evaluates all badge conditions and awards any newly earned badges.
  ///
  /// Runs after EVERY profile mutation. Newly earned badges trigger a local
  /// notification via the caller's notification service.
  Future<GamificationProfile> _evaluateBadges(
      GamificationProfile profile) async {
    final events = _eventsStore[profile.patientId] ?? [];
    List<BadgeEntity> badges =
        List<BadgeEntity>.from(profile.badges.isNotEmpty
            ? profile.badges
            : BadgeEntity.allBadges);

    final now = DateTime.now().toUtc();

    // Badge: FirstStep — 1st check-in event.
    badges = _maybeAwardBadge(
      badges: badges,
      badgeId: BadgeEntity.firstStep.id,
      condition: events.any(
        (e) => e.eventType == GamificationEventType.checkIn,
      ),
      awardedAt: now,
    );

    // Badge: WeekWarrior — 7-day streak.
    badges = _maybeAwardBadge(
      badges: badges,
      badgeId: BadgeEntity.weekWarrior.id,
      condition: profile.streakDays >= 7,
      awardedAt: now,
    );

    // Badge: PhotoPro — 10 photo submissions.
    final photoCount = events
        .where((e) => e.eventType == GamificationEventType.photoSubmission)
        .length;
    badges = _maybeAwardBadge(
      badges: badges,
      badgeId: BadgeEntity.photoPro.id,
      condition: photoCount >= 10,
      awardedAt: now,
    );

    // Badge: Consistente — 30-day streak.
    badges = _maybeAwardBadge(
      badges: badges,
      badgeId: BadgeEntity.consistenteBadge.id,
      condition: profile.streakDays >= 30,
      awardedAt: now,
    );

    // Badge: MilestoneMaster — 3 milestones completed.
    final milestoneCount = events
        .where((e) => e.eventType == GamificationEventType.milestoneCompleted)
        .length;
    badges = _maybeAwardBadge(
      badges: badges,
      badgeId: BadgeEntity.milestoneMaster.id,
      condition: milestoneCount >= 3,
      awardedAt: now,
    );

    // Persist badge store.
    _badgeStore[profile.patientId] = badges;

    return profile.copyWith(badges: badges);
  }

  List<BadgeEntity> _maybeAwardBadge({
    required List<BadgeEntity> badges,
    required String badgeId,
    required bool condition,
    required DateTime awardedAt,
  }) {
    return badges.map((b) {
      if (b.id == badgeId && !b.isEarned && condition) {
        _logger.i('Badge awarded: $badgeId');
        return b.copyWith(isEarned: true, earnedAt: awardedAt);
      }
      return b;
    }).toList();
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  GamificationProfile _createDefaultProfile(String patientId) {
    return GamificationProfile(
      patientId: patientId,
      totalPoints: 0,
      tier: GamificationTier.principiante,
      badges: BadgeEntity.allBadges,
      streakDays: 0,
      recentEvents: const [],
    );
  }
}
