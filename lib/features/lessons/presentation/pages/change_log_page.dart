import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:lessons_poc/core/enums/change_operation.dart';
import 'package:lessons_poc/features/lessons/domain/entities/change_log_entry.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_bloc.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_state.dart';

/// Debug view: displays the full Change Log / Queue.
class ChangeLogPage extends StatelessWidget {
  const ChangeLogPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Change Log (Debug)'),
      ),
      body: BlocBuilder<LessonBloc, LessonState>(
        builder: (context, state) {
          List<ChangeLogEntry> entries = [];
          if (state is LessonLoaded) {
            entries = state.changeLog;
          }

          if (entries.isEmpty) {
            return const Center(
              child: Text(
                'No change log entries.',
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return _ChangeLogTile(entry: entry);
            },
          );
        },
      ),
    );
  }
}

class _ChangeLogTile extends StatelessWidget {
  final ChangeLogEntry entry;

  const _ChangeLogTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final dateTime =
        DateTime.fromMillisecondsSinceEpoch(entry.timestamp).toLocal();
    final timeStr =
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}:'
        '${dateTime.second.toString().padLeft(2, '0')}';

    IconData icon;
    Color color;
    switch (entry.operation) {
      case ChangeOperation.create:
        icon = Icons.add_circle_outline;
        color = Colors.green;
        break;
      case ChangeOperation.update:
        icon = Icons.edit_outlined;
        color = Colors.blue;
        break;
      case ChangeOperation.delete:
        icon = Icons.delete_outline;
        color = Colors.red;
        break;
      case ChangeOperation.merge:
        icon = Icons.merge_type;
        color = Colors.purple;
        break;
    }

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 2),
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(
          '${entry.operation.name.toUpperCase()} — ${entry.entityId.substring(0, 8)}…',
          style: const TextStyle(fontFamily: 'monospace', fontSize: 13),
        ),
        subtitle: Text('Time: $timeStr'),
        trailing: entry.synced
            ? const Chip(
                label: Text('Synced', style: TextStyle(fontSize: 11)),
                backgroundColor: Colors.green,
                labelStyle: TextStyle(color: Colors.white),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              )
            : const Chip(
                label: Text('Pending', style: TextStyle(fontSize: 11)),
                backgroundColor: Colors.orange,
                labelStyle: TextStyle(color: Colors.white),
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
              ),
      ),
    );
  }
}
