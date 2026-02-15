import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/core/usecases/usecase.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/lesson_repository.dart';

/// Update an existing lesson (offline-first).
class UpdateLesson implements UseCase<Lesson, Lesson> {
  final LessonRepository repository;

  UpdateLesson(this.repository);

  @override
  Future<Either<Failure, Lesson>> call(Lesson lesson) {
    return repository.updateLesson(lesson);
  }
}
