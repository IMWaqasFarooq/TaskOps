import '../../../../core/error/result.dart';
import '../entities/task.dart';
import '../repositories/tasks_repository.dart';

class UpdateTaskStatus {
  const UpdateTaskStatus(this._repository);
  final TasksRepository _repository;

  Future<Result<Task>> call(Task task, TaskStatus status) => _repository.updateStatus(task.id, status);
}
