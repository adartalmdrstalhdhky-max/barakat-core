import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';

/// Base UseCase interface.
/// [Type] is the return type, [Params] is the input parameters type.
abstract class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}

/// Used when a UseCase requires no parameters.
class NoParams {
  const NoParams();
}
