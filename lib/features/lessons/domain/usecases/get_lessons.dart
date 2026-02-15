import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/core/usecases/usecase.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/lesson_repository.dart';

/// Retrieve all active lessons.
class GetLessons implements UseCase<List<Lesson>, NoParams> {
  final LessonRepository repository;

  GetLessons(this.repository);

  @override
  Future<Either<Failure, List<Lesson>>> call(NoParams params) {
    return repository.getLessons();
  }
}
