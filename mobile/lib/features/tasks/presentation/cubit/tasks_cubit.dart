import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/profile.dart';
import '../../domain/entities/task.dart';
import '../../domain/repositories/tasks_repository.dart';
import '../../domain/usecases/create_task.dart';
import '../../domain/usecases/get_profile.dart';
import '../../domain/usecases/get_tasks.dart';
import '../../domain/usecases/update_task_status.dart';

part 'tasks_state.dart';

class TasksCubit extends Cubit<TasksState> {
  TasksCubit({
    required this._getProfile,
    required this._getTasks,
    required this._updateTaskStatus,
    required this._createTask,
  }) : super(const TasksState());

  final GetProfile _getProfile;
  final GetTasks _getTasks;
  final UpdateTaskStatus _updateTaskStatus;
  final CreateTask _createTask;

  Future<void> load() async {
    var profile = state.profile;
    if (profile == null) {
      switch (await _getProfile()) {
        case Ok(:final value):
          profile = value;
        case Err(:final failure):
          return _loadFailed(failure);
      }
    }
    switch (await _getTasks()) {
      case Ok(:final value):
        emit(state.copyWith(
          status: TasksStatus.ready,
          profile: profile,
          tasks: value.tasks,
          offline: value.isStale,
          error: () => null,
        ));
      case Err(:final failure):
        _loadFailed(failure);
    }
  }

  void setFilter(TaskStatus? filter) => emit(state.copyWith(filter: () => filter));

  Future<void> changeStatus(Task task, TaskStatus status) async {
    final before = state.tasks;
    emit(state.copyWith(tasks: _replace(before, task.copyWith(status: status)), error: () => null));
    switch (await _updateTaskStatus(task, status)) {
      case Ok(:final value):
        emit(state.copyWith(tasks: _replace(state.tasks, value)));
      case Err(:final failure):
        emit(state.copyWith(tasks: before, error: () => failure.message));
    }
  }

  Future<bool> create(NewTask task) async {
    switch (await _createTask(task)) {
      case Ok(:final value):
        emit(state.copyWith(tasks: [value, ...state.tasks], error: () => null));
        return true;
      case Err(:final failure):
        emit(state.copyWith(error: () => failure.message));
        return false;
    }
  }

  void _loadFailed(Failure failure) => emit(state.copyWith(
        status: state.tasks.isEmpty ? TasksStatus.failure : TasksStatus.ready,
        offline: failure is NetworkFailure,
        error: () => failure.message,
      ));

  List<Task> _replace(List<Task> tasks, Task updated) =>
      [for (final t in tasks) t.id == updated.id ? updated : t];
}
