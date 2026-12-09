class SessionExpiredException implements Exception {
  const SessionExpiredException();
}

abstract interface class AccessTokenProvider {
  Future<String> validAccessToken();
  Future<String> refreshAccessToken();
}
