part of 'gamification_cubit.dart';

/// Base class for all Gamification states.
abstract class GamificationState extends Equatable {
  const GamificationState();

  @override
  List<Object?> get props => [];
}

/// Initial state — profile not yet requested.
class GamificationInitial extends GamificationState {
  const GamificationInitial();
}

/// Profile is being fetched or an event is being recorded.
class GamificationLoading extends GamificationState {
  const GamificationLoading();
}

/// Profile loaded successfully.
///
/// [newlyEarnedBadges] is non-empty when the last event triggered
/// new badge awards — the UI should show a celebration animation.
class GamificationLoaded extends GamificationState {
  final GamificationProfile profile;
  final List<BadgeEntity> newlyEarnedBadges;

  const GamificationLoaded({
    required this.profile,
    this.newlyEarnedBadges = const [],
  });

  @override
  List<Object?> get props => [profile, newlyEarnedBadges];
}

/// An error occurred in the Gamification feature.
class GamificationError extends GamificationState {
  final String message;

  const GamificationError({required this.message});

  @override
  List<Object?> get props => [message];
}
