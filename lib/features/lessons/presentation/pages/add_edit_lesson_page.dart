import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:lessons_poc/features/lessons/domain/entities/lesson.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_bloc.dart';
import 'package:lessons_poc/features/lessons/presentation/bloc/lesson_event.dart';

/// Screen 2: Add or Edit a Lesson.
class AddEditLessonPage extends StatefulWidget {
  /// If provided, the page is in "Edit" mode; otherwise "Add" mode.
  final Lesson? lesson;

  const AddEditLessonPage({super.key, this.lesson});

  @override
  State<AddEditLessonPage> createState() => _AddEditLessonPageState();
}

class _AddEditLessonPageState extends State<AddEditLessonPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _contentController;

  bool get isEditing => widget.lesson != null;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.lesson?.title ?? '');
    _contentController =
        TextEditingController(text: widget.lesson?.content ?? '');
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final title = _titleController.text.trim();
    final content = _contentController.text.trim();

    if (isEditing) {
      context.read<LessonBloc>().add(UpdateLessonEvent(
            localId: widget.lesson!.localId,
            title: title,
            content: content,
          ));
    } else {
      context.read<LessonBloc>().add(AddLessonEvent(
            title: title,
            content: content,
          ));
    }

    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Lesson' : 'Add Lesson'),
        actions: [
          IconButton(
            icon: const Icon(Icons.check),
            tooltip: 'Save',
            onPressed: _save,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Title is required';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              Expanded(
                child: TextFormField(
                  controller: _contentController,
                  decoration: const InputDecoration(
                    labelText: 'Content',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Content is required';
                    }
                    return null;
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (isEditing)
                Text(
                  'Local ID: ${widget.lesson!.localId}\n'
                  'Remote ID: ${widget.lesson!.remoteId ?? "Not synced"}\n'
                  'Revision: ${widget.lesson!.revision}\n'
                  'Status: ${widget.lesson!.syncStatus.name}',
                  style: Theme.of(context).textTheme.bodySmall,
                  textAlign: TextAlign.center,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
