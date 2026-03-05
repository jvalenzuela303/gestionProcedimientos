import 'package:equatable/equatable.dart';

/// A single checklist item in a follow-up milestone.
class ChecklistItem extends Equatable {
  final String id;
  final String label;
  final bool completed;

  const ChecklistItem({
    required this.id,
    required this.label,
    this.completed = false,
  });

  ChecklistItem copyWith({bool? completed}) =>
      ChecklistItem(id: id, label: label, completed: completed ?? this.completed);

  @override
  List<Object?> get props => [id, label, completed];
}

/// A symptom report captured at a milestone.
class SymptomReport extends Equatable {
  final String symptom;
  final int severity; // 1-10
  final String? notes;

  const SymptomReport({
    required this.symptom,
    required this.severity,
    this.notes,
  });

  @override
  List<Object?> get props => [symptom, severity, notes];
}

/// Status of a milestone.
enum MilestoneStatus { pending, inProgress, completed, overdue }

/// A follow-up milestone entity.
///
/// Standard milestones: 1m, 3m, 6m, 12m post-surgery.
/// Each contains a checklist, optional symptom reports, and weight capture.
class FollowupMilestoneEntity extends Equatable {
  final String id;
  final String patientId;
  final int monthNumber; // 1, 3, 6, 12
  final DateTime dueDate;
  final DateTime? completedAt;
  final List<ChecklistItem> checklist;
  final List<SymptomReport> symptoms;
  final double? weightAtMilestone;
  final MilestoneStatus status;
  final DateTime updatedAt;

  const FollowupMilestoneEntity({
    required this.id,
    required this.patientId,
    required this.monthNumber,
    required this.dueDate,
    this.completedAt,
    this.checklist = const [],
    this.symptoms = const [],
    this.weightAtMilestone,
    required this.status,
    required this.updatedAt,
  });

  String get label {
    switch (monthNumber) {
      case 1:
        return '1 mes';
      case 3:
        return '3 meses';
      case 6:
        return '6 meses';
      case 12:
        return '1 año';
      default:
        return '$monthNumber meses';
    }
  }

  bool get isOverdue =>
      status != MilestoneStatus.completed &&
      DateTime.now().isAfter(dueDate);

  int get completedChecklistCount =>
      checklist.where((c) => c.completed).length;

  double get checklistProgress =>
      checklist.isEmpty ? 0.0 : completedChecklistCount / checklist.length;

  FollowupMilestoneEntity copyWith({
    String? id,
    String? patientId,
    int? monthNumber,
    DateTime? dueDate,
    DateTime? completedAt,
    List<ChecklistItem>? checklist,
    List<SymptomReport>? symptoms,
    double? weightAtMilestone,
    MilestoneStatus? status,
    DateTime? updatedAt,
  }) {
    return FollowupMilestoneEntity(
      id: id ?? this.id,
      patientId: patientId ?? this.patientId,
      monthNumber: monthNumber ?? this.monthNumber,
      dueDate: dueDate ?? this.dueDate,
      completedAt: completedAt ?? this.completedAt,
      checklist: checklist ?? this.checklist,
      symptoms: symptoms ?? this.symptoms,
      weightAtMilestone: weightAtMilestone ?? this.weightAtMilestone,
      status: status ?? this.status,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
        id, patientId, monthNumber, dueDate, completedAt,
        checklist, symptoms, weightAtMilestone, status, updatedAt,
      ];
}
