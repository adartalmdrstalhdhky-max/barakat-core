import 'dart:math';

import 'package:lessons_poc/core/enums/sync_status.dart';
import 'package:lessons_poc/features/lessons/data/datasources/remote_data_source.dart';
import 'package:lessons_poc/features/lessons/data/models/lesson_model.dart';
import 'package:uuid/uuid.dart';

/// Fake implementation of [LessonRemoteDataSource] that simulates:
/// - Network delay (200–800 ms)
/// - Random failures (~10% chance)
/// - Conflict scenarios (~15% chance on updates)
///
/// Stores data in memory to mimic a server database.
class FakeLessonRemoteDataSource implements LessonRemoteDataSource {
  final _uuid = const Uuid();
  final _random = Random();

  /// In-memory "server database" keyed by remoteId.
  final Map<String, LessonModel> _serverStore = {};

  /// Map from localId → remoteId to track which local lessons
  /// have been assigned a remote identity.
  final Map<String, String> _localToRemoteMap = {};

  /// Simulates network latency.
  Future<void> _simulateDelay() async {
    final ms = 200 + _random.nextInt(600); // 200–800 ms
    await Future.delayed(Duration(milliseconds: ms));
  }

  /// Returns true ~[percent]% of the time.
  bool _shouldFail({int percent = 10}) {
    return _random.nextInt(100) < percent;
  }

  /// Set to `true` to force every update to trigger a conflict (for demos).
  /// Set back to `false` to restore the original ~15% random behaviour.
  bool forceConflict = true;

  /// Returns true ~[percent]% of the time, or always if [forceConflict] is on.
  bool _shouldConflict({int percent = 15}) {
    if (forceConflict) return true;
    return _random.nextInt(100) < percent;
  }

  @override
  Future<RemoteSyncResult> pushLesson(LessonModel lesson) async {
    await _simulateDelay();

    // Simulate random failure
    if (_shouldFail()) {
      return const RemoteSyncResult(
        success: false,
        message: 'Simulated network error',
      );
    }

    // Check if this lesson already exists on the server
    final existingRemoteId = _localToRemoteMap[lesson.localId];

    if (existingRemoteId != null) {
      // --- UPDATE path ---
      final serverVersion = _serverStore[existingRemoteId];

      // Simulate a REAL field-level conflict:
      // The server modifies CONTENT while the local client modified TITLE.
      // This allows the merge engine to keep both changes.
      if (serverVersion != null && _shouldConflict()) {
        // Save the original server version before mutation (for merge comparison)
        final originalServer = LessonModel(
          localId: serverVersion.localId,
          remoteId: serverVersion.remoteId,
          title: serverVersion.title,
          content: serverVersion.content,
          revision: serverVersion.revision,
          updatedAt: serverVersion.updatedAt,
          syncStatusIndex: serverVersion.syncStatusIndex,
          deletedAt: serverVersion.deletedAt,
        );

        // Server modifies CONTENT (different field than the client's title edit)
        final conflictingServer = LessonModel(
          localId: serverVersion.localId,
          remoteId: serverVersion.remoteId,
          title: serverVersion.title, // server keeps its own title
          content: '${serverVersion.content} [server-updated]',
          revision: serverVersion.revision + 1,
          updatedAt: DateTime.now().millisecondsSinceEpoch,
          syncStatusIndex: SyncStatus.synced.index,
          deletedAt: serverVersion.deletedAt,
        );
        _serverStore[existingRemoteId] = conflictingServer;

        return RemoteSyncResult(
          success: true,
          serverLesson: conflictingServer,
          originalServerLesson: originalServer,
          conflictDetected: true,
          message: 'Conflict detected: server modified content, client modified title',
        );
      }

      // Normal update — accept client version
      final updated = LessonModel(
        localId: lesson.localId,
        remoteId: existingRemoteId,
        title: lesson.title,
        content: lesson.content,
        revision: lesson.revision,
        updatedAt: lesson.updatedAt,
        syncStatusIndex: SyncStatus.synced.index,
        deletedAt: lesson.deletedAt,
      );
      _serverStore[existingRemoteId] = updated;

      return RemoteSyncResult(
        success: true,
        serverLesson: updated,
        message: 'Updated on server',
      );
    } else {
      // --- CREATE path ---
      final remoteId = _uuid.v4();
      _localToRemoteMap[lesson.localId] = remoteId;

      final created = LessonModel(
        localId: lesson.localId,
        remoteId: remoteId,
        title: lesson.title,
        content: lesson.content,
        revision: lesson.revision,
        updatedAt: lesson.updatedAt,
        syncStatusIndex: SyncStatus.synced.index,
        deletedAt: lesson.deletedAt,
      );
      _serverStore[remoteId] = created;

      return RemoteSyncResult(
        success: true,
        serverLesson: created,
        message: 'Created on server with remoteId=$remoteId',
      );
    }
  }

  @override
  Future<RemoteSyncResult> deleteLesson(
      String localId, String? remoteId) async {
    await _simulateDelay();

    if (_shouldFail()) {
      return const RemoteSyncResult(
        success: false,
        message: 'Simulated network error on delete',
      );
    }

    final effectiveRemoteId = remoteId ?? _localToRemoteMap[localId];
    if (effectiveRemoteId != null) {
      _serverStore.remove(effectiveRemoteId);
      _localToRemoteMap.remove(localId);
    }

    return const RemoteSyncResult(
      success: true,
      message: 'Deleted on server',
    );
  }

  @override
  Future<LessonModel?> fetchLesson(String remoteId) async {
    await _simulateDelay();
    return _serverStore[remoteId];
  }

  @override
  Future<List<LessonModel>> fetchAllLessons() async {
    await _simulateDelay();
    return _serverStore.values.toList();
  }
}
