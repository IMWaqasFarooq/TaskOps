import '../repositories/tasks_repository.dart';

class ClearTaskCache {
  const ClearTaskCache(this._repository);
  final TasksRepository _repository;

  Future<void> call() => _repository.clearCache();
}
