import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskops/auth/auth_repository.dart';
import 'package:taskops/auth/auth_session.dart';
import 'package:taskops/core/auth_interceptor.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

class RecordingAdapter implements HttpClientAdapter {
  RecordingAdapter(this.respond);

  final int Function(String? authorization) respond;
  final seenTokens = <String?>[];

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final auth = options.headers['Authorization'] as String?;
    seenTokens.add(auth);
    return ResponseBody.fromString(jsonEncode({'ok': true}), respond(auth), headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late MockAuthRepository auth;
  late Dio dio;
  late int expiredCalls;

  AuthSession refreshed(String token) =>
      AuthSession(accessToken: token, refreshToken: 'r', idToken: null, expiresAt: DateTime(2100));

  setUp(() {
    auth = MockAuthRepository();
    expiredCalls = 0;
    dio = Dio(BaseOptions(baseUrl: 'http://api'));
    dio.interceptors.add(AuthInterceptor(auth: auth, dio: dio, onSessionExpired: () => expiredCalls++));
  });

  test('attaches the bearer token', () async {
    final adapter = RecordingAdapter((_) => 200);
    dio.httpClientAdapter = adapter;
    when(() => auth.validAccessToken()).thenAnswer((_) async => 'abc');

    await dio.get<dynamic>('/tasks');

    expect(adapter.seenTokens, ['Bearer abc']);
  });

  test('on 401 refreshes once and retries with the new token', () async {
    final adapter = RecordingAdapter((token) => token == 'Bearer new' ? 200 : 401);
    dio.httpClientAdapter = adapter;
    var current = 'stale';
    when(() => auth.validAccessToken()).thenAnswer((_) async => current);
    when(() => auth.refresh()).thenAnswer((_) async {
      current = 'new';
      return refreshed('new');
    });

    final response = await dio.get<dynamic>('/tasks');

    expect(response.statusCode, 200);
    expect(adapter.seenTokens, ['Bearer stale', 'Bearer new']);
    verify(() => auth.refresh()).called(1);
  });

  test('does not loop when the retried request is still unauthorized', () async {
    final adapter = RecordingAdapter((_) => 401);
    dio.httpClientAdapter = adapter;
    when(() => auth.validAccessToken()).thenAnswer((_) async => 'x');
    when(() => auth.refresh()).thenAnswer((_) async => refreshed('y'));

    await expectLater(dio.get<dynamic>('/tasks'), throwsA(isA<DioException>()));
    expect(adapter.seenTokens.length, 2);
  });

  test('parallel 401s are retried after a single shared refresh', () async {
    final real = AuthRepositoryStub();
    dio.interceptors
      ..clear()
      ..add(AuthInterceptor(auth: real, dio: dio, onSessionExpired: () => expiredCalls++));
    final adapter = RecordingAdapter((token) => token == 'Bearer new' ? 200 : 401);
    dio.httpClientAdapter = adapter;

    final responses = await Future.wait(List.generate(3, (_) => dio.get<dynamic>('/tasks')));

    expect(responses.map((r) => r.statusCode), everyElement(200));
    expect(real.refreshCalls, 1);
  });

  test('signals session expiry when there is no usable session', () async {
    dio.httpClientAdapter = RecordingAdapter((_) => 200);
    when(() => auth.validAccessToken()).thenThrow(const SessionExpiredException());

    await expectLater(dio.get<dynamic>('/tasks'), throwsA(isA<DioException>()));
    expect(expiredCalls, 1);
  });
}

class AuthRepositoryStub extends Mock implements AuthRepository {
  var token = 'stale';
  var refreshCalls = 0;
  Future<AuthSession>? _inFlight;

  @override
  Future<String> validAccessToken() async => token;

  @override
  Future<AuthSession> refresh() => _inFlight ??= Future(() async {
        refreshCalls++;
        await Future<void>.delayed(const Duration(milliseconds: 10));
        token = 'new';
        return AuthSession(accessToken: token, refreshToken: 'r', idToken: null, expiresAt: DateTime(2100));
      });
}
