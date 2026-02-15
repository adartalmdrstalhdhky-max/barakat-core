import 'package:dartz/dartz.dart';

import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/features/lessons/data/datasources/local_data_source.dart';
import 'package:lessons_poc/features/lessons/domain/entities/change_log_entry.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/change_log_repository.dart';

/// Concrete implementation of [ChangeLogRepository].
class ChangeLogRepositoryImpl implements ChangeLogRepository {
  final ChangeLogLocalDataSource changeLogDataSource;

  ChangeLogRepositoryImpl({required this.changeLogDataSource});

  @override
  Future<Either<Failure, List<ChangeLogEntry>>> getUnsyncedEntries() async {
    try {
      final models = await changeLogDataSource.getUnsyncedEntries();
      return Right(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(CacheFailure('Failed to load unsynced entries: $e'));
    }
  }

  @override
  Future<Either<Failure, List<ChangeLogEntry>>> getAllEntries() async {
    try {
      final models = await changeLogDataSource.getAllEntries();
      return Right(models.map((m) => m.toEntity()).toList());
    } catch (e) {
      return Left(CacheFailure('Failed to load change log: $e'));
    }
  }

  @override
  Future<Either<Failure, Unit>> markAsSynced(String entryId) async {
    try {
      await changeLogDataSource.markAsSynced(entryId);
      return const Right(unit);
    } catch (e) {
      return Left(CacheFailure('Failed to mark entry as synced: $e'));
    }
  }
}
