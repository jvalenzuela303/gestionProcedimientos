import 'package:dartz/dartz.dart';
import '../errors/failures.dart';

/// Base interface for all use cases that take parameters.
///
/// [Type] is the success return type.
/// [Params] is the input parameter type.
abstract class UseCase<Type, Params> {
  Future<Either<Failure, Type>> call(Params params);
}

/// Base interface for use cases that require no parameters.
abstract class NoParamsUseCase<Type> {
  Future<Either<Failure, Type>> call();
}

/// Sentinel class used when a use case requires no parameters.
class NoParams {
  const NoParams();
}
