import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'auth_repository.dart';

enum AuthStatus { unknown, signedOut, signingIn, signedIn }

class AuthState extends Equatable {
  const AuthState(this.status, {this.error});

  final AuthStatus status;
  final String? error;

  @override
  List<Object?> get props => [status, error];
}

class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._auth) : super(const AuthState(AuthStatus.unknown));

  final AuthRepository _auth;

  Future<void> restore() async {
    final session = await _auth.restore();
    emit(AuthState(session == null ? AuthStatus.signedOut : AuthStatus.signedIn));
  }

  Future<void> login() async {
    emit(const AuthState(AuthStatus.signingIn));
    try {
      await _auth.login();
      emit(const AuthState(AuthStatus.signedIn));
    } on LoginCancelledException {
      emit(const AuthState(AuthStatus.signedOut));
    } catch (_) {
      emit(const AuthState(AuthStatus.signedOut, error: 'Sign-in failed. Check your connection and try again.'));
    }
  }

  Future<void> logout() async {
    await _auth.logout();
    emit(const AuthState(AuthStatus.signedOut));
  }

  void sessionExpired() {
    if (state.status != AuthStatus.signedIn) return;
    emit(const AuthState(AuthStatus.signedOut, error: 'Your session expired. Please sign in again.'));
  }
}
