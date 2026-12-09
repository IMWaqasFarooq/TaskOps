import '../../../../core/error/result.dart';
import '../entities/profile.dart';
import '../repositories/tasks_repository.dart';

class GetAssignees {
  const GetAssignees(this._repository);
  final TasksRepository _repository;

  Future<Result<List<Assignee>>> call() => _repository.assignees();
}
