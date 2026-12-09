import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'task.dart';
import 'tasks_repository.dart';

enum TasksStatus { loading, ready, failure }

class TasksState extends Equatable {
  const TasksState({
    this.status = TasksStatus.loading,
    this.tasks = const [],
    this.profile,
    this.offline = false,
    this.error,
    this.filter,
  });

  final TasksStatus status;
  final List<Task> tasks;
  final Profile? profile;
  final bool offline;
  final String? error;
  final TaskStatus? filter;

  List<Task> get visible => filter == null ? tasks : tasks.where((t) => t.status == filter).toList();

  TasksState copyWith({
    TasksStatus? status,
    List<Task>? tasks,
    Profile? profile,
    bool? offline,
    String? Function()? error,
    TaskStatus? Function()? filter,
  }) =>
      TasksState(
        status: status ?? this.status,
        tasks: tasks ?? this.tasks,
        profile: profile ?? this.profile,
        offline: offline ?? this.offline,
        error: error == null ? this.error : error(),
        filter: filter == null ? this.filter : filter(),
      );

  @override
  List<Object?> get props => [status, tasks, profile, offline, error, filter];
}

class TasksCubit extends Cubit<TasksState> {
  TasksCubit(this._repository) : super(const TasksState());

  final TasksRepository _repository;

  Future<void> load() async {
    try {
      final profile = state.profile ?? await _repository.me();
      final page = await _repository.tasks();
      emit(state.copyWith(
        status: TasksStatus.ready,
        profile: profile,
        tasks: page.tasks,
        offline: page.fromCache,
        error: () => null,
      ));
    } on ApiException catch (e) {
      emit(state.copyWith(
        status: state.tasks.isEmpty ? TasksStatus.failure : TasksStatus.ready,
        offline: e.offline,
        error: () => e.message,
      ));
    }
  }

  void setFilter(TaskStatus? filter) => emit(state.copyWith(filter: () => filter));

  Future<void> changeStatus(Task task, TaskStatus status) async {
    final before = state.tasks;
    emit(state.copyWith(tasks: _replace(before, task.copyWith(status: status)), error: () => null));
    try {
      final saved = await _repository.updateStatus(task.id, status);
      emit(state.copyWith(tasks: _replace(state.tasks, saved)));
    } on ApiException catch (e) {
      emit(state.copyWith(tasks: before, error: () => e.message));
    }
  }

  Future<bool> create({
    required String title,
    String? description,
    required TaskPriority priority,
    String? assigneeId,
  }) async {
    try {
      final task = await _repository.create(
        title: title,
        description: description,
        priority: priority,
        assigneeId: assigneeId,
      );
      emit(state.copyWith(tasks: [task, ...state.tasks], error: () => null));
      return true;
    } on ApiException catch (e) {
      emit(state.copyWith(error: () => e.message));
      return false;
    }
  }

  List<Task> _replace(List<Task> tasks, Task updated) =>
      [for (final t in tasks) t.id == updated.id ? updated : t];
}
