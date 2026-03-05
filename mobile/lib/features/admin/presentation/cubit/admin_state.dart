part of 'admin_cubit.dart';

/// Base state for [AdminCubit].
abstract class AdminState extends Equatable {
  const AdminState();

  @override
  List<Object?> get props => [];
}

/// Initial state before any load has been triggered.
class AdminInitial extends AdminState {
  const AdminInitial();
}

/// An async operation (load, create, update) is in progress.
class AdminLoading extends AdminState {
  const AdminLoading();
}

/// Doctors and centers loaded successfully.
class AdminLoaded extends AdminState {
  final List<DoctorEntity> doctors;
  final List<ClinicalCenterEntity> centers;

  const AdminLoaded({required this.doctors, required this.centers});

  AdminLoaded copyWith({
    List<DoctorEntity>? doctors,
    List<ClinicalCenterEntity>? centers,
  }) =>
      AdminLoaded(
        doctors: doctors ?? this.doctors,
        centers: centers ?? this.centers,
      );

  @override
  List<Object?> get props => [doctors, centers];
}

/// A mutating operation completed successfully (create doctor, update center).
class AdminOperationSuccess extends AdminState {
  final String message;

  const AdminOperationSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

/// An error occurred during a load or mutation.
class AdminError extends AdminState {
  final String message;

  const AdminError(this.message);

  @override
  List<Object?> get props => [message];
}
