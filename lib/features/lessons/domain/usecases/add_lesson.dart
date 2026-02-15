import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/core/usecases/usecase.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/lesson_repository.dart';

/// Create a new lesson (offline-first).
class AddLesson implements UseCase<Lesson, Lesson> {
  final LessonRepository repository;

  AddLesson(this.repository);

  @override
  Future<Either<Failure, Lesson>> call(Lesson lesson) {
    return repository.addLesson(lesson);
  }
}
