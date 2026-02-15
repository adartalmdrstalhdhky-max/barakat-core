import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:lessons_poc/core/enums/sync_status.dart';
import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_bloc.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_event.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_state.dart';
import 'package:lessons_poc/features/lessons/presentation/pages/add_edit_lesson_page.dart';
import 'package:lessons_poc/features/lessons/presentation/pages/change_log_page.dart';

/// Screen 1: Displays all active lessons with sync status and a sync button.
class LessonListPage extends StatelessWidget {
  const LessonListPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lessons (Offline-First PoC)'),
        actions: [
          // Debug: View Change Log
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Change Log',
            onPressed: () {
              context.read<LessonBloc>().add(const LoadChangeLogEvent());
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BlocProvider.value(
                    value: context.read<LessonBloc>(),
                    child: const ChangeLogPage(),
                  ),
                ),
              );
            },
          ),
          // Sync button
          BlocBuilder<LessonBloc, LessonState>(
            builder: (context, state) {
              final isSyncing = state is LessonSyncing;
              return IconButton(
                icon: isSyncing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.sync),
                tooltip: 'Sync Now',
                onPressed: isSyncing
                    ? null
                    : () {
                        context
                            .read<LessonBloc>()
                            .add(const SyncLessonsEvent());
                      },
              );
            },
          ),
        ],
      ),
      body: BlocConsumer<LessonBloc, LessonState>(
        listener: (context, state) {
          if (state is LessonLoaded && state.syncMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.syncMessage!),
                duration: const Duration(seconds: 3),
              ),
            );
          }
          if (state is LessonError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          if (state is LessonLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          List<Lesson> lessons = [];
          if (state is LessonLoaded) {
            lessons = state.lessons;
          } else if (state is LessonSyncing) {
            lessons = state.lessons;
          }

          if (lessons.isEmpty) {
            return const Center(
              child: Text(
                'No lessons yet.\nTap + to add one.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: lessons.length,
            itemBuilder: (context, index) {
              final lesson = lessons[index];
              return _LessonTile(lesson: lesson);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: context.read<LessonBloc>(),
                child: const AddEditLessonPage(),
              ),
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}

class _LessonTile extends StatelessWidget {
  final Lesson lesson;

  const _LessonTile({required this.lesson});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        title: Text(
          lesson.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          lesson.content.length > 80
              ? '${lesson.content.substring(0, 80)}…'
              : lesson.content,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        trailing: _SyncStatusBadge(status: lesson.syncStatus),
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => BlocProvider.value(
                value: context.read<LessonBloc>(),
                child: AddEditLessonPage(lesson: lesson),
              ),
            ),
          );
        },
        onLongPress: () {
          _showDeleteDialog(context, lesson);
        },
      ),
    );
  }

  void _showDeleteDialog(BuildContext context, Lesson lesson) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Lesson'),
        content: Text('Are you sure you want to delete "${lesson.title}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              context
                  .read<LessonBloc>()
                  .add(DeleteLessonEvent(localId: lesson.localId));
              Navigator.of(ctx).pop();
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

class _SyncStatusBadge extends StatelessWidget {
  final SyncStatus status;

  const _SyncStatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;
    String label;

    switch (status) {
      case SyncStatus.pending:
        icon = Icons.cloud_upload_outlined;
        color = Colors.orange;
        label = 'Pending';
        break;
      case SyncStatus.syncing:
        icon = Icons.sync;
        color = Colors.blue;
        label = 'Syncing';
        break;
      case SyncStatus.synced:
        icon = Icons.cloud_done;
        color = Colors.green;
        label = 'Synced';
        break;
      case SyncStatus.failed:
        icon = Icons.cloud_off;
        color = Colors.red;
        label = 'Failed';
        break;
    }

    return Tooltip(
      message: label,
      child: Chip(
        avatar: Icon(icon, size: 16, color: color),
        label: Text(
          label,
          style: TextStyle(fontSize: 11, color: color),
        ),
        padding: EdgeInsets.zero,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    );
  }
}
