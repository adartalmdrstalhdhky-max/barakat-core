import 'package:hive/hive.dart';
import 'package:lessons_poc/features/lessons/data/datasources/local_data_source.dart';
import 'package:lessons_poc/features/lessons/data/models/lesson_model.dart';
import 'package:lessons_poc/features/lessons/data/models/change_log_entry_model.dart';

/// Hive-based implementation of [LessonLocalDataSource].
class HiveLessonLocalDataSource implements LessonLocalDataSource {
  final Box<LessonModel> _lessonBox;

  HiveLessonLocalDataSource(this._lessonBox);

  @override
  Future<List<LessonModel>> getAllLessons() async {
    return _lessonBox.values.toList();
  }

  @override
  Future<LessonModel?> getLessonById(String localId) async {
    return _lessonBox.get(localId);
  }

  @override
  Future<void> upsertLesson(LessonModel lesson) async {
    await _lessonBox.put(lesson.localId, lesson);
  }

  @override
  Future<void> hardDeleteLesson(String localId) async {
    await _lessonBox.delete(localId);
  }
}

/// Hive-based implementation of [ChangeLogLocalDataSource].
class HiveChangeLogLocalDataSource implements ChangeLogLocalDataSource {
  final Box<ChangeLogEntryModel> _changeLogBox;

  HiveChangeLogLocalDataSource(this._changeLogBox);

  @override
  Future<List<ChangeLogEntryModel>> getUnsyncedEntries() async {
    final entries = _changeLogBox.values
        .where((e) => !e.synced)
        .toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return entries;
  }

  @override
  Future<List<ChangeLogEntryModel>> getAllEntries() async {
    final entries = _changeLogBox.values.toList()
      ..sort((a, b) => a.timestamp.compareTo(b.timestamp));
    return entries;
  }

  @override
  Future<void> addEntry(ChangeLogEntryModel entry) async {
    await _changeLogBox.put(entry.id, entry);
  }

  @override
  Future<void> markAsSynced(String entryId) async {
    final entry = _changeLogBox.get(entryId);
    if (entry != null) {
      final updated = ChangeLogEntryModel(
        id: entry.id,
        entityId: entry.entityId,
        operationIndex: entry.operationIndex,
        timestamp: entry.timestamp,
        synced: true,
        payload: entry.payload,
      );
      await _changeLogBox.put(entryId, updated);
    }
  }

  @override
  Future<void> clearSyncedEntries() async {
    final syncedKeys = _changeLogBox.keys
        .where((key) => _changeLogBox.get(key)?.synced == true)
        .toList();
    await _changeLogBox.deleteAll(syncedKeys);
  }
}
