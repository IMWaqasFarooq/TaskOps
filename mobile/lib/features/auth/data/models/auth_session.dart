import 'dart:convert';

import 'package:equatable/equatable.dart';

class AuthSession extends Equatable {
  const AuthSession({
    required this.accessToken,
    required this.refreshToken,
    required this.idToken,
    required this.expiresAt,
  });

  final String accessToken;
  final String? refreshToken;
  final String? idToken;
  final DateTime expiresAt;

  bool isExpiringWithin(Duration margin, {DateTime? now}) =>
      (now ?? DateTime.now()).add(margin).isAfter(expiresAt);

  String encode() => jsonEncode({
        'accessToken': accessToken,
        'refreshToken': refreshToken,
        'idToken': idToken,
        'expiresAt': expiresAt.toIso8601String(),
      });

  static AuthSession decode(String raw) {
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return AuthSession(
      accessToken: json['accessToken'] as String,
      refreshToken: json['refreshToken'] as String?,
      idToken: json['idToken'] as String?,
      expiresAt: DateTime.parse(json['expiresAt'] as String),
    );
  }

  @override
  List<Object?> get props => [accessToken, refreshToken, idToken, expiresAt];
}
