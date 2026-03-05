import 'package:dartz/dartz.dart';
import '../../../core/errors/failures.dart';
import 'gamification_entity.dart';

/// Abstract repository interface for the Gamification feature.
abstract class GamificationRepository {
  /// Returns the full gamification profile for [patientId].
  /// Falls back to local store when offline.
  Future<Either<Failure, GamificationProfile>> getProfile(String patientId);

  /// Records a gamification event and recalculates the profile.
  ///
  /// The engine:
  /// 1. Creates a [GamificationEvent] with correct points.
  /// 2. Adds streak bonus if applicable.
  /// 3. Recalculates tier.
  /// 4. Evaluates badge conditions.
  /// 5. Persists locally and queues for sync.
  ///
  /// Returns the updated [GamificationProfile].
  Future<Either<Failure, GamificationProfile>> recordEvent({
    required String patientId,
    required GamificationEventType eventType,
  });

  /// Syncs all pending gamification events to the backend.
  Future<Either<Failure, int>> syncPendingEvents();

  /// Returns the [List<BadgeEntity>] for [patientId], including unearnedones.
  Future<Either<Failure, List<BadgeEntity>>> getBadges(String patientId);

  /// Returns recent events (last 20) for [patientId].
  Future<Either<Failure, List<GamificationEvent>>> getRecentEvents(
      String patientId);

  /// Returns the current streak in days for [patientId].
  Future<Either<Failure, int>> getStreak(String patientId);
}
