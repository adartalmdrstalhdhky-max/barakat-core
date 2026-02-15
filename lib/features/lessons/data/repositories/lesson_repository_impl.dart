import 'package:dartz/dartz.dart';
import 'package:uuid/uuid.dart';

import 'package:lessons_poc/core/enums/change_operation.dart';
import 'package:lessons_poc/core/enums/sync_status.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/features/lessons/data/datasources/local_data_source.dart';
import 'package:lessons_poc/features/lessons/data/models/change_log_entry_model.dart';
import 'package:lessons_poc/features/lessons/data/models/lesson_model.dart';
import 'package:lessons_poc/features/lessons/data/sync/sync_engine.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/lesson_repository.dart';

/// Concrete implementation of [LessonRepository].
///
/// All mutations go through local storage first (offline-first) and are
/// recorded in the change log. Synchronization is triggered explicitly.
class LessonRepositoryImpl implements LessonRepository {
  final LessonLocalDataSource localDataSource;
  final ChangeLogLocalDataSource changeLogDataSource;
  final SyncEngine syncEngine;
  final Uuid _uuid;

  LessonRepositoryImpl({
    required this.localDataSource,
    required this.changeLogDataSource,
    required this.syncEngine,
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  @override
  Future<Either<Failure, List<Lesson>>> getLessons() async {
    try {
      final models = await localDataSource.getAllLessons();
      // Filter out soft-deleted lessons for the UI
      final activeLessons = models
          .where((m) => m.deletedAt == null)
          .map((m) => m.toEntity())
          .toList();
      return Right(activeLessons);
    } catch (e) {
      return Left(CacheFailure('Failed to load lessons: $e'));
    }
  }

  @override
  Future<Either<Failure, Lesson>> getLessonById(String localId) async {
    try {
      final model = await localDataSource.getLessonById(localId);
      if (model == null) {
        return const Left(CacheFailure('Lesson not found'));
      }
      return Right(model.toEntity());
    } catch (e) {
      return Left(CacheFailure('Failed to load lesson: $e'));
    }
  }

  @override
  Future<Either<Failure, Lesson>> addLesson(Lesson lesson) async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final model = LessonModel(
        localId: lesson.localId,
        remoteId: null,
        title: lesson.title,
        content: lesson.content,
        revision: 1,
        updatedAt: now,
        syncStatusIndex: SyncStatus.pending.index,
        deletedAt: null,
      );

      // 1. Save locally
      await localDataSource.upsertLesson(model);

      // 2. Log the change
      final logEntry = ChangeLogEntryModel(
        id: _uuid.v4(),
        entityId: lesson.localId,
        operationIndex: ChangeOperation.create.index,
        timestamp: now,
        synced: false,
        payload: model.toJsonString(),
      );
      await changeLogDataSource.addEntry(logEntry);

      return Right(model.toEntity());
    } catch (e) {
      return Left(CacheFailure('Failed to add lesson: $e'));
    }
  }

  @override
  Future<Either<Failure, Lesson>> updateLesson(Lesson lesson) async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final existing = await localDataSource.getLessonById(lesson.localId);
      if (existing == null) {
        return const Left(CacheFailure('Lesson not found for update'));
      }

      final model = LessonModel(
        localId: lesson.localId,
        remoteId: existing.remoteId,
        title: lesson.title,
        content: lesson.content,
        revision: existing.revision + 1,
        updatedAt: now,
        syncStatusIndex: SyncStatus.pending.index,
        deletedAt: existing.deletedAt,
      );

      // 1. Save locally
      await localDataSource.upsertLesson(model);

      // 2. Log the change
      final logEntry = ChangeLogEntryModel(
        id: _uuid.v4(),
        entityId: lesson.localId,
        operationIndex: ChangeOperation.update.index,
        timestamp: now,
        synced: false,
        payload: model.toJsonString(),
      );
      await changeLogDataSource.addEntry(logEntry);

      return Right(model.toEntity());
    } catch (e) {
      return Left(CacheFailure('Failed to update lesson: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> deleteLesson(String localId) async {
    try {
      final now = DateTime.now().millisecondsSinceEpoch;
      final existing = await localDataSource.getLessonById(localId);
      if (existing == null) {
        return const Left(CacheFailure('Lesson not found for deletion'));
      }

      // Soft delete — set deletedAt, mark pending sync
      final model = LessonModel(
        localId: existing.localId,
        remoteId: existing.remoteId,
        title: existing.title,
        content: existing.content,
        revision: existing.revision + 1,
        updatedAt: now,
        syncStatusIndex: SyncStatus.pending.index,
        deletedAt: now,
      );

      // 1. Save locally (soft delete)
      await localDataSource.upsertLesson(model);

      // 2. Log the change
      final logEntry = ChangeLogEntryModel(
        id: _uuid.v4(),
        entityId: localId,
        operationIndex: ChangeOperation.delete.index,
        timestamp: now,
        synced: false,
        payload: model.toJsonString(),
      );
      await changeLogDataSource.addEntry(logEntry);

      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Failed to delete lesson: $e'));
    }
  }

  @override
  Future<Either<Failure, int>> syncLessons() async {
    try {
      final report = await syncEngine.synchronize();
      if (report.failedCount > 0 && report.successCount == 0) {
        return Left(SyncFailure(
            'Sync failed: ${report.messages.join(', ')}'));
      }
      return Right(report.successCount);
    } catch (e) {
      return Left(SyncFailure('Sync error: $e'));
    }
  }
}
