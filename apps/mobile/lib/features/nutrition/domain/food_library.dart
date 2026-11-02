import 'food_product.dart';

class SavedFood {
  const SavedFood(this.product, this.revision);
  final FoodProduct product;
  final int revision;
}

class FoodLibrary {
  FoodLibrary({
    Iterable<SavedFood> products = const [],
    Set<String> favorites = const {},
    List<String> recent = const [],
  }) : products = List.unmodifiable(products),
       favorites = Set.unmodifiable(favorites),
       recent = List.unmodifiable(recent);
  final List<SavedFood> products;
  final Set<String> favorites;
  final List<String> recent;

  SavedFood? find(String id) {
    for (final food in products) {
      if (food.product.id == id) return food;
    }
    return null;
  }
}

class StaleFoodEdit implements Exception {}
