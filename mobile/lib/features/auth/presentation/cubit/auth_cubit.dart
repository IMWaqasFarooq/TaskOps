import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/error/result.dart';
import '../../domain/usecases/login.dart';
import '../../domain/usecases/logout.dart';
import '../../domain/usecases/restore_session.dart';

enum AuthStatus { unknown, signedOut, signingIn, signedIn }

class AuthState extends Equatable {
  const AuthState(this.status, {this.error});

  final AuthStatus status;
  final String? error;

  @override
  List<Object?> get props => [status, error];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit({required this._restoreSession, required this._login, required this._logout})
      : super(const AuthState(AuthStatus.unknown));

  final RestoreSession _restoreSession;
  final Login _login;
  final Logout _logout;

  Future<void> restore() async {
    final signedIn = await _restoreSession();
    emit(AuthState(signedIn ? AuthStatus.signedIn : AuthStatus.signedOut));
  }

  Future<void> login() async {
    emit(const AuthState(AuthStatus.signingIn));
    switch (await _login()) {
      case Ok():
        emit(const AuthState(AuthStatus.signedIn));
      case Err(failure: CancelledFailure()):
        emit(const AuthState(AuthStatus.signedOut));
      case Err(:final failure):
        emit(AuthState(AuthStatus.signedOut, error: failure.message));
    }
  }

  Future<void> logout() async {
    await _logout();
    emit(const AuthState(AuthStatus.signedOut));
  }

  void sessionExpired() {
    if (state.status != AuthStatus.signedIn) return;
    emit(AuthState(AuthStatus.signedOut, error: const SessionExpiredFailure().message));
  }
}
