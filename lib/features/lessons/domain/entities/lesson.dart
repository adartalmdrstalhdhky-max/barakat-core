import 'package:equatable/equatable.dart';
import 'package:lessons_poc/core/enums/sync_status.dart';

/// Domain entity representing a Lesson.
/// Pure Dart — no Flutter, no implementation details.
class Lesson extends Equatable {
  /// Locally generated unique identifier (UUID).
  final String localId;

  /// Remote identifier assigned by the server. Null until first sync.
  final String? remoteId;

  /// Title of the lesson.
  final String title;

  /// Body / content of the lesson.
  final String content;

  /// Monotonically increasing revision number used for conflict detection.
  final int revision;

  /// Timestamp of the last local update (milliseconds since epoch, UTC).
  final int updatedAt;

  /// Current synchronization status.
  final SyncStatus syncStatus;

  /// Soft-delete timestamp. Null means the lesson is active.
  final int? deletedAt;

  const Lesson({
    required this.localId,
    this.remoteId,
    required this.title,
    required this.content,
    required this.revision,
    required this.updatedAt,
    required this.syncStatus,
    this.deletedAt,
  });

  /// Whether this lesson has been soft-deleted.
  bool get isDeleted => deletedAt != null;

  /// Create a copy with optional field overrides.
  Lesson copyWith({
    String? localId,
    String? remoteId,
    String? title,
    String? content,
    int? revision,
    int? updatedAt,
    SyncStatus? syncStatus,
    int? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Lesson(
      localId: localId ?? this.localId,
      remoteId: remoteId ?? this.remoteId,
      title: title ?? this.title,
      content: content ?? this.content,
      revision: revision ?? this.revision,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  @override
  List<Object?> get props => [
        localId,
        remoteId,
        title,
        content,
        revision,
        updatedAt,
        syncStatus,
        deletedAt,
      ];
}
