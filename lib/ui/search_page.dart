import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:pantry/blocs/search_bloc.dart';
import 'package:pantry/blocs/search_event.dart';
import 'package:pantry/blocs/search_state.dart';
import 'package:pantry/data/api_failure.dart';
import 'package:pantry/data/product_repository.dart';
import 'package:pantry/models/product.dart';
import 'package:pantry/ui/widgets/product_image.dart';

/// Écran de recherche sur le service.
///
/// L'écran ne porte plus de logique : il crée son `SearchBloc`, lui transmet
/// la saisie, et affiche l'état. La recherche part au fil de la frappe, une
/// fois la saisie arrêtée ; le transformer du bloc en décide.
///
/// Le bloc est créé **par l'écran**, et non à la racine : son état ne sert
/// qu'ici, et `BlocProvider` le ferme quand l'écran disparaît, ce qui annule
/// la requête en cours.
///
/// Un résultat touché ouvre le formulaire d'ajout, qui écrit lui-même dans le
/// stock : l'écran n'attend aucune valeur en retour.


class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) => const _SearchView();
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  // Le contrôleur appartient au champ de saisie, pas à l'état de la
  // recherche : il reste dans le widget, qui le libère.
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _search() =>
      context.read<SearchBloc>().add(SearchTermsChanged(_controller.text));

  /// Ouvre le formulaire pour compléter la fiche trouvée.
  void _completeAndAdd(Product product) {
    // La date de péremption est ce que le service ne peut pas connaître : elle
    // appartient à l'exemplaire détenu, pas au produit.
    unawaited(context.push('/add', extra: product));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Rechercher un produit')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _controller,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Nom, marque ou code-barres',
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Rechercher',
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: _search,
                ),
              ),
              textInputAction: TextInputAction.search,
              // Un événement par frappe : c'est le transformer du bloc, et
              // non l'écran, qui décide combien de recherches en sortent.
              onChanged: (terms) =>
                  context.read<SearchBloc>().add(SearchTermsChanged(terms)),
              onSubmitted: (_) => _search(),
            ),
          ),
          Expanded(
            child: BlocBuilder<SearchBloc, SearchState>(builder: _body),
          ),
        ],
      ),
    );
  }

  /// Un cas par état, et le compilateur vérifie qu'aucun n'est oublié.
  Widget _body(BuildContext context, SearchState state) {
    return switch (state) {
      SearchLoading() => const Center(child: CircularProgressIndicator()),
      SearchEmpty(:final isInitial, :final terms) => _Message(
        icon: isInitial ? Icons.search : Icons.sentiment_dissatisfied,
        text: isInitial
            ? 'Saisir un nom, une marque ou un code-barres.'
            : 'Aucun produit ne correspond à « $terms ».',
      ),
      SearchError(:final failure) => _Message(
        icon: Icons.cloud_off,
        text: _messageFor(failure),
        onRetry: _search,
      ),
      SearchData(:final page) => _Results(
        page: page,
        onTap: _completeAndAdd,
        onPage: (number) =>
            context.read<SearchBloc>().add(SearchPageRequested(number)),
      ),
    };
  }

  /// Traduction d'une panne en phrase lisible.
  ///
  /// La traduction appartient à l'interface, et non au bloc : la couche de
  /// données nomme la panne, l'écran choisit la phrase affichée.
  String _messageFor(ApiFailure failure) {
    return switch (failure) {
      NetworkUnreachable() =>
        'Service injoignable. Vérifier la connexion, puis réessayer.',
      RequestTimeout() => 'Le service met trop de temps à répondre.',
      RateLimited(:final retryAfter) =>
        retryAfter == null
            ? 'Trop de requêtes. Réessayer dans un instant.'
            : 'Trop de requêtes. Réessayer dans ${retryAfter.inSeconds} s.',
      Unauthorized() => 'Connexion requise, ou session expirée.',
      ServerFailure(:final statusCode) =>
        'Le service a répondu par une erreur ($statusCode).',
      MalformedResponse() => 'Réponse illisible du service.',
    };
  }
}

/// Liste de résultats, et sa pagination.
class _Results extends StatelessWidget {
  const _Results({
    required this.page,
    required this.onTap,
    required this.onPage,
  });

  final ProductPage page;
  final ValueChanged<Product> onTap;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paginated = page.count > page.pageSize;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              page.count == 1 ? '1 résultat' : '${page.count} résultats',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: page.products.length,
            itemBuilder: (context, index) {
              final product = page.products[index];
              return ListTile(
                leading: ProductImage(
                  imageUrl: product.imageUrl,
                  initial: product.initial,
                  size: 48,
                ),
                title: Text(
                  product.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  [
                    if (product.brand != null) product.brand!,
                    if (product.quantity != null) product.quantity!,
                    product.barcode,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.add_circle_outline),
                onTap: () => onTap(product),
              );
            },
          ),
        ),
        if (paginated)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton(
                  onPressed: page.page > 1 ? () => onPage(page.page - 1) : null,
                  child: const Text('Précédents'),
                ),
                Text('Page ${page.page}'),
                TextButton(
                  onPressed: page.hasMore ? () => onPage(page.page + 1) : null,
                  child: const Text('Suivants'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Écran central d'information, partagé par l'état vide et l'état d'erreur.
class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, this.onRetry});

  final IconData icon;
  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              FilledButton.tonal(
                onPressed: onRetry,
                child: const Text('Réessayer'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
