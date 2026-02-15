import 'package:equatable/equatable.dart';
import 'package:lessons_poc/core/enums/change_operation.dart';

/// Domain entity representing a single entry in the Change Log.
/// Records every local mutation so the Sync Engine can replay them.
class ChangeLogEntry extends Equatable {
  /// Unique identifier of this log entry.
  final String id;

  /// The localId of the entity that was changed.
  final String entityId;

  /// The type of operation performed.
  final ChangeOperation operation;

  /// Timestamp when the change was recorded (milliseconds since epoch, UTC).
  final int timestamp;

  /// Whether this entry has been successfully synced to the remote.
  final bool synced;

  /// Optional JSON-encoded snapshot of the entity at the time of change.
  /// Useful for debugging and conflict resolution.
  final String? payload;

  const ChangeLogEntry({
    required this.id,
    required this.entityId,
    required this.operation,
    required this.timestamp,
    this.synced = false,
    this.payload,
  });

  ChangeLogEntry copyWith({
    String? id,
    String? entityId,
    ChangeOperation? operation,
    int? timestamp,
    bool? synced,
    String? payload,
  }) {
    return ChangeLogEntry(
      id: id ?? this.id,
      entityId: entityId ?? this.entityId,
      operation: operation ?? this.operation,
      timestamp: timestamp ?? this.timestamp,
      synced: synced ?? this.synced,
      payload: payload ?? this.payload,
    );
  }

  @override
  List<Object?> get props => [id, entityId, operation, timestamp, synced, payload];
}
