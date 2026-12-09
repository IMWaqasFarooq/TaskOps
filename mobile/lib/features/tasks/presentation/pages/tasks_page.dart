import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../assistant/presentation/pages/assistant_page.dart';
import '../../../auth/presentation/cubit/auth_cubit.dart';
import '../../domain/entities/task.dart';
import '../../domain/usecases/clear_task_cache.dart';
import '../cubit/tasks_cubit.dart';
import '../widgets/create_task_sheet.dart';

class TasksPage extends StatelessWidget {
  const TasksPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TasksCubit, TasksState>(
      listenWhen: (prev, next) => next.error != null && next.error != prev.error && next.tasks.isNotEmpty,
      listener: (context, state) =>
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.error!))),
      builder: (context, state) {
        final profile = state.profile;
        return Scaffold(
          appBar: AppBar(
            title: Text(profile == null ? 'Tasks' : 'Hi, ${profile.name.split(' ').first}'),
            actions: [
              IconButton(
                tooltip: 'Assistant',
                icon: const Icon(Icons.auto_awesome),
                onPressed: state.offline ? null : () => _openAssistant(context),
              ),
              IconButton(
                tooltip: 'Sign out',
                icon: const Icon(Icons.logout),
                onPressed: () async {
                  await context.read<ClearTaskCache>()();
                  if (context.mounted) await context.read<AuthCubit>().logout();
                },
              ),
            ],
          ),
          floatingActionButton: profile?.canManage == true && !state.offline
              ? FloatingActionButton.extended(
                  onPressed: () => showCreateTaskSheet(context),
                  icon: const Icon(Icons.add),
                  label: const Text('New task'),
                )
              : null,
          body: Column(
            children: [
              if (state.offline) const _OfflineBanner(),
              _Filters(selected: state.filter),
              Expanded(child: _body(context, state)),
            ],
          ),
        );
      },
    );
  }

  Future<void> _openAssistant(BuildContext context) async {
    final cubit = context.read<TasksCubit>();
    await Navigator.of(context).push(AssistantPage.route());
    await cubit.load();
  }

  Widget _body(BuildContext context, TasksState state) {
    final cubit = context.read<TasksCubit>();
    switch (state.status) {
      case TasksStatus.loading:
        return const Center(child: CircularProgressIndicator());
      case TasksStatus.failure:
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(state.error ?? 'Something went wrong'),
              const SizedBox(height: 12),
              OutlinedButton(onPressed: cubit.load, child: const Text('Retry')),
            ],
          ),
        );
      case TasksStatus.ready:
        final tasks = state.visible;
        return RefreshIndicator(
          onRefresh: cubit.load,
          child: tasks.isEmpty
              ? ListView(children: const [SizedBox(height: 160), Center(child: Text('No tasks here'))])
              : ListView.separated(
                  padding: const EdgeInsets.only(bottom: 96),
                  itemCount: tasks.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, i) => _TaskTile(task: tasks[i], readOnly: state.offline),
                ),
        );
    }
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.tertiaryContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        'Offline: showing saved tasks. Pull down to retry.',
        style: TextStyle(color: scheme.onTertiaryContainer),
      ),
    );
  }
}

class _Filters extends StatelessWidget {
  const _Filters({required this.selected});

  final TaskStatus? selected;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TasksCubit>();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          for (final status in <TaskStatus?>[null, ...TaskStatus.values])
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(status?.label ?? 'All'),
                selected: selected == status,
                onSelected: (_) => cubit.setFilter(status),
              ),
            ),
        ],
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.task, required this.readOnly});

  final Task task;
  final bool readOnly;

  static final _date = DateFormat.MMMd();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final priorityColor = switch (task.priority) {
      TaskPriority.high => scheme.error,
      TaskPriority.medium => scheme.primary,
      TaskPriority.low => scheme.outline,
    };
    return ListTile(
      leading: Icon(Icons.flag_rounded, color: priorityColor),
      title: Text(
        task.title,
        style: task.status == TaskStatus.done ? const TextStyle(decoration: TextDecoration.lineThrough) : null,
      ),
      subtitle: Text([
        task.department,
        if (task.dueDate != null) 'Due ${_date.format(task.dueDate!.toLocal())}',
      ].join(' · ')),
      trailing: PopupMenuButton<TaskStatus>(
        enabled: !readOnly,
        initialValue: task.status,
        onSelected: (status) => context.read<TasksCubit>().changeStatus(task, status),
        itemBuilder: (_) => [
          for (final status in TaskStatus.values) PopupMenuItem(value: status, child: Text(status.label)),
        ],
        child: Chip(label: Text(task.status.label)),
      ),
    );
  }
}
