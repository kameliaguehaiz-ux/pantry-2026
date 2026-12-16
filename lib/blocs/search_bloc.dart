import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pantry/blocs/search_event.dart';
import 'package:pantry/blocs/search_state.dart';
import 'package:pantry/core/debounce.dart';
import 'package:pantry/data/api_failure.dart';
import 'package:pantry/data/product_repository.dart';
import 'package:injectable/injectable.dart';
/// La recherche, sortie de l'écran.
///
/// `SearchState` est repris **tel quel** de la séance 4 : seul son
/// emplacement change. L'écran n'appelle plus `setState`, il ajoute des
/// événements et affiche l'état.
///
/// Deux mécanismes coopèrent contre les réponses périmées, et aucun ne suffit
/// seul :
///
///  - le transformer `restartable` interrompt le gestionnaire précédent
///    quand un nouvel événement arrive. Ses `emit` suivants sont ignorés :
///    il remplace la comparaison `token != _inFlight` de la séance 4 ;
///  - le `CancelToken` arrête la **requête**. `restartable` ne le fait pas :
///    le gestionnaire interrompu ne peut plus émettre, mais sa requête HTTP
///    continue jusqu'au bout.
@injectable
class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc(this._repository) : super(const SearchEmpty()) {
    on<SearchTermsChanged>(
      _onTermsChanged,
      transformer: _debounceRestartable(const Duration(milliseconds: 300)),
    );
    on<SearchPageRequested>(_onPageRequested, transformer: restartable());
  }

  final ProductRepository _repository;

  /// Jeton de la requête en cours, partagé par les deux gestionnaires : une
  /// saisie arrête aussi le chargement d'une page, et inversement.
  CancelToken? _inFlight;

  /// Termes de la dernière recherche, repris par la pagination.
  String _terms = '';

  static final _barcodePattern = RegExp(r'^\d+$');

  /// Attend une pause de la frappe, puis ne garde que la dernière recherche.
  ///
  /// Un transformer est une simple fonction de flux. Le debounce réduit le
  /// nombre d'événements ; `restartable` règle la course entre ceux qui
  /// restent. Le debounce seul ne suffit pas : deux recherches espacées de
  /// plus de 300 ms peuvent encore revenir dans le désordre.
  static EventTransformer<E> _debounceRestartable<E>(Duration duration) {
    return (events, mapper) =>
        restartable<E>()(debounced(events, duration), mapper);
  }

  Future<void> _onTermsChanged(
    SearchTermsChanged event,
    Emitter<SearchState> emit,
  ) {
    return _search(event.terms.trim(), 1, emit);
  }

  Future<void> _onPageRequested(
    SearchPageRequested event,
    Emitter<SearchState> emit,
  ) {
    return _search(_terms, event.page, emit);
  }

  Future<void> _search(
    String terms,
    int page,
    Emitter<SearchState> emit,
  ) async {
    _terms = terms;
    _inFlight?.cancel('nouvelle recherche');

    if (terms.isEmpty) {
      emit(const SearchEmpty());
      return;
    }

    final token = CancelToken();
    _inFlight = token;
    emit(const SearchLoading());

    try {
      emit(
        _barcodePattern.hasMatch(terms)
            ? await _byBarcode(terms, token)
            : await _byTerms(terms, page, token),
      );
    } on ApiFailure catch (failure) {
      emit(SearchError(failure: failure));
    } on DioException catch (error) {
      // Seule l'annulation remonte sous cette forme. Elle est délibérée : la
      // recherche qui l'a provoquée émettra son propre état.
      if (!CancelToken.isCancel(error)) {
        rethrow;
      }
    }
  }

  Future<SearchState> _byBarcode(String barcode, CancelToken token) async {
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

  /// La requête en cours n'a plus de destinataire quand le bloc se ferme,
  /// c'est-à-dire quand l'écran qui l'a créé disparaît.
  @override
  Future<void> close() {
    _inFlight?.cancel('recherche fermée');
    return super.close();
  }
}
