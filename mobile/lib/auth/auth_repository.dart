import 'package:flutter/services.dart';
import 'package:flutter_appauth/flutter_appauth.dart';

import '../core/config.dart';
import 'auth_session.dart';
import 'token_store.dart';

class SessionExpiredException implements Exception {
  const SessionExpiredException();
}

class LoginCancelledException implements Exception {
  const LoginCancelledException();
}

class AuthRepository {
  AuthRepository({required this._config, required this._store, FlutterAppAuth? appAuth})
      : _appAuth = appAuth ?? const FlutterAppAuth();

  final AppConfig _config;
  final TokenStore _store;
  final FlutterAppAuth _appAuth;

  AuthSession? _session;
  Future<AuthSession>? _refreshing;

  Future<AuthSession?> restore() async => _session = await _store.read();

  Future<AuthSession> login() async {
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
      return await _save(response, previous: null);
    } on FlutterAppAuthUserCancelledException {
      throw const LoginCancelledException();
    }
  }

  Future<String> validAccessToken() async {
    final session = _session ?? await restore();
    if (session == null) throw const SessionExpiredException();
    if (!session.isExpiringWithin(const Duration(seconds: 30))) return session.accessToken;
    return (await refresh()).accessToken;
  }

  // one shared refresh: tokens rotate, so a parallel second refresh would be rejected
  Future<AuthSession> refresh() => _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<AuthSession> _refresh() async {
    final current = _session ?? await restore();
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
      // local session is already gone; the IdP session will time out on its own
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
