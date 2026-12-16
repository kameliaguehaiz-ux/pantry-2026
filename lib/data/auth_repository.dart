import 'package:dio/dio.dart';

import 'package:pantry/data/api_failure.dart';

import 'package:injectable/injectable.dart';

/// Les jetons délivrés par le service à la connexion.
class AuthTokens {
  const AuthTokens({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
  });

  /// Jeton à présenter sur chaque requête, dans l'en-tête `Authorization`.
  final String accessToken;

  /// Jeton qui permet d'obtenir un nouveau jeton d'accès sans redemander le
  /// mot de passe. Il ne sert qu'à partir de la séance 7.
  final String refreshToken;

  /// Durée de validité du jeton d'accès : cinq minutes sur le service.
  final Duration expiresIn;
}

/// Connexion au service.
///
/// **Ce fichier n'est pas l'objet du TP.** Il échange un identifiant et un mot
/// de passe contre des jetons, et ne fait rien d'autre : il ne conserve pas
/// les jetons, et ne les pose sur aucune requête. Les ranger, puis les
/// présenter, est le travail de l'exercice 2.
@lazySingleton
class AuthRepository {
  AuthRepository(this._dio);

  final Dio _dio;

  /// Jetons délivrés pour ce compte.
  ///
  /// Lève [Unauthorized] quand le mot de passe est refusé, et les autres
  /// [ApiFailure] dans les mêmes cas que `ProductRepository`.
  Future<AuthTokens> login({
    required String username,
    required String password,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '/auth/login',
        data: {'username': username, 'password': password},
      );

      final status = response.statusCode ?? 0;
      if (status >= 400) {
        throw ApiFailure.fromStatus(status);
      }

      final body = response.data;
      if (body is! Map<String, dynamic>) {
        throw const MalformedResponse();
      }
      final access = body['access_token'];
      final refresh = body['refresh_token'];
      final expiresIn = body['expires_in'];
      if (access is! String || refresh is! String || expiresIn is! int) {
        throw const MalformedResponse();
      }

      return AuthTokens(
        accessToken: access,
        refreshToken: refresh,
        expiresIn: Duration(seconds: expiresIn),
      );
    } on DioException catch (error) {
      throw ApiFailure.from(error);
    }
  }
}
