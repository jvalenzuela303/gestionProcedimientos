import 'package:equatable/equatable.dart';

import '../../domain/dropout_risk_entity.dart';

export '../../domain/dropout_risk_entity.dart';

abstract class DropoutRiskState extends Equatable {
  const DropoutRiskState();

  @override
  List<Object?> get props => [];
}

class DropoutRiskInitial extends DropoutRiskState {
  const DropoutRiskInitial();
}

class DropoutRiskLoading extends DropoutRiskState {
  const DropoutRiskLoading();
}

class DropoutRiskLoaded extends DropoutRiskState {
  final DropoutRiskEntity risk;

  const DropoutRiskLoaded(this.risk);

  @override
  List<Object?> get props => [risk];
}

class DropoutRiskError extends DropoutRiskState {
  final String message;

  const DropoutRiskError(this.message);

  @override
  List<Object?> get props => [message];
}
