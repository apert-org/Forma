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

/// Empty input is unknown. User-entered grams/kcal use three decimal places in
/// storage; excess digits are rounded once without a floating-point conversion.
int? parseFoodValue(String input) {
  final text = input.trim();
  if (text.isEmpty) return null;
  if (text.length > 64) throw const FormatException('Food value too long');
  final match = RegExp(r'^(\d+)(?:[.,](\d+))?$').firstMatch(text);
  if (match == null) throw const FormatException('Invalid food value');
  final fraction = match[2] ?? '';
  final denominator = BigInt.from(10).pow(fraction.length);
  final numerator =
      BigInt.parse(match[1]!) * denominator +
      BigInt.parse(fraction.isEmpty ? '0' : fraction);
  try {
    return roundFoodRatio(numerator * BigInt.from(1000), denominator);
  } on ArgumentError {
    throw const FormatException('Food value too large');
  }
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

/// Detects common image MIME types from magic bytes.
String detectFoodPhotoMime(List<int> bytes) {
  if (bytes.length >= 3 &&
      bytes[0] == 0xFF &&
      bytes[1] == 0xD8 &&
      bytes[2] == 0xFF) {
    return 'image/jpeg';
  }
  if (bytes.length >= 8 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47 &&
      bytes[4] == 0x0D &&
      bytes[5] == 0x0A &&
      bytes[6] == 0x1A &&
      bytes[7] == 0x0A) {
    return 'image/png';
  }
  if (bytes.length >= 4 &&
      bytes[0] == 0x89 &&
      bytes[1] == 0x50 &&
      bytes[2] == 0x4E &&
      bytes[3] == 0x47) {
    return 'image/png';
  }
  if (bytes.length >= 12 &&
      bytes[0] == 0x52 && // R
      bytes[1] == 0x49 && // I
      bytes[2] == 0x46 && // F
      bytes[3] == 0x46 && // F
      bytes[8] == 0x57 && // W
      bytes[9] == 0x45 && // E
      bytes[10] == 0x42 && // B
      bytes[11] == 0x50) {
    return 'image/webp';
  }
  return 'image/jpeg';
}

void _positive(int value) {
  if (value <= 0 || value > maxFoodInteger) {
    throw ArgumentError('Positive food quantity required');
  }
}

void _text(String value) {
  if (value.trim().isEmpty) throw ArgumentError('Food text required');
}
