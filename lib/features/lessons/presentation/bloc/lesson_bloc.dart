import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'package:lessons_poc/core/enums/sync_status.dart';
import 'package:lessons_poc/core/usecases/usecase.dart';
import 'package:lessons_poc/features/lessons/domain/entities/change_log_entry.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/add_lesson.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/delete_lesson.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/get_change_log.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/get_lessons.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/sync_lessons.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/update_lesson.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_event.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_state.dart';

/// BLoC that mediates between the UI and Domain UseCases.
/// Contains zero business logic — all operations delegate to UseCases.
class LessonBloc extends Bloc<LessonEvent, LessonState> {
  final GetLessons getLessons;
  final AddLesson addLesson;
  final UpdateLesson updateLesson;
  final DeleteLesson deleteLesson;
  final SyncLessons syncLessons;
  final GetChangeLog getChangeLog;
  final Uuid _uuid;

  LessonBloc({
    required this.getLessons,
    required this.addLesson,
    required this.updateLesson,
    required this.deleteLesson,
    required this.syncLessons,
    required this.getChangeLog,
    Uuid? uuid,
  })  : _uuid = uuid ?? const Uuid(),
        super(const LessonInitial()) {
    on<LoadLessonsEvent>(_onLoadLessons);
    on<AddLessonEvent>(_onAddLesson);
    on<UpdateLessonEvent>(_onUpdateLesson);
    on<DeleteLessonEvent>(_onDeleteLesson);
    on<SyncLessonsEvent>(_onSyncLessons);
    on<LoadChangeLogEvent>(_onLoadChangeLog);
  }

  Future<void> _onLoadLessons(
      LoadLessonsEvent event, Emitter<LessonState> emit) async {
    emit(const LessonLoading());

    final result = await getLessons(const NoParams());

    result.fold(
      (failure) => emit(LessonError(failure.message)),
      (lessons) => emit(LessonLoaded(lessons: lessons)),
    );
  }

  Future<void> _onAddLesson(
      AddLessonEvent event, Emitter<LessonState> emit) async {
    final lesson = Lesson(
      localId: _uuid.v4(),
      title: event.title,
      content: event.content,
      revision: 1,
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      syncStatus: SyncStatus.pending,
    );

    final result = await addLesson(lesson);

    result.fold(
      (failure) => emit(LessonError(failure.message)),
      (_) => add(const LoadLessonsEvent()),
    );
  }

  Future<void> _onUpdateLesson(
      UpdateLessonEvent event, Emitter<LessonState> emit) async {
    final lesson = Lesson(
      localId: event.localId,
      title: event.title,
      content: event.content,
      revision: 0, // Will be recalculated in the repository
      updatedAt: DateTime.now().millisecondsSinceEpoch,
      syncStatus: SyncStatus.pending,
    );

    final result = await updateLesson(lesson);

    result.fold(
      (failure) => emit(LessonError(failure.message)),
      (_) => add(const LoadLessonsEvent()),
    );
  }

  Future<void> _onDeleteLesson(
      DeleteLessonEvent event, Emitter<LessonState> emit) async {
    final result = await deleteLesson(event.localId);

    result.fold(
      (failure) => emit(LessonError(failure.message)),
      (_) => add(const LoadLessonsEvent()),
    );
  }

  Future<void> _onSyncLessons(
      SyncLessonsEvent event, Emitter<LessonState> emit) async {
    // Preserve current lessons while syncing
    final currentLessons =
        state is LessonLoaded ? (state as LessonLoaded).lessons : <Lesson>[];
    final currentLog =
        state is LessonLoaded ? (state as LessonLoaded).changeLog : <ChangeLogEntry>[];

    emit(LessonSyncing(lessons: currentLessons, changeLog: currentLog));

    final result = await syncLessons(const NoParams());

    // Reload lessons after sync
    final lessonsResult = await getLessons(const NoParams());
    final logResult = await getChangeLog(const NoParams());

    lessonsResult.fold(
      (failure) => emit(LessonError(failure.message)),
      (lessons) {
        final log = logResult.fold<List<ChangeLogEntry>>((_) => currentLog, (entries) => entries);
        final syncMsg = result.fold(
          (failure) => 'Sync failed: ${failure.message}',
          (count) => 'Synced $count item(s) successfully',
        );
        emit(LessonLoaded(
          lessons: lessons,
          changeLog: log,
          syncMessage: syncMsg,
        ));
      },
    );
  }

  Future<void> _onLoadChangeLog(
      LoadChangeLogEvent event, Emitter<LessonState> emit) async {
    final result = await getChangeLog(const NoParams());

    if (state is LessonLoaded) {
      result.fold(
        (failure) => emit(LessonError(failure.message)),
        (entries) =>
            emit((state as LessonLoaded).copyWith(changeLog: entries)),
      );
    } else {
      // Load lessons first if not already loaded
      final lessonsResult = await getLessons(const NoParams());
      lessonsResult.fold(
        (failure) => emit(LessonError(failure.message)),
        (lessons) {
          result.fold(
            (failure) => emit(LessonLoaded(lessons: lessons)),
            (entries) =>
                emit(LessonLoaded(lessons: lessons, changeLog: entries)),
          );
        },
      );
    }
  }
}
