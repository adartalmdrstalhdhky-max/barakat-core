import 'dart:convert';

import 'package:lessons_poc/core/enums/change_operation.dart';
import 'package:lessons_poc/core/enums/sync_status.dart';
import 'package:lessons_poc/features/lessons/data/datasources/local_data_source.dart';
import 'package:lessons_poc/features/lessons/data/datasources/remote_data_source.dart';
import 'package:lessons_poc/features/lessons/data/models/change_log_entry_model.dart';
import 'package:lessons_poc/features/lessons/data/models/lesson_model.dart';
import 'package:uuid/uuid.dart';

/// Result of a full sync run.
class SyncReport {
  final int totalEntries;
  final int successCount;
  final int failedCount;
  final int conflictsResolved;
  final List<String> messages;

  const SyncReport({
    required this.totalEntries,
    required this.successCount,
    required this.failedCount,
    required this.conflictsResolved,
    required this.messages,
  });

  @override
  String toString() =>
      'SyncReport(total=$totalEntries, success=$successCount, '
      'failed=$failedCount, conflicts=$conflictsResolved)';
}

/// The Sync Engine processes unsynced change log entries and pushes them
/// to the remote data source. It handles:
///
/// 1. Replaying the change log in order.
/// 2. Pushing creates/updates/deletes to the remote.
/// 3. Detecting and resolving conflicts (last-write-wins strategy).
/// 4. Updating local state after successful sync.
///
/// This class is fully testable and has no Flutter dependencies.
class SyncEngine {
  final LessonLocalDataSource _localDataSource;
  final ChangeLogLocalDataSource _changeLogDataSource;
  final LessonRemoteDataSource _remoteDataSource;
  final Uuid _uuid;

  SyncEngine({
    required LessonLocalDataSource localDataSource,
    required ChangeLogLocalDataSource changeLogDataSource,
    required LessonRemoteDataSource remoteDataSource,
    Uuid? uuid,
  })  : _localDataSource = localDataSource,
        _changeLogDataSource = changeLogDataSource,
        _remoteDataSource = remoteDataSource,
        _uuid = uuid ?? const Uuid();

  /// Run a full synchronization pass.
  ///
  /// Processes all unsynced change log entries in chronological order.
  /// Returns a [SyncReport] summarising the results.
  Future<SyncReport> synchronize() async {
    final unsyncedEntries = await _changeLogDataSource.getUnsyncedEntries();

    int successCount = 0;
    int failedCount = 0;
    int conflictsResolved = 0;
    final messages = <String>[];

    for (final entry in unsyncedEntries) {
      try {
        final operation = ChangeOperation.values[entry.operationIndex];

        switch (operation) {
          case ChangeOperation.create:
          case ChangeOperation.update:
            final result = await _syncCreateOrUpdate(entry);
            if (result.success) {
              successCount++;
              await _changeLogDataSource.markAsSynced(entry.id);
              if (result.merged) conflictsResolved++;
            } else {
              failedCount++;
              messages.add(
                  'Failed to sync ${operation.name} for entity ${entry.entityId}');
            }
            break;

          case ChangeOperation.delete:
            final result = await _syncDelete(entry);
            if (result) {
              successCount++;
              await _changeLogDataSource.markAsSynced(entry.id);
            } else {
              failedCount++;
              messages.add(
                  'Failed to sync delete for entity ${entry.entityId}');
            }
            break;

          case ChangeOperation.merge:
            // Merge entries are produced by the engine itself;
            // they are already synced at creation time.
            await _changeLogDataSource.markAsSynced(entry.id);
            successCount++;
            break;
        }
      } catch (e) {
        failedCount++;
        messages.add('Error syncing entry ${entry.id}: $e');
      }
    }

    // After sync, resolve any conflicts that were detected
    conflictsResolved = await _resolveConflicts();
    if (conflictsResolved > 0) {
      messages.add('Resolved $conflictsResolved conflict(s)');
    }

    return SyncReport(
      totalEntries: unsyncedEntries.length,
      successCount: successCount,
      failedCount: failedCount,
      conflictsResolved: conflictsResolved,
      messages: messages,
    );
  }

