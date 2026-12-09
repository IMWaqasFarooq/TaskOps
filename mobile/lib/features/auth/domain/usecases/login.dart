import '../../../../core/error/result.dart';
import '../repositories/auth_repository.dart';

class Login {
  const Login(this._repository);
  final AuthRepository _repository;

  Future<Result<void>> call() => _repository.login();
}
