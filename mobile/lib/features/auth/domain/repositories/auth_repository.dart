import '../../../../core/error/result.dart';

abstract interface class AuthRepository {
  Future<bool> restoreSession();
  Future<Result<void>> login();
  Future<void> logout();
}
