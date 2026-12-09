import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_appauth/flutter_appauth.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../../../core/network/access_token_provider.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/token_store.dart';
import '../models/auth_session.dart';

class AuthRepositoryImpl implements AuthRepository, AccessTokenProvider {
  AuthRepositoryImpl({required this._config, required this._store, FlutterAppAuth? appAuth})
      : _appAuth = appAuth ?? const FlutterAppAuth();

  final AppConfig _config;
  final TokenStore _store;
  final FlutterAppAuth _appAuth;

  AuthSession? _session;
  Future<AuthSession>? _refreshing;

  @override
  Future<bool> restoreSession() async => (await _restore()) != null;

  @override
  Future<Result<void>> login() async {
    try {
      final response = await _appAuth.authorizeAndExchangeCode(
        AuthorizationTokenRequest(
          _config.clientId,
          _config.redirectUrl,
          issuer: _config.issuer,
          scopes: const ['openid', 'profile', 'email', 'offline_access'],
          allowInsecureConnections: _config.allowInsecure,
        ),
      );
      await _save(response, previous: null);
      return const Ok(null);
    } on FlutterAppAuthUserCancelledException {
      return const Err(CancelledFailure());
    } on PlatformException catch (e) {
      debugPrint('Sign-in failed: ${e.code} ${e.message}');
      return const Err(NetworkFailure('Sign-in failed. Check your connection and try again.'));
    } on SessionExpiredException {
      return const Err(ServerFailure('Sign-in failed. Please try again.'));
    }
  }

  @override
  Future<void> logout() async {
    final idToken = _session?.idToken;
    await _clear();
    if (idToken == null) return;
    try {
      await _appAuth.endSession(
        EndSessionRequest(
          idTokenHint: idToken,
          postLogoutRedirectUrl: _config.postLogoutRedirectUrl,
          issuer: _config.issuer,
          allowInsecureConnections: _config.allowInsecure,
        ),
      );
    } on PlatformException {
      return;
    }
  }

  @override
  Future<String> validAccessToken() async {
    final session = _session ?? await _restore();
    if (session == null) throw const SessionExpiredException();
    if (!session.isExpiringWithin(const Duration(seconds: 30))) return session.accessToken;
    return refreshAccessToken();
  }

  @override
  Future<String> refreshAccessToken() async {
    _refreshing ??= _refresh().whenComplete(() => _refreshing = null);
    return (await _refreshing!).accessToken;
  }

  Future<AuthSession?> _restore() async => _session = await _store.read();

  Future<AuthSession> _refresh() async {
    final current = _session ?? await _restore();
    final refreshToken = current?.refreshToken;
    if (refreshToken == null) throw const SessionExpiredException();
    try {
      final response = await _appAuth.token(
        TokenRequest(
          _config.clientId,
          _config.redirectUrl,
          issuer: _config.issuer,
          refreshToken: refreshToken,
          allowInsecureConnections: _config.allowInsecure,
        ),
      );
      return await _save(response, previous: current);
    } on FlutterAppAuthPlatformException catch (e) {
      if (e.platformErrorDetails.error != FlutterAppAuthOAuthError.invalidGrant) rethrow;
      await _clear();
      throw const SessionExpiredException();
    }
  }

  Future<AuthSession> _save(TokenResponse response, {required AuthSession? previous}) async {
    final accessToken = response.accessToken;
    if (accessToken == null) throw const SessionExpiredException();
    final session = AuthSession(
      accessToken: accessToken,
      refreshToken: response.refreshToken ?? previous?.refreshToken,
      idToken: response.idToken ?? previous?.idToken,
      expiresAt: response.accessTokenExpirationDateTime ?? DateTime.now().add(const Duration(minutes: 5)),
    );
    await _store.write(session);
    return _session = session;
  }

  Future<void> _clear() async {
    _session = null;
    await _store.clear();
  }
}
