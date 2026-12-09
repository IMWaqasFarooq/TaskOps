import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskops/core/config/app_config.dart';
import 'package:taskops/core/error/failure.dart';
import 'package:taskops/core/error/result.dart';
import 'package:taskops/core/network/access_token_provider.dart';
import 'package:taskops/features/auth/data/datasources/token_store.dart';
import 'package:taskops/features/auth/data/models/auth_session.dart';
import 'package:taskops/features/auth/data/repositories/auth_repository_impl.dart';

class MockAppAuth extends Mock implements FlutterAppAuth {}

class MemoryTokenStore implements TokenStore {
  AuthSession? session;

  @override
  Future<AuthSession?> read() async => session;

  @override
  Future<void> write(AuthSession value) async => session = value;

  @override
  Future<void> clear() async => session = null;
}

const config = AppConfig(
  apiBaseUrl: 'http://api',
  issuer: 'http://idp/realms/taskops',
  clientId: 'taskops-mobile',
  redirectUrl: 'com.taskops.app:/oauthredirect',
  postLogoutRedirectUrl: 'com.taskops.app:/logout',
  allowInsecure: true,
);

AuthSession session({required String access, Duration expiresIn = const Duration(minutes: 5)}) =>
    AuthSession(accessToken: access, refreshToken: 'refresh-1', idToken: 'id-1', expiresAt: DateTime.now().add(expiresIn));

TokenResponse tokenResponse(String access, {String refresh = 'refresh-2'}) => TokenResponse(
      access,
      refresh,
      DateTime.now().add(const Duration(minutes: 5)),
      null,
      'Bearer',
      null,
      null,
    );

void main() {
  late MockAppAuth appAuth;
  late MemoryTokenStore store;
  late AuthRepositoryImpl repository;

  setUpAll(() {
    registerFallbackValue(TokenRequest('c', 'r', issuer: 'i'));
    registerFallbackValue(AuthorizationTokenRequest('c', 'r', issuer: 'i'));
  });

  setUp(() {
    appAuth = MockAppAuth();
    store = MemoryTokenStore();
    repository = AuthRepositoryImpl(config: config, store: store, appAuth: appAuth);
  });

  test('returns the stored token while it is still fresh', () async {
    store.session = session(access: 'fresh');
    expect(await repository.validAccessToken(), 'fresh');
    verifyNever(() => appAuth.token(any()));
  });

  test('refreshes a token that is about to expire and keeps the rotated refresh token', () async {
    store.session = session(access: 'old', expiresIn: const Duration(seconds: 10));
    when(() => appAuth.token(any())).thenAnswer((_) async => tokenResponse('new'));

    expect(await repository.validAccessToken(), 'new');
    expect(store.session!.refreshToken, 'refresh-2');
    expect(store.session!.idToken, 'id-1');
  });

  test('concurrent callers share a single refresh request', () async {
    store.session = session(access: 'old', expiresIn: Duration.zero);
    when(() => appAuth.token(any())).thenAnswer((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 20));
      return tokenResponse('new');
    });

    final tokens = await Future.wait(List.generate(5, (_) => repository.validAccessToken()));

    expect(tokens, everyElement('new'));
    verify(() => appAuth.token(any())).called(1);
  });

  test('a rejected refresh token ends the session', () async {
    store.session = session(access: 'old', expiresIn: Duration.zero);
    when(() => appAuth.token(any())).thenThrow(FlutterAppAuthPlatformException(
      code: 'token_failed',
      platformErrorDetails: FlutterAppAuthPlatformErrorDetails(error: FlutterAppAuthOAuthError.invalidGrant),
    ));

    await expectLater(repository.validAccessToken(), throwsA(isA<SessionExpiredException>()));
    expect(store.session, isNull);
  });

  test('a network failure during refresh keeps the session for later', () async {
    store.session = session(access: 'old', expiresIn: Duration.zero);
    when(() => appAuth.token(any())).thenThrow(FlutterAppAuthPlatformException(
      code: 'token_failed',
      platformErrorDetails: FlutterAppAuthPlatformErrorDetails(error: 'network_error'),
    ));

    await expectLater(repository.validAccessToken(), throwsA(isA<FlutterAppAuthPlatformException>()));
    expect(store.session, isNotNull);
  });

  test('no stored session means signed out', () async {
    await expectLater(repository.validAccessToken(), throwsA(isA<SessionExpiredException>()));
  });

  test('login stores the session and reports success', () async {
    when(() => appAuth.authorizeAndExchangeCode(any())).thenAnswer((_) async => AuthorizationTokenResponse(
          'access',
          'refresh',
          DateTime.now().add(const Duration(minutes: 5)),
          'id',
          'Bearer',
          null,
          null,
          null,
        ));

    expect(await repository.login(), isA<Ok<void>>());
    expect(store.session!.accessToken, 'access');
    expect(await repository.restoreSession(), isTrue);
  });

  test('closing the browser is reported as a cancelled login', () async {
    when(() => appAuth.authorizeAndExchangeCode(any())).thenThrow(FlutterAppAuthUserCancelledException(
      code: 'user_cancelled',
      platformErrorDetails: FlutterAppAuthPlatformErrorDetails(),
    ));

    final result = await repository.login();
    expect(result, isA<Err<void>>().having((e) => e.failure, 'failure', isA<CancelledFailure>()));
  });
}
