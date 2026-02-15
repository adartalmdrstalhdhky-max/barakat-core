import 'package:get_it/get_it.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:lessons_poc/features/lessons/data/datasources/fake_remote_data_source.dart';
import 'package:lessons_poc/features/lessons/data/datasources/hive_local_data_source.dart';
import 'package:lessons_poc/features/lessons/data/datasources/local_data_source.dart';
import 'package:lessons_poc/features/lessons/data/datasources/remote_data_source.dart';
import 'package:lessons_poc/features/lessons/data/models/change_log_entry_model.dart';
import 'package:lessons_poc/features/lessons/data/models/lesson_model.dart';
import 'package:lessons_poc/features/lessons/data/repositories/change_log_repository_impl.dart';
import 'package:lessons_poc/features/lessons/data/repositories/lesson_repository_impl.dart';
import 'package:lessons_poc/features/lessons/data/sync/sync_engine.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/change_log_repository.dart';
import 'package:lessons_poc/features/lessons/domain/repositories/lesson_repository.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/add_lesson.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/delete_lesson.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/get_change_log.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/get_lessons.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/sync_lessons.dart';
import 'package:lessons_poc/features/lessons/domain/usecases/update_lesson.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_bloc.dart';

/// Global service locator.
final sl = GetIt.instance;

/// Initialize all dependencies.
/// Must be called before runApp().
Future<void> initDependencies() async {
  // ─── Hive ───────────────────────────────────────────────────
  await Hive.initFlutter();
  Hive.registerAdapter(LessonModelAdapter());
  Hive.registerAdapter(ChangeLogEntryModelAdapter());

  final lessonBox = await Hive.openBox<LessonModel>('lessons');
  final changeLogBox =
      await Hive.openBox<ChangeLogEntryModel>('change_log');

  // ─── Data Sources ───────────────────────────────────────────
  sl.registerLazySingleton<LessonLocalDataSource>(
    () => HiveLessonLocalDataSource(lessonBox),
  );
  sl.registerLazySingleton<ChangeLogLocalDataSource>(
    () => HiveChangeLogLocalDataSource(changeLogBox),
  );
  sl.registerLazySingleton<LessonRemoteDataSource>(
    () => FakeLessonRemoteDataSource(),
  );

  // ─── Sync Engine ───────────────────────────────────────────
  sl.registerLazySingleton<SyncEngine>(
    () => SyncEngine(
      localDataSource: sl<LessonLocalDataSource>(),
      changeLogDataSource: sl<ChangeLogLocalDataSource>(),
      remoteDataSource: sl<LessonRemoteDataSource>(),
    ),
  );

  // ─── Repositories ──────────────────────────────────────────
  sl.registerLazySingleton<LessonRepository>(
    () => LessonRepositoryImpl(
      localDataSource: sl<LessonLocalDataSource>(),
      changeLogDataSource: sl<ChangeLogLocalDataSource>(),
      syncEngine: sl<SyncEngine>(),
    ),
  );
  sl.registerLazySingleton<ChangeLogRepository>(
    () => ChangeLogRepositoryImpl(
      changeLogDataSource: sl<ChangeLogLocalDataSource>(),
    ),
  );

  // ─── Use Cases ─────────────────────────────────────────────
  sl.registerLazySingleton(() => GetLessons(sl<LessonRepository>()));
  sl.registerLazySingleton(() => AddLesson(sl<LessonRepository>()));
  sl.registerLazySingleton(() => UpdateLesson(sl<LessonRepository>()));
  sl.registerLazySingleton(() => DeleteLesson(sl<LessonRepository>()));
  sl.registerLazySingleton(() => SyncLessons(sl<LessonRepository>()));
  sl.registerLazySingleton(() => GetChangeLog(sl<ChangeLogRepository>()));

  // ─── BLoC ──────────────────────────────────────────────────
  sl.registerFactory(
    () => LessonBloc(
      getLessons: sl<GetLessons>(),
      addLesson: sl<AddLesson>(),
      updateLesson: sl<UpdateLesson>(),
      deleteLesson: sl<DeleteLesson>(),
      syncLessons: sl<SyncLessons>(),
      getChangeLog: sl<GetChangeLog>(),
    ),
  );
}
