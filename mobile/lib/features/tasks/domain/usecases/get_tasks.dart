import '../../../../core/error/result.dart';
import '../entities/task.dart';
import '../repositories/tasks_repository.dart';

class GetTasks {
  const GetTasks(this._repository);
  final TasksRepository _repository;

  Future<Result<TaskList>> call() => _repository.tasks();
}
