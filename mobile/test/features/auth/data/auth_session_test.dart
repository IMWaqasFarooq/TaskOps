import 'package:flutter_test/flutter_test.dart';
import 'package:taskops/features/auth/data/models/auth_session.dart';

void main() {
  final session = AuthSession(
    accessToken: 'a',
    refreshToken: 'r',
    idToken: null,
    expiresAt: DateTime.utc(2026, 12, 9, 12),
  );

  test('round-trips through storage encoding', () {
    expect(AuthSession.decode(session.encode()), session);
  });

  test('detects tokens close to expiry', () {
    final now = DateTime.utc(2026, 12, 9, 11, 59, 45);
    expect(session.isExpiringWithin(const Duration(seconds: 30), now: now), isTrue);
    expect(session.isExpiringWithin(const Duration(seconds: 5), now: now), isFalse);
  });
}
