import 'package:equatable/equatable.dart';
import 'package:lessons_poc/features/lessons/domain/entities/change_log_entry.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';

/// Base state for the Lessons BLoC.
abstract class LessonState extends Equatable {
  const LessonState();

  @override
  List<Object?> get props => [];
}

/// Initial state — no data loaded yet.
class LessonInitial extends LessonState {
  const LessonInitial();
}

/// Lessons are being loaded.
class LessonLoading extends LessonState {
  const LessonLoading();
}

/// Lessons loaded successfully.
class LessonLoaded extends LessonState {
  final List<Lesson> lessons;
  final List<ChangeLogEntry> changeLog;
  final String? syncMessage;

  const LessonLoaded({
    required this.lessons,
    this.changeLog = const [],
    this.syncMessage,
  });

  LessonLoaded copyWith({
    List<Lesson>? lessons,
    List<ChangeLogEntry>? changeLog,
    String? syncMessage,
    bool clearSyncMessage = false,
  }) {
    return LessonLoaded(
      lessons: lessons ?? this.lessons,
      changeLog: changeLog ?? this.changeLog,
      syncMessage: clearSyncMessage ? null : (syncMessage ?? this.syncMessage),
    );
  }

  @override
  List<Object?> get props => [lessons, changeLog, syncMessage];
}

/// An error occurred.
class LessonError extends LessonState {
  final String message;

  const LessonError(this.message);

  @override
  List<Object?> get props => [message];
}

/// Sync is in progress.
class LessonSyncing extends LessonState {
  final List<Lesson> lessons;
  final List<ChangeLogEntry> changeLog;

  const LessonSyncing({
    required this.lessons,
    this.changeLog = const [],
  });

  @override
  List<Object?> get props => [lessons, changeLog];
}
