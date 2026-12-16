import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import 'package:pantry/blocs/favorites_cubit.dart';
import 'package:pantry/blocs/search_bloc.dart';
import 'package:pantry/blocs/stock_cubit.dart';
import 'package:pantry/core/api_client.dart';
import 'package:pantry/data/product_repository.dart';

final GetIt getIt = GetIt.instance;

void configureDependencies() {
  // Le client HTTP : un seul pour toute l'appli.
  getIt.registerLazySingleton<Dio>(() => createDio());

  // Le repository : un seul, construit avec le Dio du conteneur.
  getIt.registerLazySingleton<ProductRepository>(
    () => ProductRepository(getIt<Dio>()),
  );

  // La recherche : un bloc NEUF à chaque ouverture de l'écran.
  getIt.registerFactory<SearchBloc>(
    () => SearchBloc(getIt<ProductRepository>()),
  );

  // Le stock et les favoris : toujours les mêmes, partagés par les écrans.
  getIt.registerLazySingleton<StockCubit>(() => StockCubit());
  getIt.registerLazySingleton<FavoritesCubit>(() => FavoritesCubit());
}