import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskops/core/error/failure.dart';
import 'package:taskops/core/error/result.dart';
import 'package:taskops/features/auth/domain/usecases/login.dart';
import 'package:taskops/features/auth/domain/usecases/logout.dart';
import 'package:taskops/features/auth/domain/usecases/restore_session.dart';
import 'package:taskops/features/auth/presentation/cubit/auth_cubit.dart';

class MockRestoreSession extends Mock implements RestoreSession {}

class MockLogin extends Mock implements Login {}

class MockLogout extends Mock implements Logout {}

void main() {
  late MockRestoreSession restore;
  late MockLogin login;
  late MockLogout logout;

  AuthCubit build() => AuthCubit(restoreSession: restore, login: login, logout: logout);

  setUp(() {
    restore = MockRestoreSession();
    login = MockLogin();
    logout = MockLogout();
  });

  blocTest<AuthCubit, AuthState>(
    'restores a saved session',
    build: build,
    setUp: () => when(() => restore()).thenAnswer((_) async => true),
    act: (cubit) => cubit.restore(),
    expect: () => [const AuthState(AuthStatus.signedIn)],
  );

  blocTest<AuthCubit, AuthState>(
    'signs in',
    build: build,
    setUp: () => when(() => login()).thenAnswer((_) async => const Ok(null)),
    act: (cubit) => cubit.login(),
    expect: () => [const AuthState(AuthStatus.signingIn), const AuthState(AuthStatus.signedIn)],
  );

  blocTest<AuthCubit, AuthState>(
    'returns to signed out without an error when the user cancels',
    build: build,
    setUp: () => when(() => login()).thenAnswer((_) async => const Err(CancelledFailure())),
    act: (cubit) => cubit.login(),
    expect: () => [const AuthState(AuthStatus.signingIn), const AuthState(AuthStatus.signedOut)],
  );

  blocTest<AuthCubit, AuthState>(
    'shows the failure message when sign-in fails',
    build: build,
    setUp: () => when(() => login()).thenAnswer((_) async => const Err(NetworkFailure('Sign-in failed'))),
    act: (cubit) => cubit.login(),
    expect: () => [
      const AuthState(AuthStatus.signingIn),
      const AuthState(AuthStatus.signedOut, error: 'Sign-in failed'),
    ],
  );

  blocTest<AuthCubit, AuthState>(
    'signs out when the session expires',
    build: build,
    seed: () => const AuthState(AuthStatus.signedIn),
    act: (cubit) => cubit.sessionExpired(),
    expect: () => [AuthState(AuthStatus.signedOut, error: const SessionExpiredFailure().message)],
  );
}
