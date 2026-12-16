import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'package:pantry/core/api_client.dart';
import 'package:pantry/injection.config.dart';
import 'package:pantry/data/auth_interceptor.dart';

final GetIt getIt = GetIt.instance;

@InjectableInit()
void configureDependencies() {
  getIt.init();
}

@module
abstract class NetworkModule {
  @lazySingleton
  Dio dio(AuthInterceptor authInterceptor) {
    final dio = createDio();
    dio.interceptors.insert(0, authInterceptor);
    return dio;
  }
}