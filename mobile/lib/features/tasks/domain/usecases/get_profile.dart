import '../../../../core/error/result.dart';
import '../entities/profile.dart';
import '../repositories/tasks_repository.dart';

class GetProfile {
  const GetProfile(this._repository);
  final TasksRepository _repository;

  Future<Result<Profile>> call() => _repository.profile();
}
