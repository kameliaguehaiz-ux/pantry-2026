import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import 'package:pantry/data/api_failure.dart';
import 'package:pantry/data/auth_repository.dart';
import 'package:pantry/data/token_store.dart';


class AuthState {
  const AuthState({this.username, this.busy = false, this.error});

  /// L'identifiant de la personne connectée, ou null si personne ne l'est.
  final String? username;

  /// Vrai pendant la connexion.
  final bool busy;

  /// La raison d'un refus, ou null.
  final String? error;

  bool get isSignedIn => username != null;
}

/// La session : connexion et déconnexion.
@lazySingleton
class AuthCubit extends Cubit<AuthState> {
  AuthCubit(this._repository, this._tokenStore) : super(const AuthState());

  final AuthRepository _repository;
  final TokenStore _tokenStore;

  Future<void> signIn(String username, String password) async {
    emit(const AuthState(busy: true));
    try {
      final tokens = await _repository.login(
        username: username,
        password: password,
      );
      _tokenStore.save(tokens);
      emit(AuthState(username: username));
    } on Unauthorized {
      emit(const AuthState(error: 'Identifiant ou mot de passe refusé.'));
    } on ApiFailure {
      emit(const AuthState(error: 'Connexion impossible. Réessayer.'));
    }
  }

  void signOut() {
    _tokenStore.clear();
    emit(const AuthState());
  }
}