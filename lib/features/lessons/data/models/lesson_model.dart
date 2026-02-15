import 'dart:convert';

import 'package:hive/hive.dart';
import 'package:lessons_poc/core/enums/sync_status.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';

part 'lesson_model.g.dart';

/// Hive-compatible data model for [Lesson].
/// Maps between Hive storage format and the Domain entity.
@HiveType(typeId: 0)
class LessonModel extends HiveObject {
  @HiveField(0)
  final String localId;

  @HiveField(1)
  final String? remoteId;

  @HiveField(2)
  final String title;

  @HiveField(3)
  final String content;

  @HiveField(4)
  final int revision;

  @HiveField(5)
  final int updatedAt;

  @HiveField(6)
  final int syncStatusIndex;

  @HiveField(7)
  final int? deletedAt;

  LessonModel({
    required this.localId,
    this.remoteId,
    required this.title,
    required this.content,
    required this.revision,
    required this.updatedAt,
    required this.syncStatusIndex,
    this.deletedAt,
  });

  /// Convert Domain entity → Data model.
  factory LessonModel.fromEntity(Lesson entity) {
    return LessonModel(
      localId: entity.localId,
      remoteId: entity.remoteId,
      title: entity.title,
      content: entity.content,
      revision: entity.revision,
      updatedAt: entity.updatedAt,
      syncStatusIndex: entity.syncStatus.index,
      deletedAt: entity.deletedAt,
    );
  }

  /// Convert Data model → Domain entity.
  Lesson toEntity() {
    return Lesson(
      localId: localId,
      remoteId: remoteId,
      title: title,
      content: content,
      revision: revision,
      updatedAt: updatedAt,
      syncStatus: SyncStatus.values[syncStatusIndex],
      deletedAt: deletedAt,
    );
  }

  /// Serialize to JSON map (used for change log payloads).
  Map<String, dynamic> toJson() {
    return {
      'localId': localId,
      'remoteId': remoteId,
      'title': title,
      'content': content,
      'revision': revision,
      'updatedAt': updatedAt,
      'syncStatusIndex': syncStatusIndex,
      'deletedAt': deletedAt,
    };
  }

  /// Serialize to JSON string.
  String toJsonString() => jsonEncode(toJson());

  /// Deserialize from JSON map.
  factory LessonModel.fromJson(Map<String, dynamic> json) {
    return LessonModel(
      localId: json['localId'] as String,
      remoteId: json['remoteId'] as String?,
      title: json['title'] as String,
      content: json['content'] as String,
      revision: json['revision'] as int,
      updatedAt: json['updatedAt'] as int,
      syncStatusIndex: json['syncStatusIndex'] as int,
      deletedAt: json['deletedAt'] as int?,
    );
  }
}
