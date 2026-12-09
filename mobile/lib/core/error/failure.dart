sealed class Failure {
  const Failure(this.message);
  final String message;

  @override
  String toString() => message;
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'No connection to the server']);
}

final class ServerFailure extends Failure {
  const ServerFailure(super.message, {this.statusCode});
  final int? statusCode;
}

final class SessionExpiredFailure extends Failure {
  const SessionExpiredFailure() : super('Your session expired. Please sign in again.');
}

final class CancelledFailure extends Failure {
  const CancelledFailure() : super('Cancelled');
}

final class ValidationFailure extends Failure {
  const ValidationFailure(super.message);
}
