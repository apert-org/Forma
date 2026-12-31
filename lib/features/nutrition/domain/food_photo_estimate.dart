import 'food_product.dart';

/// A suggestion only; the editor must explicitly save it as a personal food.
class FoodPhotoEstimate {
  FoodPhotoEstimate({
    required this.name,
    required this.nutrients,
    this.brand,
    this.sourceNote,
    this.estimated = true,
    this.fromWeb = false,
  });
  final bool estimated;
  final bool fromWeb;
  final String name;
  final String? brand;
  final String? sourceNote;
  final FoodNutrients nutrients;

  factory FoodPhotoEstimate.fromJson(
    Map<String, dynamic> item, {
    bool? estimated,
    bool fromWeb = false,
  }) {
    final name = item['name'];
    if (name is! String || name.trim().isEmpty || name.length > 200) {
      throw const FormatException('Invalid food name');
    }
    String? optionalText(String key, {int maxLength = 120}) {
      final raw = item[key];
      if (raw == null) return null;
      if (raw is! String || raw.length > maxLength) {
        throw const FormatException('Invalid food metadata');
      }
      final trimmed = raw.trim();
      return trimmed.isEmpty ? null : trimmed;
    }

    final brand = optionalText('brand', maxLength: 200);
    final sourceNote = optionalText('source_note', maxLength: 200);
    final raw = item['per_100g'];
    if (raw != null && raw is! Map<String, dynamic>) {
      throw const FormatException('Invalid food nutrients');
    }
    final values = raw as Map<String, dynamic>? ?? {};
    const fields = ['energy_kcal', 'protein_g', 'fat_g', 'carbs_g'];
    if (values.keys.any((k) => !fields.contains(k))) {
      throw const FormatException('Invalid food nutrients');
    }
    int? read(String key) {
      final value = values[key];
      if (value == null) return null;
      if (value is! num ||
          !value.isFinite ||
          value < 0 ||
          value > (key == 'energy_kcal' ? 1000 : 100)) {
        throw const FormatException('Invalid food nutrient');
      }
      if (value is int) return value * 1000;
      final text = value.toString();
      final decimal = text.contains('e') || text.contains('E')
          ? value.toStringAsFixed(6)
          : text;
      return parseFoodValue(decimal);
    }

    return FoodPhotoEstimate(
      name: name.trim(),
      brand: brand,
      sourceNote: sourceNote,
      estimated: estimated ?? !fromWeb,
      fromWeb: fromWeb,
      nutrients: FoodNutrients(
        energyMkcal: read('energy_kcal'),
        proteinMg: read('protein_g'),
        fatMg: read('fat_g'),
        carbsMg: read('carbs_g'),
      ),
    );
  }

  Map<String, dynamic> get per100g => {
    'energy_kcal': nutrients.energyMkcal == null
        ? null
        : nutrients.energyMkcal! / 1000,
    'protein_g': nutrients.proteinMg == null
        ? null
        : nutrients.proteinMg! / 1000,
    'fat_g': nutrients.fatMg == null ? null : nutrients.fatMg! / 1000,
    'carbs_g': nutrients.carbsMg == null ? null : nutrients.carbsMg! / 1000,
  };
}
