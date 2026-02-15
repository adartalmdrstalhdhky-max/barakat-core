import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/core/usecases/usecase.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/lesson_repository.dart';

/// Soft-delete a lesson by localId (offline-first).
class DeleteLesson implements UseCase<Unit, String> {
  final LessonRepository repository;

  DeleteLesson(this.repository);

  @override
  Future<Either<Failure, Unit>> call(String localId) {
    return repository.deleteLesson(localId);
  }
}
