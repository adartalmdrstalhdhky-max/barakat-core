import 'package:lessons_poc/features/lessons/data/models/lesson_model.dart';
import 'package:lessons_poc/features/lessons/data/models/change_log_entry_model.dart';

/// Abstract interface for local data source operations.
/// Implementations use Hive for persistence.
abstract class LessonLocalDataSource {
  /// Get all lessons stored locally (including soft-deleted).
  Future<List<LessonModel>> getAllLessons();

  /// Get a single lesson by localId.
  Future<LessonModel?> getLessonById(String localId);

  /// Insert or update a lesson in local storage.
  Future<void> upsertLesson(LessonModel lesson);

  /// Permanently remove a lesson from local storage.
  /// (Used after sync confirms hard delete on remote.)
  Future<void> hardDeleteLesson(String localId);
}

/// Abstract interface for the local change log data source.
abstract class ChangeLogLocalDataSource {
  /// Get all unsynced entries ordered by timestamp.
  Future<List<ChangeLogEntryModel>> getUnsyncedEntries();

  /// Get all entries (synced + unsynced).
  Future<List<ChangeLogEntryModel>> getAllEntries();

  /// Add a new entry to the change log.
  Future<void> addEntry(ChangeLogEntryModel entry);

  /// Mark an entry as synced.
  Future<void> markAsSynced(String entryId);

  /// Clear all synced entries (housekeeping).
  Future<void> clearSyncedEntries();
}
