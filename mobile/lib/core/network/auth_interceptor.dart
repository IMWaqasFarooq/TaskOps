import 'package:dio/dio.dart';

import 'access_token_provider.dart';

class AuthInterceptor extends Interceptor {
  AuthInterceptor({required this.tokens, required this.dio, required this.onSessionExpired});

  final AccessTokenProvider tokens;
  final Dio dio;
  final void Function() onSessionExpired;

  static const _retried = 'auth_retried';

  @override
  Future<void> onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    try {
      options.headers['Authorization'] = 'Bearer ${await tokens.validAccessToken()}';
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
      final token = await tokens.refreshAccessToken();
      request
        ..extra[_retried] = true
        ..headers['Authorization'] = 'Bearer $token';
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
