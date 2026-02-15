import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';

/// Repository interface for Lesson CRUD operations.
/// Defined in the Domain layer — implementations live in the Data layer.
abstract class LessonRepository {
  /// Get all active (non-deleted) lessons.
  Future<Either<Failure, List<Lesson>>> getLessons();

  /// Get a single lesson by its localId.
  Future<Either<Failure, Lesson>> getLessonById(String localId);

  /// Create a new lesson locally (offline-first).
  Future<Either<Failure, Lesson>> addLesson(Lesson lesson);

  /// Update an existing lesson locally (offline-first).
  Future<Either<Failure, Lesson>> updateLesson(Lesson lesson);

  /// Soft-delete a lesson locally (offline-first).
  Future<Either<Failure, Unit>> deleteLesson(String localId);

  /// Trigger manual synchronization with the remote source.
  /// Returns the number of successfully synced entries.
  Future<Either<Failure, int>> syncLessons();
}
