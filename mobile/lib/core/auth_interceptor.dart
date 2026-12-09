import 'package:dio/dio.dart';

import '../auth/auth_repository.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.auth, required this.dio, required this.onSessionExpired});

  final AuthRepository auth;
  final Dio dio;
  final void Function() onSessionExpired;

  static const _retried = 'auth_retried';

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      options.headers['Authorization'] = 'Bearer ${await auth.validAccessToken()}';
      handler.next(options);
    } on SessionExpiredException catch (e) {
      onSessionExpired();
      handler.reject(DioException(requestOptions: options, error: e));
    } catch (e) {
      handler.reject(DioException(requestOptions: options, error: e, type: DioExceptionType.connectionError));
    }
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final request = err.requestOptions;
    if (err.response?.statusCode != 401 || request.extra[_retried] == true) {
      return handler.next(err);
    }
    try {
      final session = await auth.refresh();
      request
        ..extra[_retried] = true
        ..headers['Authorization'] = 'Bearer ${session.accessToken}';
      handler.resolve(await dio.fetch(request));
    } on SessionExpiredException {
      onSessionExpired();
      handler.next(err);
    } on DioException catch (e) {
      handler.next(e);
    } catch (_) {
      handler.next(err);
    }
  }
}
