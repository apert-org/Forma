/// Computes Atwater energy estimate in kcal from macronutrient grams.
double macroCalories(double proteinG, double fatG, double carbsG) =>
    proteinG * 4 + fatG * 9 + carbsG * 4;

enum MealType {
  breakfast('breakfast', 'Breakfast'),
  lunch('lunch', 'Lunch'),
  dinner('dinner', 'Dinner'),
  snack('snack', 'Snack');

  const MealType(this.value, this.label);
  final String value;
  final String label;

  static MealType fromValue(String value) {
    final normalized = value.trim().toLowerCase();
    for (final meal in MealType.values) {
      if (meal.value == normalized || meal.label.toLowerCase() == normalized) {
        return meal;
      }
    }
    throw FormatException('Unknown meal type: $value');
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

  final String id;
  final double energyKcal;
  final double proteinG;
  final double fatG;
  final double carbsG;
  final int waterMl;
  final String source;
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
    this.isComplete = true,
  });

  final double totalEnergyKcal;
  final int daysCount;
  final bool isComplete;
  double get averageDailyKcal =>
      daysCount > 0 ? totalEnergyKcal / daysCount : 0.0;
}
