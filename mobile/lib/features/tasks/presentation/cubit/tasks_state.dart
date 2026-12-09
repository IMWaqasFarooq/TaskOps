part of 'tasks_cubit.dart';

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
