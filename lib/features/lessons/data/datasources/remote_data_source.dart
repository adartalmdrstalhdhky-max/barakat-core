import 'package:lessons_poc/features/lessons/data/models/lesson_model.dart';

/// Result returned by the remote data source for each sync operation.
class RemoteSyncResult {
  /// Whether the operation succeeded.
  final bool success;

  /// The server's version of the lesson (may differ if conflict resolved).
  final LessonModel? serverLesson;

  /// The server's version of the lesson BEFORE the conflicting edit.
  /// Used by the merge engine to detect which fields the server changed.
  final LessonModel? originalServerLesson;

  /// Whether a conflict was detected during this operation.
  final bool conflictDetected;

  /// Human-readable message (for debugging).
  final String message;

  const RemoteSyncResult({
    required this.success,
    this.serverLesson,
    this.originalServerLesson,
    this.conflictDetected = false,
    this.message = '',
  });
}

/// Abstract interface for the remote data source.
/// Can be replaced with a real REST API implementation later
/// without changing any other layer.
abstract class LessonRemoteDataSource {
  /// Push a lesson to the remote server (create or update).
  Future<RemoteSyncResult> pushLesson(LessonModel lesson);

  /// Notify the remote server of a deletion.
  Future<RemoteSyncResult> deleteLesson(String localId, String? remoteId);

  /// Fetch a single lesson from the remote by remoteId.
  Future<LessonModel?> fetchLesson(String remoteId);

  /// Fetch all lessons from the remote server.
  Future<List<LessonModel>> fetchAllLessons();
}
