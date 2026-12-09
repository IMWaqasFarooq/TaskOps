import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../entities/task.dart';
import '../repositories/tasks_repository.dart';

class CreateTask {
  const CreateTask(this._repository);
  final TasksRepository _repository;

  Future<Result<Task>> call(NewTask task) async {
    if (task.title.trim().length < 3) {
      return const Err(ValidationFailure('Title must be at least 3 characters'));
    }
    return _repository.create(task);
  }
}
