import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logger/logger.dart';

import '../../domain/gamification_entity.dart';
import '../../domain/gamification_repository.dart';

part 'gamification_state.dart';

/// Cubit for the Gamification feature.
///
/// Cubit chosen over BLoC because the gamification flow is linear:
/// load profile → record event → update state. No complex event branching.
///
/// All state mutations go through [recordEvent], which delegates to the
/// repository's full scoring + badge-evaluation pipeline.
class GamificationCubit extends Cubit<GamificationState> {
  final GamificationRepository _repository;
  final Logger _logger;

  GamificationCubit({
    required GamificationRepository repository,
    Logger? logger,
  })  : _repository = repository,
        _logger = logger ?? Logger(),
        super(const GamificationInitial());

  /// Loads the gamification profile for [patientId].
  Future<void> loadProfile(String patientId) async {
    emit(const GamificationLoading());

    final result = await _repository.getProfile(patientId);
    result.fold(
      (failure) {
        _logger.e('Failed to load gamification profile: ${failure.message}');
        emit(GamificationError(message: failure.message));
      },
      (profile) {
        _logger.d('Gamification profile loaded: ${profile.tier.label}');
        emit(GamificationLoaded(profile: profile));
      },
    );
  }

  /// Records a gamification event and refreshes the profile.
  ///
  /// The [eventType] determines the base points. The repository handles
  /// streak bonuses, tier recalculation, and badge evaluation.
  Future<void> recordEvent({
    required String patientId,
    required GamificationEventType eventType,
  }) async {
    final result = await _repository.recordEvent(
      patientId: patientId,
      eventType: eventType,
    );

    result.fold(
      (failure) {
        _logger.e('Event recording failed: ${failure.message}');
        emit(GamificationError(message: failure.message));
      },
      (updatedProfile) {
        // Check if any badges were newly earned for celebration animation.
        final newBadges = updatedProfile.badges.where((b) {
          final wasEarned = state is GamificationLoaded
              ? (state as GamificationLoaded)
                  .profile
                  .badges
                  .any((old) => old.id == b.id && old.isEarned)
              : false;
          return b.isEarned && !wasEarned;
        }).toList();

        emit(GamificationLoaded(
          profile: updatedProfile,
          newlyEarnedBadges: newBadges,
        ));
      },
    );
  }

  /// Syncs all pending events to the backend.
  Future<void> syncEvents() async {
    if (state is! GamificationLoaded) return;

    final result = await _repository.syncPendingEvents();
    result.fold(
      (failure) => _logger.w('Gamification sync failed: ${failure.message}'),
      (count) => _logger.i('Gamification events synced: $count'),
    );
  }
}
