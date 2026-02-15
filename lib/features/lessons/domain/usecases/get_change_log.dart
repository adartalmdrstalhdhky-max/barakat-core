import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/core/usecases/usecase.dart';
import 'package:lessons_poc/features/lessons/domain/entities/change_log_entry.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/change_log_repository.dart';

/// Retrieve all change log entries (for debug view).
class GetChangeLog implements UseCase<List<ChangeLogEntry>, NoParams> {
  final ChangeLogRepository repository;

  GetChangeLog(this.repository);

  @override
  Future<Either<Failure, List<ChangeLogEntry>>> call(NoParams params) {
    return repository.getAllEntries();
  }
}
