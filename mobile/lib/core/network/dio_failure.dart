import 'package:dio/dio.dart';

import '../error/failure.dart';

Failure failureFromDio(DioException e) {
  final response = e.response;
  if (response == null) return const NetworkFailure();
  final body = response.data;
  final message = body is Map ? body['message'] : null;
  return ServerFailure(
    message is List ? message.join('\n') : '${message ?? 'Request failed'}',
    statusCode: response.statusCode,
  );
}
