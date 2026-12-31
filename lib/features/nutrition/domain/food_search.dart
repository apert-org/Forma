import 'food_product.dart';

/// Index contains products owned by the current local profile.
/// Favorites/recent IDs must be read from the same profile by the caller.
class FoodSearch {
  FoodSearch({
    required String accountId,
    required Iterable<FoodProduct> products,
  }) {
    if (accountId.trim().isEmpty) throw ArgumentError('Profile required');
    for (final product in products) {
      if (product.accountId != accountId) {
        continue;
      }
      if (_products.containsKey(product.id)) {
        throw ArgumentError('Duplicate product ID');
      }
      _products[product.id] = product;
      _text[product.id] = _normalize('${product.name} ${product.brand ?? ''}');
      _nameKey[product.id] = _normalize(product.name);
    }
  }

  final _products = <String, FoodProduct>{};
  final _text = <String, String>{};
  final _nameKey = <String, String>{};

  /// Empty search shows recent products, then favorites, then the remaining list.
  /// Query tokens are combined with AND over locally stored products.
  List<FoodProduct> search(
    String query, {
    Set<String> favoriteIds = const {},
    List<String> recentIds = const [],
    bool favoritesOnly = false,
  }) {
    final tokens = _normalize(query)
        .split(' ')
        .where((t) => t.isNotEmpty)
        .toList();
    final recentRank = <String, int>{};
    for (final id in recentIds) {
      recentRank.putIfAbsent(id, () => recentRank.length);
    }
    final results = _products.values
        .where(
          (p) =>
              (!favoritesOnly || favoriteIds.contains(p.id)) &&
              tokens.every((t) => _text[p.id]!.contains(t)),
        )
        .toList();
    results.sort((a, b) {
      if (tokens.isEmpty) {
        final recent = (recentRank[a.id] ?? recentRank.length).compareTo(
          recentRank[b.id] ?? recentRank.length,
        );
        if (recent != 0) return recent;
      }
      final favorite = (favoriteIds.contains(b.id) ? 1 : 0).compareTo(
        favoriteIds.contains(a.id) ? 1 : 0,
      );
      if (favorite != 0) return favorite;
      final name = _nameKey[a.id]!.compareTo(_nameKey[b.id]!);
      return name != 0 ? name : a.id.compareTo(b.id);
    });
    return List.unmodifiable(results);
  }
}

final _nonWord = RegExp(r'[^\p{L}\p{N}]+', unicode: true);

String _normalize(String text) =>
    text.toLowerCase().replaceAll(_nonWord, ' ').trim();
