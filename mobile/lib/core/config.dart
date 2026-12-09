import 'package:flutter/foundation.dart';

class AppConfig {
  const AppConfig({
    required this.apiBaseUrl,
    required this.issuer,
    required this.clientId,
    required this.redirectUrl,
    required this.postLogoutRedirectUrl,
    required this.allowInsecure,
  });

  factory AppConfig.fromEnvironment() {
    const issuer = String.fromEnvironment('OIDC_ISSUER', defaultValue: 'http://localhost:8080/realms/taskops');
    const apiBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:3000');
    const clientId = String.fromEnvironment('OIDC_CLIENT_ID', defaultValue: 'taskops-mobile');
    return AppConfig(
      apiBaseUrl: apiBaseUrl,
      issuer: issuer,
      clientId: clientId,
      redirectUrl: 'com.taskops.app:/oauthredirect',
      postLogoutRedirectUrl: 'com.taskops.app:/logout',
      allowInsecure: !kReleaseMode && issuer.startsWith('http://'),
    );
  }

  final String apiBaseUrl;
  final String issuer;
  final String clientId;
  final String redirectUrl;
  final String postLogoutRedirectUrl;
  final bool allowInsecure;
}
