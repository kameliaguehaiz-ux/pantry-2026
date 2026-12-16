import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:pantry/blocs/stock_state.dart';
import 'package:pantry/models/product.dart';
import 'package:injectable/injectable.dart';

/// Le stock, et les opérations qui le modifient.
///
/// Il remplace la portée écrite à la main en séance 3. Les règles sont les
/// mêmes, seul leur emplacement change : la logique quitte le `State` d'un
/// widget pour une classe qui ne connaît ni `BuildContext` ni `setState`.
///
/// Chaque opération émet un **nouvel** état. La liste n'est jamais modifiée en
/// place, pour la même raison qu'en séance 3 : un changement qui garde la même
/// référence ne se voit pas.
@lazySingleton
class StockCubit extends Cubit<StockState> {
  StockCubit() : super(const StockState());

  /// Ajoute un produit, ou remplace celui qui porte le même code-barres.
  ///
  /// Le code-barres est l'identité d'un produit : deux exemplaires du même
  /// article ne forment qu'une entrée.
  void add(Product product) {
    final products = state.products;
    final index = products.indexWhere((p) => p.barcode == product.barcode);
    emit(
      state.copyWith(
        products: index == -1
            ? [...products, product]
            : [
                ...products.sublist(0, index),
                product,
                ...products.sublist(index + 1),
              ],
      ),
    );
  }

  /// Retire le produit portant ce code-barres.
  void remove(String barcode) {
    emit(
      state.copyWith(
        products: [
          for (final product in state.products)
            if (product.barcode != barcode) product,
        ],
      ),
    );
  }

  /// Filtre la liste sur le nom et la marque, sans distinction de casse.
  void filter(String query) {
    emit(state.copyWith(query: query.trim().toLowerCase()));
  }
}
