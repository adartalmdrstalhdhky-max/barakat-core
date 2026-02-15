import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:lessons_poc/core/di/injection_container.dart' as di;
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_bloc.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_event.dart';
import 'package:lessons_poc/features/lessons/presentation/pages/lesson_list_page.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.initDependencies();
  runApp(const LessonsPocApp());
}

class LessonsPocApp extends StatelessWidget {
  const LessonsPocApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Lessons PoC – Offline-First',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: Brightness.light,
      ),
      home: BlocProvider(
        create: (_) => di.sl<LessonBloc>()..add(const LoadLessonsEvent()),
        child: const LessonListPage(),
      ),
    );
  }
}
