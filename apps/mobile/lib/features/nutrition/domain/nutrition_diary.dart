enum MealType {
  breakfast('breakfast', 'Breakfast'),
  lunch('lunch', 'Lunch'),
  dinner('dinner', 'Dinner'),
  snack('snack', 'Snack');

  const MealType(this.value, this.label);
  final String value;
  final String label;

  static MealType fromValue(String value) {
    for (final meal in MealType.values) {
      if (meal.value == value ||
          meal.label.toLowerCase() == value.toLowerCase()) {
        return meal;
      }
    }
    return MealType.lunch;
  }

  static MealType forHour(int hour) {
    if (hour >= 6 && hour < 12) return MealType.breakfast;
    if (hour >= 12 && hour < 17) return MealType.lunch;
    if (hour >= 17 && hour < 22) return MealType.dinner;
    return MealType.snack;
  }

  String get addLabel {
    switch (this) {
      case MealType.breakfast:
        return 'Add to breakfast';
      case MealType.lunch:
        return 'Add to lunch';
      case MealType.dinner:
        return 'Add to dinner';
      case MealType.snack:
        return 'Add to snack';
    }
  }
}

class DiaryFoodEntry {
  const DiaryFoodEntry({
    required this.id,
    required this.diaryDate,
    required this.zoneId,
    required this.offsetMinutes,
    required this.meal,
    required this.name,
    required this.grams,
    this.productId,
    this.recipeId,
    this.portionName,
    this.energyKcal,
    this.proteinG,
    this.fatG,
    this.carbsG,
    this.isComplete = true,
    this.note,
    required this.createdAt,
    required this.updatedAt,
    this.localRevision = 1,
  });

  final String id;
  final String diaryDate;
  final String zoneId;
  final int offsetMinutes;
  final MealType meal;
  final String? productId;
  final String? recipeId;
  final String name;
  final double grams;
  final String? portionName;
  final double? energyKcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;
  final bool isComplete;
  final String? note;
  final String createdAt;
  final String updatedAt;
  final int localRevision;

  DiaryFoodEntry copyWith({
    double? grams,
    MealType? meal,
    double? energyKcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
    String? portionName,
    String? note,
    String? updatedAt,
    int? localRevision,
  }) => DiaryFoodEntry(
    id: id,
    diaryDate: diaryDate,
    zoneId: zoneId,
    offsetMinutes: offsetMinutes,
    meal: meal ?? this.meal,
    name: name,
    grams: grams ?? this.grams,
    productId: productId,
    recipeId: recipeId,
    portionName: portionName ?? this.portionName,
    energyKcal: energyKcal ?? this.energyKcal,
    proteinG: proteinG ?? this.proteinG,
    fatG: fatG ?? this.fatG,
    carbsG: carbsG ?? this.carbsG,
    isComplete: isComplete,
    note: note ?? this.note,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    localRevision: localRevision ?? this.localRevision,
  );
}

class DiaryWaterEntry {
  const DiaryWaterEntry({
    required this.id,
    required this.diaryDate,
    required this.zoneId,
    required this.offsetMinutes,
    required this.volumeMl,
    required this.recordedAt,
    required this.localRevision,
  });

  final String id;
  final String diaryDate;
  final String zoneId;
  final int offsetMinutes;
  final int volumeMl;
  final String recordedAt;
  final int localRevision;
}

class DiaryNutritionTarget {
  const DiaryNutritionTarget({
    required this.id,
    required this.energyKcal,
    required this.proteinG,
    required this.fatG,
    required this.carbsG,
    required this.waterMl,
    this.source = 'manual',
  });

  static const defaultTarget = DiaryNutritionTarget(
    id: 'default',
    energyKcal: 2350,
    proteinG: 150,
    fatG: 65,
    carbsG: 290,
    waterMl: 2300,
    source: 'default',
  );

  final String id;
  final double energyKcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final int waterMl;
  final String source;
}

class RecipeIngredient {
  const RecipeIngredient({
    required this.productId,
    required this.name,
    required this.grams,
    this.energyKcal,
    this.proteinG,
    this.fatG,
    this.carbsG,
  });

  final String productId;
  final String name;
  final double grams;
  final double? energyKcal;
  final double? proteinG;
  final double? fatG;
  final double? carbsG;

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'grams': grams,
    'energyKcal': energyKcal,
    'proteinG': proteinG,
    'fatG': fatG,
    'carbsG': carbsG,
  };

  factory RecipeIngredient.fromJson(Map<String, dynamic> json) =>
      RecipeIngredient(
        productId: json['productId'] as String? ?? '',
        name: json['name'] as String? ?? '',
        grams: (json['grams'] as num?)?.toDouble() ?? 100,
        energyKcal: (json['energyKcal'] as num?)?.toDouble(),
        proteinG: (json['proteinG'] as num?)?.toDouble(),
        fatG: (json['fatG'] as num?)?.toDouble(),
        carbsG: (json['carbsG'] as num?)?.toDouble(),
      );
}

