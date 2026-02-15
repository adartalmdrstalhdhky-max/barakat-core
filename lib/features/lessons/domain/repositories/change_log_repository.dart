import 'package:dartz/dartz.dart';
import 'package:lessons_poc/core/error/failures.dart';
import 'package:lessons_poc/features/lessons/domain/entities/change_log_entry.dart';

/// Repository interface for the Change Log / Queue.
abstract class ChangeLogRepository {
  /// Get all unsynced change log entries (ordered by timestamp).
  Future<Either<Failure, List<ChangeLogEntry>>> getUnsyncedEntries();

  /// Get all change log entries (for debug view).
  Future<Either<Failure, List<ChangeLogEntry>>> getAllEntries();

  /// Mark a change log entry as synced.
  Future<Either<Failure, Unit>> markAsSynced(String entryId);
}
