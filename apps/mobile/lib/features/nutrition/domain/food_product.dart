/// Stored nutrition units: thousandths of kcal and milligrams of macronutrients.
/// Each missing nutrient remains unknown independently of the others.
class FoodNutrients {
  FoodNutrients({this.energyMkcal, this.proteinMg, this.fatMg, this.carbsMg}) {
    for (final value in [energyMkcal, proteinMg, fatMg, carbsMg]) {
      if (value != null && (value < 0 || value > maxFoodInteger)) {
        throw ArgumentError('Invalid nutrient value');
      }
    }
  }

  factory FoodNutrients.fromJson(Map<String, dynamic> json) => FoodNutrients(
    energyMkcal: json['energy_mkcal'] as int?,
    proteinMg: json['protein_mg'] as int?,
    fatMg: json['fat_mg'] as int?,
    carbsMg: json['carbs_mg'] as int?,
  );

  final int? energyMkcal, proteinMg, fatMg, carbsMg;
  bool get isComplete =>
      energyMkcal != null &&
      proteinMg != null &&
      fatMg != null &&
      carbsMg != null;

  /// No mass means no derived nutrition, including for a known zero per 100 g.
  FoodNutrients forMass(int? massMg) {
    if (massMg == null) return FoodNutrients();
    _positive(massMg);
    int? scale(int? value) => value == null
        ? null
        : roundFoodRatio(
            BigInt.from(value) * BigInt.from(massMg),
            BigInt.from(100000),
          );
    return FoodNutrients(
      energyMkcal: scale(energyMkcal),
      proteinMg: scale(proteinMg),
      fatMg: scale(fatMg),
      carbsMg: scale(carbsMg),
    );
  }

  Map<String, dynamic> toJson() => {
    'energy_mkcal': energyMkcal,
    'protein_mg': proteinMg,
    'fat_mg': fatMg,
    'carbs_mg': carbsMg,
  };
}

class FoodPortion {
  FoodPortion({required this.id, required this.name, required this.massMg}) {
    _text(id);
    _text(name);
    _positive(massMg);
  }
  factory FoodPortion.fromJson(Map<String, dynamic> json) => FoodPortion(
    id: json['id'] as String,
    name: json['name'] as String,
    massMg: json['mass_mg'] as int,
  );
  final String id, name;
  final int massMg;

  /// Count is in thousandths of a portion; 1500 means one and a half portions.
  int massFor(int countMilli) {
    _positive(countMilli);
    final mass = roundFoodRatio(
      BigInt.from(massMg) * BigInt.from(countMilli),
      BigInt.from(1000),
    );
    _positive(mass);
    return mass;
  }

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'mass_mg': massMg};
}

class FoodProduct {
  FoodProduct({
    required this.id,
    required this.name,
    required this.nutrientsPer100g,
    required this.accountId,
    this.brand,
    this.nutrientsEstimated = false,
    List<FoodPortion> portions = const [],
  }) : portions = List.unmodifiable(portions) {
    _text(id);
    _text(name);
    _text(accountId);
    if (brand != null) _text(brand!);
    if (this.portions.map((p) => p.id).toSet().length != this.portions.length) {
      throw ArgumentError('Duplicate portion ID');
    }
  }

  factory FoodProduct.fromJson(Map<String, dynamic> json) => FoodProduct(
    id: json['id'] as String,
    name: json['name'] as String,
    accountId: json['account_id'] as String,
    brand: json['brand'] as String?,
    nutrientsEstimated: json['nutrients_estimated'] as bool? ?? false,
    nutrientsPer100g: FoodNutrients.fromJson(
      json['nutrients_per_100g'] as Map<String, dynamic>,
    ),
    portions: (json['portions'] as List)
        .map((p) => FoodPortion.fromJson(p as Map<String, dynamic>))
        .toList(),
  );

  final String id, name, accountId;
  final String? brand;
  final FoodNutrients nutrientsPer100g;
  final bool nutrientsEstimated;
  final List<FoodPortion> portions;

  FoodPortion portion(String id) => portions.firstWhere(
    (p) => p.id == id,
    orElse: () => throw ArgumentError('Unknown portion'),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'account_id': accountId,
    'brand': brand,
    if (nutrientsEstimated) 'nutrients_estimated': true,
    'nutrients_per_100g': nutrientsPer100g.toJson(),
    'portions': portions.map((p) => p.toJson()).toList(),
  };
}

// Exact integers across supported native and web targets.
const maxFoodInteger = 9007199254740991;

/// Nonnegative rational rounded half away from zero at the storage boundary.
int roundFoodRatio(BigInt numerator, BigInt denominator) {
  if (numerator.isNegative || denominator <= BigInt.zero) {
    throw ArgumentError('Invalid food quantity');
  }
  final rounded =
      (numerator * BigInt.two + denominator) ~/ (denominator * BigInt.two);
  if (rounded > BigInt.from(maxFoodInteger)) {
    throw ArgumentError('Food quantity too large');
  }
  return rounded.toInt();
}

void _positive(int value) {
  if (value <= 0 || value > maxFoodInteger) {
    throw ArgumentError('Positive food quantity required');
  }
}

void _text(String value) {
  if (value.trim().isEmpty) throw ArgumentError('Food text required');
}