class DiaryRecipe {
  const DiaryRecipe({
    required this.id,
    required this.title,
    required this.ingredients,
    this.yieldGrams,
    this.yieldPortions,
    this.energyKcalPer100g,
    this.proteinGPer100g,
    this.fatGPer100g,
    this.carbsGPer100g,
    required this.createdAt,
    required this.updatedAt,
    this.localRevision = 1,
  });

  final String id;
  final String title;
  final List<RecipeIngredient> ingredients;
  final double? yieldGrams;
  final int? yieldPortions;
  final double? energyKcalPer100g;
  final double? proteinGPer100g;
  final double? fatGPer100g;
  final double? carbsGPer100g;
  final String createdAt;
  final String updatedAt;
  final int localRevision;

  double get totalRawGrams => ingredients.fold(0.0, (sum, i) => sum + i.grams);

  double get totalKcal =>
      ingredients.fold(0.0, (sum, i) => sum + (i.energyKcal ?? 0.0));

  double get totalProtein =>
      ingredients.fold(0.0, (sum, i) => sum + (i.proteinG ?? 0.0));

  double get totalFat =>
      ingredients.fold(0.0, (sum, i) => sum + (i.fatG ?? 0.0));

  double get totalCarbs =>
      ingredients.fold(0.0, (sum, i) => sum + (i.carbsG ?? 0.0));

  double? _per100g(double? Function(RecipeIngredient) pick) {
    final effectiveGrams =
        yieldGrams ?? (totalRawGrams > 0 ? totalRawGrams : null);
    if (ingredients.isEmpty ||
        effectiveGrams == null ||
        effectiveGrams <= 0 ||
        ingredients.any((i) => pick(i) == null)) {
      return null;
    }
    final total = ingredients.fold<double>(0.0, (sum, i) => sum + pick(i)!);
    return (total / effectiveGrams) * 100.0;
  }

  double? get calculatedKcalPer100g => _per100g((i) => i.energyKcal);

  double? get calculatedProteinPer100g => _per100g((i) => i.proteinG);

  double? get calculatedFatPer100g => _per100g((i) => i.fatG);

  double? get calculatedCarbsPer100g => _per100g((i) => i.carbsG);
}

class DayNutritionSummary {
  DayNutritionSummary({
    required this.date,
    Iterable<DiaryFoodEntry> entries = const [],
    this.waterMl = 0,
    this.waterEntries = const [],
    this.target,
  }) : entries = List.unmodifiable(entries);

  final String date;
  final List<DiaryFoodEntry> entries;
  final int waterMl;
  final List<DiaryWaterEntry> waterEntries;
  final DiaryNutritionTarget? target;

  double get totalKcal =>
      entries.fold(0.0, (sum, e) => sum + (e.energyKcal ?? 0.0));

  double get totalProtein =>
      entries.fold(0.0, (sum, e) => sum + (e.proteinG ?? 0.0));

  double get totalFat => entries.fold(0.0, (sum, e) => sum + (e.fatG ?? 0.0));

  double get totalCarbs =>
      entries.fold(0.0, (sum, e) => sum + (e.carbsG ?? 0.0));

  bool get isKcalComplete =>
      entries.isEmpty || entries.every((e) => e.energyKcal != null);

  bool get hasFoodRecords => entries.isNotEmpty;
  bool get isProteinComplete => entries.every((e) => e.proteinG != null);
  bool get isFatComplete => entries.every((e) => e.fatG != null);
  bool get isCarbsComplete => entries.every((e) => e.carbsG != null);
  double? get remainKcal => !hasFoodRecords || !isKcalComplete || target == null
      ? null
      : (target!.energyKcal - totalKcal).clamp(0.0, double.infinity);
  double? ratio(double known, double? goal, bool complete) =>
      !hasFoodRecords || !complete || goal == null || goal <= 0
      ? null
      : (known / goal).clamp(0.0, 1.0);
  double? get kcalProgress =>
      ratio(totalKcal, target?.energyKcal, isKcalComplete);
  double? get proteinProgress =>
      ratio(totalProtein, target?.proteinG, isProteinComplete);
  double? get fatProgress => ratio(totalFat, target?.fatG, isFatComplete);
  double? get carbsProgress =>
      ratio(totalCarbs, target?.carbsG, isCarbsComplete);

  List<DiaryFoodEntry> byMeal(MealType meal) =>
      entries.where((e) => e.meal == meal).toList();

  double mealKcal(MealType meal) =>
      byMeal(meal).fold(0.0, (sum, e) => sum + (e.energyKcal ?? 0.0));
}

class MonthNutritionStats {
  const MonthNutritionStats({
    required this.totalEnergyKcal,
    required this.daysCount,
  });

  final double totalEnergyKcal;
  final int daysCount;
  double get averageDailyKcal =>
      daysCount > 0 ? totalEnergyKcal / daysCount : 0.0;
}
