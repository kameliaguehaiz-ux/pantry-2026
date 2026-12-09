import 'package:dio/dio.dart';


import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pantry/blocs/search_state.dart';
import 'package:pantry/data/api_failure.dart';
import 'package:pantry/data/product_repository.dart';


class SearchCubit extends Cubit<SearchState> {
  SearchCubit(this._repository) : super(const SearchEmpty());

  final ProductRepository _repository;
  CancelToken? _inFlight;
  static final _barcodePattern =  RegExp(r'^\d+$');


  Future<SearchState> _byBarcode(
    String barcode,
    CancelToken token,
  ) async {
    final product = await _repository.fetchByBarcode(
      barcode,
      cancelToken: token,
    );
    if (product == null) {
      return SearchEmpty(terms: barcode);
    }
    return SearchData(
      page: ProductPage(products: [product], count: 1, page: 1, pageSize: 1),
    );
  }

  Future<SearchState> _byTerms(
    String terms,
    int page,
    CancelToken token,
  ) async {
    final results = await _repository.search(
      terms,
      page: page,
      cancelToken: token,
    );
    if (results.products.isEmpty) {
      return SearchEmpty(terms: terms);
    }
    return SearchData(page: results);
  }


  Future<void> search(String text, {int page = 1}) async {
    final terms = text.trim();

    // L'annulation précède tout retour anticipé : une saisie vidée pendant
    // une requête ne doit pas voir revenir la réponse de cette requête.
    // Remettre `_inFlight` à `null` écarte aussi une réponse déjà arrivée,
    // que l'annulation ne peut plus arrêter.
    _inFlight?.cancel('nouvelle recherche');
    _inFlight = null;
    if (terms.isEmpty) {
      emit(const SearchEmpty());
      return;
    }

    final cancelToken = CancelToken();
    _inFlight = cancelToken;

    emit(const SearchLoading());

    try {
      final state = _barcodePattern.hasMatch(terms)
          ? await _byBarcode(terms, cancelToken)
          : await _byTerms(terms, page, cancelToken);

      // Le widget peut avoir été démonté pendant l'attente, et une requête
      // remplacée ne doit pas écraser l'état de celle qui lui a succédé.
      if (isClosed  || cancelToken != _inFlight) {
        return;
      }
        emit(state);
    } on ApiFailure catch (failure) {
      if (isClosed  || cancelToken != _inFlight) {
        return;
      }
       emit(SearchError(failure: failure));
    } on DioException catch (error) {
      // Seule l'annulation remonte sous cette forme : elle est délibérée et
      // n'a pas à produire d'écran d'erreur.
      if (!CancelToken.isCancel(error)) {
        rethrow;
      }
    }
  }

  @override
  Future<void> close() {
    _inFlight?.cancel('cubit fermé');
    return super.close();
  }
}