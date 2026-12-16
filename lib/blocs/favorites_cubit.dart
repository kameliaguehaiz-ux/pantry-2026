import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
/// Les codes-barres des produits marqués comme favoris.
///
/// L'état est un simple ensemble : aucun champ ne se dérive d'un autre, un
/// `Cubit` suffit, et `freezed` n'apporterait rien.
///
/// Chaque opération émet un **nouvel** ensemble. Un `Set` se compare par
/// identité : modifier l'ensemble courant puis l'émettre laisserait l'état
/// « égal » au précédent, et rien ne serait reconstruit.
@lazySingleton
class FavoritesCubit extends Cubit<Set<String>> {
  FavoritesCubit() : super(const {});

  /// Ajoute le produit aux favoris, ou l'en retire s'il y était.
  void toggle(String barcode) {
    final next = {...state};
    if (!next.remove(barcode)) {
      next.add(barcode);
    }
    emit(next);
  }

  /// Ne garde que les favoris dont le code-barres figure dans [barcodes].
  void retainOnly(Set<String> barcodes) {
    final next = state.intersection(barcodes);
    if (next.length != state.length) {
      emit(next);
    }
  }
}
