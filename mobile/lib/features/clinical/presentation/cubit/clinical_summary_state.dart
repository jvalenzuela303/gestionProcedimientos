import 'package:equatable/equatable.dart';

import '../../domain/clinical_summary_entity.dart';

export '../../domain/clinical_summary_entity.dart';

abstract class ClinicalSummaryState extends Equatable {
  const ClinicalSummaryState();

  @override
  List<Object?> get props => [];
}

/// Before any request has been made.
class ClinicalSummaryInitial extends ClinicalSummaryState {
  const ClinicalSummaryInitial();
}

/// Waiting for the AI inference response (may take 2–8 s).
class ClinicalSummaryLoading extends ClinicalSummaryState {
  const ClinicalSummaryLoading();
}

/// AI summary generated (or fallback applied).
class ClinicalSummaryLoaded extends ClinicalSummaryState {
  final ClinicalSummaryEntity summary;

  const ClinicalSummaryLoaded(this.summary);

  @override
  List<Object?> get props => [summary];
}

/// An error occurred while requesting the summary.
class ClinicalSummaryError extends ClinicalSummaryState {
  final String message;

  const ClinicalSummaryError(this.message);

  @override
  List<Object?> get props => [message];
}