  /// Push a create or update operation to the remote.
  /// Returns a [_SyncOpResult] indicating success and whether a merge occurred.
  Future<_SyncOpResult> _syncCreateOrUpdate(ChangeLogEntryModel entry) async {
    final lesson = await _localDataSource.getLessonById(entry.entityId);
    if (lesson == null) return const _SyncOpResult(success: true); // deleted locally; skip.

    // Mark as syncing locally
    final syncingLesson = LessonModel(
      localId: lesson.localId,
      remoteId: lesson.remoteId,
      title: lesson.title,
      content: lesson.content,
      revision: lesson.revision,
      updatedAt: lesson.updatedAt,
      syncStatusIndex: SyncStatus.syncing.index,
      deletedAt: lesson.deletedAt,
    );
    await _localDataSource.upsertLesson(syncingLesson);

    final result = await _remoteDataSource.pushLesson(lesson);

    if (!result.success) {
      // Revert to failed status
      final failedLesson = LessonModel(
        localId: lesson.localId,
        remoteId: lesson.remoteId,
        title: lesson.title,
        content: lesson.content,
        revision: lesson.revision,
        updatedAt: lesson.updatedAt,
        syncStatusIndex: SyncStatus.failed.index,
        deletedAt: lesson.deletedAt,
      );
      await _localDataSource.upsertLesson(failedLesson);
      return const _SyncOpResult(success: false);
    }

    if (result.conflictDetected && result.serverLesson != null) {
      // --- Field-Level Merge ---
      final serverLesson = result.serverLesson!;
      final originalServer = result.originalServerLesson;
      final mergedLesson = _mergeLessons(lesson, serverLesson, originalServer);
      await _localDataSource.upsertLesson(mergedLesson);

      // Record a MERGE entry in the Change Log
      final mergeLogEntry = ChangeLogEntryModel(
        id: _uuid.v4(),
        entityId: lesson.localId,
        operationIndex: ChangeOperation.merge.index,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        synced: true,
        payload: mergedLesson.toJsonString(),
      );
      await _changeLogDataSource.addEntry(mergeLogEntry);

      return const _SyncOpResult(success: true, merged: true);
    } else if (result.serverLesson != null) {
      // Normal success — update local with server response (gets remoteId, etc.)
      final synced = LessonModel(
        localId: lesson.localId,
        remoteId: result.serverLesson!.remoteId,
        title: lesson.title,
        content: lesson.content,
        revision: lesson.revision,
        updatedAt: lesson.updatedAt,
        syncStatusIndex: SyncStatus.synced.index,
        deletedAt: lesson.deletedAt,
      );
      await _localDataSource.upsertLesson(synced);
    }

    return const _SyncOpResult(success: true);
  }

  /// Push a delete operation to the remote.
  Future<bool> _syncDelete(ChangeLogEntryModel entry) async {
    final lesson = await _localDataSource.getLessonById(entry.entityId);

    // Extract remoteId from the lesson or from the payload
    String? remoteId;
    if (lesson != null) {
      remoteId = lesson.remoteId;
    } else if (entry.payload != null) {
      try {
        final payload = jsonDecode(entry.payload!);
        remoteId = payload['remoteId'] as String?;
      } catch (_) {}
    }

    final result =
        await _remoteDataSource.deleteLesson(entry.entityId, remoteId);

    if (!result.success) return false;

    // After successful remote delete, hard-delete locally
    if (lesson != null) {
      await _localDataSource.hardDeleteLesson(entry.entityId);
    }

    return true;
  }

