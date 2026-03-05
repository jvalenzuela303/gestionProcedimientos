import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';

import '../../domain/followup_entity.dart';
import '../../data/followup_repository_impl.dart';
import '../../../../core/errors/failures.dart';

// ---------------------------------------------------------------------------
// Events
// ---------------------------------------------------------------------------

abstract class FollowupEvent extends Equatable {
  const FollowupEvent();

  @override
  List<Object?> get props => [];
}

/// Load all milestones for a given patient.
class FollowupMilestonesLoaded extends FollowupEvent {
  final String patientId;

  const FollowupMilestonesLoaded(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

/// Start watching milestones from the local DB stream.
class FollowupMilestonesWatched extends FollowupEvent {
  final String patientId;

  const FollowupMilestonesWatched(this.patientId);

  @override
  List<Object?> get props => [patientId];
}

/// A checklist item was toggled.
class FollowupChecklistItemToggled extends FollowupEvent {
  final String milestoneId;
  final String itemId;
  final bool completed;

  const FollowupChecklistItemToggled({
    required this.milestoneId,
    required this.itemId,
    required this.completed,
  });

  @override
  List<Object?> get props => [milestoneId, itemId, completed];
}

/// A symptom was reported for a milestone.
class FollowupSymptomReported extends FollowupEvent {
  final String milestoneId;
  final SymptomReport symptom;

  const FollowupSymptomReported({
    required this.milestoneId,
    required this.symptom,
  });

  @override
  List<Object?> get props => [milestoneId, symptom];
}

/// Weight was recorded at a milestone.
class FollowupWeightRecorded extends FollowupEvent {
  final String milestoneId;
  final double weightKg;

  const FollowupWeightRecorded({
    required this.milestoneId,
    required this.weightKg,
  });

  @override
  List<Object?> get props => [milestoneId, weightKg];
}

/// Milestone explicitly marked as complete.
class FollowupMilestoneCompleted extends FollowupEvent {
  final String milestoneId;

  const FollowupMilestoneCompleted(this.milestoneId);

  @override
  List<Object?> get props => [milestoneId];
}

// ---------------------------------------------------------------------------
// States
// ---------------------------------------------------------------------------

abstract class FollowupState extends Equatable {
  const FollowupState();

  @override
  List<Object?> get props => [];
}

class FollowupInitial extends FollowupState {
  const FollowupInitial();
}

class FollowupLoading extends FollowupState {
  const FollowupLoading();
}

class FollowupLoaded extends FollowupState {
  final List<FollowupMilestoneEntity> milestones;
  final String? message; // Success feedback

  const FollowupLoaded(this.milestones, {this.message});

  FollowupLoaded copyWith({
    List<FollowupMilestoneEntity>? milestones,
    String? message,
  }) {
    return FollowupLoaded(
      milestones ?? this.milestones,
      message: message,
    );
  }

  @override
  List<Object?> get props => [milestones, message];
}

class FollowupError extends FollowupState {
  final Failure failure;

  const FollowupError(this.failure);

  @override
  List<Object?> get props => [failure];
}

// ---------------------------------------------------------------------------
// BLoC
// ---------------------------------------------------------------------------

/// Manages the follow-up milestone lifecycle.
///
/// Chosen over Cubit because milestone interactions are event-driven:
/// a checklist toggle, symptom report, and weight record each
/// independently mutate state and may trigger sync operations.
class FollowupBloc extends Bloc<FollowupEvent, FollowupState> {
  final FollowupRepositoryImpl _repository;
  StreamSubscription? _milestonesSubscription;

  FollowupBloc({required FollowupRepositoryImpl repository})
      : _repository = repository,
        super(const FollowupInitial()) {
    on<FollowupMilestonesLoaded>(_onMilestonesLoaded);
    on<FollowupMilestonesWatched>(_onMilestonesWatched);
    on<FollowupChecklistItemToggled>(_onChecklistItemToggled);
    on<FollowupSymptomReported>(_onSymptomReported);
    on<FollowupWeightRecorded>(_onWeightRecorded);
    on<FollowupMilestoneCompleted>(_onMilestoneCompleted);
  }

  Future<void> _onMilestonesLoaded(
    FollowupMilestonesLoaded event,
    Emitter<FollowupState> emit,
  ) async {
    emit(const FollowupLoading());
    final result =
        await _repository.getMilestonesForPatient(event.patientId);
    result.fold(
      (f) => emit(FollowupError(f)),
      (milestones) => emit(FollowupLoaded(milestones)),
    );
  }

  Future<void> _onMilestonesWatched(
    FollowupMilestonesWatched event,
    Emitter<FollowupState> emit,
  ) async {
    await _milestonesSubscription?.cancel();
    await emit.forEach(
      _repository.watchMilestonesForPatient(event.patientId),
      onData: (result) => result.fold(
        (f) => FollowupError(f),
        (milestones) => FollowupLoaded(milestones),
      ),
    );
  }

  Future<void> _onChecklistItemToggled(
    FollowupChecklistItemToggled event,
    Emitter<FollowupState> emit,
  ) async {
    final current = state;
    if (current is! FollowupLoaded) return;

    final milestones = current.milestones.map((m) {
      if (m.id != event.milestoneId) return m;
      final newChecklist = m.checklist.map((item) {
        if (item.id != event.itemId) return item;
        return item.copyWith(completed: event.completed);
      }).toList();

      // Auto-complete milestone if all items checked
      final allDone =
          newChecklist.every((c) => c.completed);
      return m.copyWith(
        checklist: newChecklist,
        status: allDone
            ? MilestoneStatus.completed
            : MilestoneStatus.inProgress,
        completedAt:
            allDone ? DateTime.now() : null,
      );
    }).toList();

    emit(current.copyWith(milestones: milestones));

    // Persist
    final updated =
        milestones.firstWhere((m) => m.id == event.milestoneId);
    await _repository.updateMilestone(updated);
  }

  Future<void> _onSymptomReported(
    FollowupSymptomReported event,
    Emitter<FollowupState> emit,
  ) async {
    final current = state;
    if (current is! FollowupLoaded) return;

    final milestones = current.milestones.map((m) {
      if (m.id != event.milestoneId) return m;
      final newSymptoms = [...m.symptoms, event.symptom];
      return m.copyWith(symptoms: newSymptoms);
    }).toList();

    emit(current.copyWith(
      milestones: milestones,
      message: 'Sintoma registrado correctamente.',
    ));

    final updated =
        milestones.firstWhere((m) => m.id == event.milestoneId);
    await _repository.updateMilestone(updated);
  }

  Future<void> _onWeightRecorded(
    FollowupWeightRecorded event,
    Emitter<FollowupState> emit,
  ) async {
    final current = state;
    if (current is! FollowupLoaded) return;

    final milestones = current.milestones.map((m) {
      if (m.id != event.milestoneId) return m;
      return m.copyWith(
          weightAtMilestone: event.weightKg);
    }).toList();

    emit(current.copyWith(
      milestones: milestones,
      message: 'Peso registrado: ${event.weightKg} kg',
    ));

    final updated =
        milestones.firstWhere((m) => m.id == event.milestoneId);
    await _repository.updateMilestone(updated);
  }

  Future<void> _onMilestoneCompleted(
    FollowupMilestoneCompleted event,
    Emitter<FollowupState> emit,
  ) async {
    final current = state;
    if (current is! FollowupLoaded) return;

    final milestones = current.milestones.map((m) {
      if (m.id != event.milestoneId) return m;
      return m.copyWith(
        status: MilestoneStatus.completed,
        completedAt: DateTime.now(),
      );
    }).toList();

    emit(current.copyWith(
      milestones: milestones,
      message: 'Hito completado. +100 puntos',
    ));

    final updated =
        milestones.firstWhere((m) => m.id == event.milestoneId);
    await _repository.updateMilestone(updated);
  }

  @override
  Future<void> close() {
    _milestonesSubscription?.cancel();
    return super.close();
  }
}
