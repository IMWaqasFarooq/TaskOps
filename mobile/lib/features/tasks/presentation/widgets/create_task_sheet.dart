import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/result.dart';
import '../../domain/entities/profile.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/tasks_repository.dart';
import '../../domain/usecases/get_assignees.dart';
import '../cubit/tasks_cubit.dart';

Future<void> showCreateTaskSheet(BuildContext context) {
  final cubit = context.read<TasksCubit>();
  final getAssignees = context.read<GetAssignees>();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: _CreateTaskForm(assignees: _loadAssignees(getAssignees)),
    ),
  );
}

Future<List<Assignee>> _loadAssignees(GetAssignees getAssignees) async => switch (await getAssignees()) {
      Ok(:final value) => value,
      Err(:final failure) => throw failure,
    };

class _CreateTaskForm extends StatefulWidget {
  const _CreateTaskForm({required this.assignees});

  final Future<List<Assignee>> assignees;

  @override
  State<_CreateTaskForm> createState() => _CreateTaskFormState();
}

class _CreateTaskFormState extends State<_CreateTaskForm> {
  final _formKey = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _description = TextEditingController();
  TaskPriority _priority = TaskPriority.medium;
  String? _assigneeId;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final created = await context.read<TasksCubit>().create(NewTask(
          title: _title.text,
          description: _description.text,
          priority: _priority,
          assigneeId: _assigneeId,
        ));
    if (!mounted) return;
    if (created) {
      Navigator.pop(context);
    } else {
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(context).bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('New task', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (v) => (v == null || v.trim().length < 3) ? 'At least 3 characters' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _description,
              decoration: const InputDecoration(labelText: 'Description (optional)'),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            SegmentedButton<TaskPriority>(
              segments: [
                for (final p in TaskPriority.values)
                  ButtonSegment(value: p, label: Text(p.name[0].toUpperCase() + p.name.substring(1))),
              ],
              selected: {_priority},
              onSelectionChanged: (s) => setState(() => _priority = s.first),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<Assignee>>(
              future: widget.assignees,
              builder: (context, snapshot) => DropdownButtonFormField<String?>(
                initialValue: _assigneeId,
                decoration: InputDecoration(
                  labelText: 'Assignee',
                  helperText: snapshot.hasError ? 'Could not load people' : null,
                ),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Unassigned')),
                  for (final a in snapshot.data ?? const <Assignee>[])
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) => setState(() => _assigneeId = v),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: _saving ? null : _submit,
              child: _saving
                  ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}
