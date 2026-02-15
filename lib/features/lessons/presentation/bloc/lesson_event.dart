import 'package:equatable/equatable.dart';

/// Base event for the Lessons BLoC.
abstract class LessonEvent extends Equatable {
  const LessonEvent();

  @override
  List<Object?> get props => [];
}

/// Load all active lessons from local storage.
class LoadLessonsEvent extends LessonEvent {
  const LoadLessonsEvent();
}

/// Add a new lesson.
class AddLessonEvent extends LessonEvent {
  final String title;
  final String content;

  const AddLessonEvent({required this.title, required this.content});

  @override
  List<Object?> get props => [title, content];
}

/// Update an existing lesson.
class UpdateLessonEvent extends LessonEvent {
  final String localId;
  final String title;
  final String content;

  const UpdateLessonEvent({
    required this.localId,
    required this.title,
    required this.content,
  });

  @override
  List<Object?> get props => [localId, title, content];
}

/// Soft-delete a lesson.
class DeleteLessonEvent extends LessonEvent {
  final String localId;

  const DeleteLessonEvent({required this.localId});

  @override
  List<Object?> get props => [localId];
}

/// Trigger manual sync.
class SyncLessonsEvent extends LessonEvent {
  const SyncLessonsEvent();
}

/// Load the change log (for debug view).
class LoadChangeLogEvent extends LessonEvent {
  const LoadChangeLogEvent();
}
