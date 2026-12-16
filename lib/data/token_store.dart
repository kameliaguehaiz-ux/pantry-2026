import 'package:injectable/injectable.dart';

import 'package:pantry/data/auth_repository.dart';

/// Garde en mémoire les jetons de la session ouverte
@lazySingleton
class TokenStore {
  AuthTokens? _tokens;

  /// Le jeton à poser sur les requêtes, ou null si personne n'est connecté.
  String? get accessToken => _tokens?.accessToken;

  bool get isSignedIn => _tokens != null;

  void save(AuthTokens tokens) {
    _tokens = tokens;
  }

  /// Efface les jetons, la session est fermée
  void clear() {
    _tokens = null;
  }
}