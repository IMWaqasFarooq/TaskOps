import '../../../../core/error/result.dart';
import '../entities/profile.dart';
import '../entities/task.dart';

class NewTask {
  const NewTask({required this.title, required this.priority, this.description, this.assigneeId});

  final String title;
  final String? description;
  final TaskPriority priority;
  final String? assigneeId;
}

abstract interface class TasksRepository {
  Future<Result<Profile>> profile();
  Future<Result<TaskList>> tasks();
  Future<Result<Task>> updateStatus(String id, TaskStatus status);
  Future<Result<Task>> create(NewTask task);
  Future<Result<List<Assignee>>> assignees();
  Future<void> clearCache();
}