  /// Field-level merge strategy.
  ///
  /// If [originalServer] is available (the server state BEFORE the conflicting
  /// edit), we can detect exactly which fields the server changed vs which
  /// fields the local client changed:
  ///
  /// * If only local changed a field → keep local value.
  /// * If only server changed a field → keep server value.
  /// * If BOTH changed the same field → Last-Write-Wins based on `updatedAt`.
  ///
  /// If [originalServer] is null, we fall back to pure Last-Write-Wins.
  LessonModel _mergeLessons(
    LessonModel local,
    LessonModel server,
    LessonModel? originalServer,
  ) {
    if (originalServer == null) {
      // No baseline available — fall back to LWW
      return _lastWriteWins(local, server);
    }

    // Detect which side changed each field relative to the original server
    // (the "common ancestor" / base version).
    final localChangedTitle = local.title != originalServer.title;
    final serverChangedTitle = server.title != originalServer.title;

    final localChangedContent = local.content != originalServer.content;
    final serverChangedContent = server.content != originalServer.content;

    // --- Merge title ---
    String mergedTitle;
    if (localChangedTitle && !serverChangedTitle) {
      mergedTitle = local.title; // only local changed → keep local
    } else if (!localChangedTitle && serverChangedTitle) {
      mergedTitle = server.title; // only server changed → keep server
    } else if (localChangedTitle && serverChangedTitle) {
      // Both changed → LWW
      mergedTitle =
          local.updatedAt >= server.updatedAt ? local.title : server.title;
    } else {
      mergedTitle = local.title; // neither changed → keep as-is
    }

    // --- Merge content ---
    String mergedContent;
    if (localChangedContent && !serverChangedContent) {
      mergedContent = local.content;
    } else if (!localChangedContent && serverChangedContent) {
      mergedContent = server.content;
    } else if (localChangedContent && serverChangedContent) {
      mergedContent = local.updatedAt >= server.updatedAt
          ? local.content
          : server.content;
    } else {
      mergedContent = local.content;
    }

    final maxRevision =
        local.revision > server.revision ? local.revision : server.revision;

    return LessonModel(
      localId: local.localId,
      remoteId: server.remoteId,
      title: mergedTitle,
      content: mergedContent,
      revision: maxRevision + 1,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      syncStatusIndex: SyncStatus.synced.index,
      deletedAt: local.deletedAt ?? server.deletedAt,
    );
  }

  /// Pure Last-Write-Wins fallback when no original server baseline is
  /// available.
  LessonModel _lastWriteWins(LessonModel local, LessonModel server) {
    if (local.updatedAt > server.updatedAt) {
      // Local wins — keep local data but accept remoteId and bump revision
      return LessonModel(
        localId: local.localId,
        remoteId: server.remoteId,
        title: local.title,
        content: local.content,
        revision: local.revision + 1,
        updatedAt: local.updatedAt,
        syncStatusIndex: SyncStatus.synced.index,
        deletedAt: local.deletedAt,
      );
    } else {
      // Server wins (or tie) — accept server data
      return LessonModel(
        localId: local.localId,
        remoteId: server.remoteId,
        title: server.title,
        content: server.content,
        revision: server.revision,
        updatedAt: server.updatedAt,
        syncStatusIndex: SyncStatus.synced.index,
        deletedAt: server.deletedAt,
      );
    }
  }

  /// Post-sync pass: look for any lessons still in [SyncStatus.failed]
  /// and retry them once.
  Future<int> _resolveConflicts() async {
    final allLessons = await _localDataSource.getAllLessons();
    int resolved = 0;

    for (final lesson in allLessons) {
      if (lesson.syncStatusIndex == SyncStatus.failed.index) {
        // Attempt to re-push
        final result = await _remoteDataSource.pushLesson(lesson);
        if (result.success && result.serverLesson != null) {
          final synced = LessonModel(
            localId: lesson.localId,
            remoteId: result.serverLesson!.remoteId,
            title: lesson.title,
            content: lesson.content,
            revision: lesson.revision,
            updatedAt: lesson.updatedAt,
            syncStatusIndex: SyncStatus.synced.index,
            deletedAt: lesson.deletedAt,
          );
          await _localDataSource.upsertLesson(synced);
          resolved++;
        }
      }
    }

    return resolved;
  }
}

/// Internal helper to carry the result of a create/update sync operation.
class _SyncOpResult {
  final bool success;
  final bool merged;

  const _SyncOpResult({required this.success, this.merged = false});
}
