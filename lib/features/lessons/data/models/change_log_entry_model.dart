import 'package:hive/hive.dart';
import 'package:lessons_poc/core/enums/change_operation.dart';
import 'package:lessons_poc/features/lessons/domain/entities/change_log_entry.dart';

part 'change_log_entry_model.g.dart';

/// Hive-compatible data model for [ChangeLogEntry].
@HiveType(typeId: 1)
class ChangeLogEntryModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String entityId;

  @HiveField(2)
  final int operationIndex;

  @HiveField(3)
  final int timestamp;

  @HiveField(4)
  final bool synced;

  @HiveField(5)
  final String? payload;

  ChangeLogEntryModel({
    required this.id,
    required this.entityId,
    required this.operationIndex,
    required this.timestamp,
    this.synced = false,
    this.payload,
  });

  /// Convert Domain entity → Data model.
  factory ChangeLogEntryModel.fromEntity(ChangeLogEntry entity) {
    return ChangeLogEntryModel(
      id: entity.id,
      entityId: entity.entityId,
      operationIndex: entity.operation.index,
      timestamp: entity.timestamp,
      synced: entity.synced,
      payload: entity.payload,
    );
  }

  /// Convert Data model → Domain entity.
  ChangeLogEntry toEntity() {
    return ChangeLogEntry(
      id: id,
      entityId: entityId,
      operation: ChangeOperation.values[operationIndex],
      timestamp: timestamp,
      synced: synced,
      payload: payload,
    );
  }
}
