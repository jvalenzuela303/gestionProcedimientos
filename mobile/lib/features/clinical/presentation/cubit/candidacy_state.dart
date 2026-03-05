import 'package:equatable/equatable.dart';

import '../../domain/candidacy_evaluation_entity.dart';

/// Base class for all candidacy evaluation states.
abstract class CandidacyState extends Equatable {
  const CandidacyState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any load has been triggered.
class CandidacyInitial extends CandidacyState {
  const CandidacyInitial();
}

/// Loading state while the evaluation is being fetched.
class CandidacyLoading extends CandidacyState {
  const CandidacyLoading();
}

/// Loaded state with the fetched [CandidacyEvaluationEntity].
class CandidacyLoaded extends CandidacyState {
  final CandidacyEvaluationEntity evaluation;

  const CandidacyLoaded(this.evaluation);

  @override
  List<Object?> get props => [evaluation];
}

/// Error state with a human-readable [message].
class CandidacyError extends CandidacyState {
  final String message;

  const CandidacyError(this.message);

  @override
  List<Object?> get props => [message];
}
