import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/core/usecases/usecase.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/lesson_repository.dart';

/// Trigger manual synchronization. Returns the count of synced entries.
class SyncLessons implements UseCase<int, NoParams> {
  final LessonRepository repository;

  SyncLessons(this.repository);

  @override
  Future<Either<Failure, int>> call(NoParams params) {
    return repository.syncLessons();
  }
}
