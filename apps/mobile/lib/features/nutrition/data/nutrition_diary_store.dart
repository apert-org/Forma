import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/identity/id_generator.dart';
import '../../../core/time/clock.dart';
import '../domain/nutrition_diary.dart';

class NutritionDiaryStore {
  NutritionDiaryStore(this.db, this.clock, this.ids);
  final AppDatabase db;
  final Clock clock;
  final IdGenerator ids;
  void Function()? ensureActive;

  String get _nowUtc => clock.timestampUtc();

  Stream<DayNutritionSummary> watchDay(String date) => db
      .customSelect(
        // The SQL identity must differ from other stores' invalidation watches.
        'SELECT 1 AS nutrition_day_change',
        readsFrom: {
          db.nutritionDiaryEntries,
          db.nutritionWaterEntries,
          db.nutritionTargets,
        },
      )
      .watch()
      .asyncMap((_) => loadDay(date));

  Future<DayNutritionSummary> loadDay(String date) async {
    final entryRows =
        await (db.select(db.nutritionDiaryEntries)
              ..where((r) => r.diaryDate.equals(date) & r.deletedAt.isNull())
              ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
            .get();

    final waterRows = await (db.select(
      db.nutritionWaterEntries,
    )..where((r) => r.diaryDate.equals(date) & r.deletedAt.isNull())).get();

    final targetRow =
        await (db.select(db.nutritionTargets)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.effectiveFrom.isSmallerOrEqualValue(date),
              )
              ..orderBy([(r) => OrderingTerm.desc(r.effectiveFrom)])
              ..limit(1))
            .getSingleOrNull();

    final entries = entryRows.map(_mapEntry).toList();
    final waterMl = waterRows.fold<int>(0, (sum, r) => sum + r.volumeMl);
    final target = _mapTarget(targetRow);

    return DayNutritionSummary(
      date: date,
      entries: entries,
      waterMl: waterMl,
      target: target,
      waterEntries: [
        for (final row in waterRows)
          DiaryWaterEntry(
            id: row.id,
            diaryDate: row.diaryDate,
            zoneId: row.zoneId,
            offsetMinutes: row.offsetMinutes,
            volumeMl: row.volumeMl,
            recordedAt: row.recordedAt,
            localRevision: row.localRevision,
          ),
      ],
    );
  }

  Stream<Map<String, bool>> watchWeekActivity(List<String> dates) {
    if (dates.isEmpty) return Stream.value({});
    return (db.select(db.nutritionDiaryEntries)
          ..where((r) => r.diaryDate.isIn(dates) & r.deletedAt.isNull()))
        .watch()
        .map((rows) {
          final res = {for (final d in dates) d: false};
          for (final row in rows) {
            if ((row.energyKcal ?? 0) > 0 || row.grams > 0) {
              res[row.diaryDate] = true;
            }
          }
          return res;
        });
  }

  Stream<MonthNutritionStats> watchMonthStats(String monthPrefix) {
    return (db.select(db.nutritionDiaryEntries)..where(
          (r) => r.diaryDate.like('$monthPrefix%') & r.deletedAt.isNull(),
        ))
        .watch()
        .map((rows) {
          double totalKcal = 0;
          final activeDays = <String>{};
          for (final row in rows) {
            if (row.energyKcal != null) {
              totalKcal += row.energyKcal!;
              activeDays.add(row.diaryDate);
            }
          }
          return MonthNutritionStats(
            totalEnergyKcal: totalKcal,
            daysCount: activeDays.length,
          );
        });
  }

  Stream<Map<String, MonthNutritionStats>> watchMonthlyHistory() => db
      .customSelect(
        '''SELECT substr(diary_date, 1, 7) AS month,
                  SUM(energy_kcal) AS energy,
                  COUNT(DISTINCT diary_date) AS days
           FROM nutrition_diary_entries
           WHERE deleted_at IS NULL AND energy_kcal IS NOT NULL
           GROUP BY substr(diary_date, 1, 7)''',
        readsFrom: {db.nutritionDiaryEntries},
      )
      .watch()
      .map(
        (rows) => {
          for (final row in rows)
            row.read<String>('month'): MonthNutritionStats(
              totalEnergyKcal: row.read<double>('energy'),
              daysCount: row.read<int>('days'),
            ),
        },
      );

  Future<String> addEntry({
    required String diaryDate,
    required String zoneId,
    required int offsetMinutes,
    required MealType meal,
    required String name,
    required double grams,
    String? productId,
    String? recipeId,
    String? portionName,
    double? energyKcal,
    double? proteinG,
    double? fatG,
    double? carbsG,
    bool isComplete = true,
    String? note,
  }) async {
    ensureActive?.call();
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(diaryDate)) {
      throw ArgumentError('Invalid diary date');
    }
    final trimmedName = name.trim();
    if (trimmedName.isEmpty || trimmedName.length > 300) {
      throw ArgumentError('Invalid food name');
    }
    if (!grams.isFinite || grams <= 0 || grams > 100000) {
      throw ArgumentError('Invalid portion');
    }
    for (final v in [energyKcal, proteinG, fatG, carbsG]) {
      if (v != null && (!v.isFinite || v < 0)) {
        throw ArgumentError('Invalid nutrient value');
      }
    }
    final id = ids.next();
    final now = _nowUtc;

    await db
        .into(db.nutritionDiaryEntries)
        .insert(
          NutritionDiaryEntriesCompanion.insert(
            id: id,
            diaryDate: diaryDate,
            zoneId: zoneId,
            offsetMinutes: offsetMinutes,
            meal: meal.value,
            productId: Value(productId),
            recipeId: Value(recipeId),
            nameSnapshot: trimmedName,
            grams: grams,
            portionName: Value(portionName),
            energyKcal: Value(energyKcal),
            proteinG: Value(proteinG),
            fatG: Value(fatG),
            carbsG: Value(carbsG),
            completeness: Value(isComplete ? 1 : 0),
            note: Value(note),
            createdAt: now,
            updatedAt: now,
          ),
        );

    return id;
  }

  Future<void> updateEntry(
    String id, {
    required double newGrams,
    MealType? newMeal,
    String? newNote,
  }) => db.transaction(() async {
    ensureActive?.call();
    if (!newGrams.isFinite || newGrams <= 0 || newGrams > 5000) {
      throw ArgumentError('Invalid portion');
    }
    final now = _nowUtc;
    final old = await (db.select(
      db.nutritionDiaryEntries,
    )..where((r) => r.id.equals(id))).getSingleOrNull();

    ensureActive?.call();
    if (old == null || old.deletedAt != null) return;

    final ratio = old.grams > 0 ? newGrams / old.grams : 1.0;
    final newKcal = old.energyKcal != null ? old.energyKcal! * ratio : null;
    final newProtein = old.proteinG != null ? old.proteinG! * ratio : null;
    final newFat = old.fatG != null ? old.fatG! * ratio : null;
    final newCarbs = old.carbsG != null ? old.carbsG! * ratio : null;

    await (db.update(
      db.nutritionDiaryEntries,
    )..where((r) => r.id.equals(id))).write(
      NutritionDiaryEntriesCompanion(
        grams: Value(newGrams),
        meal: newMeal != null ? Value(newMeal.value) : const Value.absent(),
        energyKcal: Value(newKcal),
        proteinG: Value(newProtein),
        fatG: Value(newFat),
        carbsG: Value(newCarbs),
        note: newNote != null ? Value(newNote) : const Value.absent(),
        updatedAt: Value(now),
        localRevision: Value(old.localRevision + 1),
      ),
    );
  });

  Future<void> deleteEntry(String id) => db.transaction(() async {
    ensureActive?.call();
    final old = await (db.select(
      db.nutritionDiaryEntries,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    if (old == null || old.deletedAt != null) return;
    final now = _nowUtc;
    await (db.update(
      db.nutritionDiaryEntries,
    )..where((r) => r.id.equals(id))).write(
      NutritionDiaryEntriesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        localRevision: Value(old.localRevision + 1),
      ),
    );
  });

  Future<void> addWater({
    required String diaryDate,
    required String zoneId,
    required int offsetMinutes,
    required int volumeMl,
  }) async {
    ensureActive?.call();
    if (volumeMl <= 0 || volumeMl > 100000) {
      throw ArgumentError('Invalid water volume');
    }
    ensureActive?.call();
    final id = ids.next();
    final now = _nowUtc;

    await db
        .into(db.nutritionWaterEntries)
        .insert(
          NutritionWaterEntriesCompanion.insert(
            id: id,
            diaryDate: diaryDate,
            zoneId: zoneId,
            offsetMinutes: offsetMinutes,
            volumeMl: volumeMl,
            recordedAt: now,
          ),
        );
  }

  Future<void> changeWater(
    DiaryWaterEntry entry, {
    int? volumeMl,
    bool remove = false,
  }) => db.transaction(() async {
    ensureActive?.call();
    if (!remove && (volumeMl == null || volumeMl <= 0 || volumeMl > 100000)) {
      throw ArgumentError('Invalid water volume');
    }
    final row =
        await (db.select(db.nutritionWaterEntries)
              ..where((r) => r.id.equals(entry.id) & r.deletedAt.isNull()))
            .getSingleOrNull();
    ensureActive?.call();
    if (row == null || row.localRevision != entry.localRevision) {
      throw StateError('Water entry changed');
    }
    await (db.update(
      db.nutritionWaterEntries,
    )..where((r) => r.id.equals(entry.id))).write(
      NutritionWaterEntriesCompanion(
        volumeMl: remove ? const Value.absent() : Value(volumeMl!),
        deletedAt: remove ? Value(_nowUtc) : const Value.absent(),
        localRevision: Value(row.localRevision + 1),
      ),
    );
  });

  Future<void> saveTarget(
    DiaryNutritionTarget target, {
    required String effectiveFrom,
  }) => db.transaction(() async {
    ensureActive?.call();
    final now = _nowUtc;
    final old =
        await (db.select(db.nutritionTargets)..where(
              (r) =>
                  r.effectiveFrom.equals(effectiveFrom) & r.deletedAt.isNull(),
            ))
            .getSingleOrNull();

    final id = old?.id ?? ids.next();

    await db
        .into(db.nutritionTargets)
        .insertOnConflictUpdate(
          NutritionTargetsCompanion.insert(
            id: id,
            effectiveFrom: effectiveFrom,
            energyKcal: target.energyKcal,
            proteinG: target.proteinG,
            fatG: target.fatG,
            carbsG: target.carbsG,
            waterMl: target.waterMl,
            source: target.source,
            createdAt: old?.createdAt ?? now,
            updatedAt: now,
            deletedAt: const Value(null),
            localRevision: Value((old?.localRevision ?? 0) + 1),
          ),
        );
  });

  Future<void> copyDay({
    required String fromDate,
    required String toDate,
    required String zoneId,
    required int offsetMinutes,
  }) => db.transaction(() async {
    ensureActive?.call();
    final rows = await (db.select(
      db.nutritionDiaryEntries,
    )..where((r) => r.diaryDate.equals(fromDate) & r.deletedAt.isNull())).get();

    for (final r in rows) {
      await addEntry(
        diaryDate: toDate,
        zoneId: zoneId,
        offsetMinutes: offsetMinutes,
        meal: MealType.fromValue(r.meal),
        name: r.nameSnapshot,
        grams: r.grams,
        productId: r.productId,
        recipeId: r.recipeId,
        portionName: r.portionName,
        energyKcal: r.energyKcal,
        proteinG: r.proteinG,
        fatG: r.fatG,
        carbsG: r.carbsG,
        isComplete: r.completeness == 1,
        note: r.note,
      );
    }
  });

  Future<String> saveRecipe({
    String? id,
    required String title,
    required List<RecipeIngredient> ingredients,
    double? yieldGrams,
    int? yieldPortions,
  }) => db.transaction(() async {
    ensureActive?.call();
    final recipeId = id ?? ids.next();
    final now = _nowUtc;
    final old = await (db.select(
      db.nutritionRecipes,
    )..where((r) => r.id.equals(recipeId))).getSingleOrNull();

    final totalRaw = ingredients.fold(0.0, (sum, i) => sum + i.grams);
    final effectiveGrams = yieldGrams ?? (totalRaw > 0 ? totalRaw : null);

    double? sumNutrientPer100(double? Function(RecipeIngredient) value) {
      if (ingredients.isEmpty ||
          effectiveGrams == null ||
          effectiveGrams <= 0 ||
          ingredients.any((i) => value(i) == null)) {
        return null;
      }
      final total = ingredients.fold<double>(0.0, (sum, i) => sum + value(i)!);
      return (total / effectiveGrams) * 100.0;
    }

    final kPer100 = sumNutrientPer100((i) => i.energyKcal);
    final pPer100 = sumNutrientPer100((i) => i.proteinG);
    final fPer100 = sumNutrientPer100((i) => i.fatG);
    final cPer100 = sumNutrientPer100((i) => i.carbsG);

    final ingredientsJson = jsonEncode(
      ingredients.map((i) => i.toJson()).toList(),
    );

    await db
        .into(db.nutritionRecipes)
        .insertOnConflictUpdate(
          NutritionRecipesCompanion.insert(
            id: recipeId,
            title: title,
            ingredientsPayload: ingredientsJson,
            yieldGrams: Value(yieldGrams),
            yieldPortions: Value(yieldPortions),
            energyKcalPer100g: Value(kPer100),
            proteinGPer100g: Value(pPer100),
            fatGPer100g: Value(fPer100),
            carbsGPer100g: Value(cPer100),
            createdAt: old?.createdAt ?? now,
            updatedAt: now,
            deletedAt: const Value(null),
            localRevision: Value((old?.localRevision ?? 0) + 1),
          ),
        );

    return recipeId;
  });

  Future<void> deleteRecipe(String id) => db.transaction(() async {
    ensureActive?.call();
    final old = await (db.select(
      db.nutritionRecipes,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    if (old == null || old.deletedAt != null) return;
    final now = _nowUtc;
    await (db.update(db.nutritionRecipes)..where((r) => r.id.equals(id))).write(
      NutritionRecipesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
        localRevision: Value(old.localRevision + 1),
      ),
    );
  });

  Stream<List<DiaryRecipe>> watchRecipes() =>
      (db.select(db.nutritionRecipes)
            ..where((r) => r.deletedAt.isNull())
            ..orderBy([(r) => OrderingTerm.asc(r.title)]))
          .watch()
          .map((rows) => rows.map(_mapRecipe).toList());

  DiaryRecipe _mapRecipe(NutritionRecipe row) {
    final decoded = (jsonDecode(row.ingredientsPayload) as List<dynamic>)
        .map((e) => RecipeIngredient.fromJson(e as Map<String, dynamic>))
        .toList();

    return DiaryRecipe(
      id: row.id,
      title: row.title,
      ingredients: decoded,
      yieldGrams: row.yieldGrams,
      yieldPortions: row.yieldPortions,
      energyKcalPer100g: row.energyKcalPer100g,
      proteinGPer100g: row.proteinGPer100g,
      fatGPer100g: row.fatGPer100g,
      carbsGPer100g: row.carbsGPer100g,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      localRevision: row.localRevision,
    );
  }

  DiaryFoodEntry _mapEntry(NutritionDiaryEntry row) => DiaryFoodEntry(
    id: row.id,
    diaryDate: row.diaryDate,
    zoneId: row.zoneId,
    offsetMinutes: row.offsetMinutes,
    meal: MealType.fromValue(row.meal),
    productId: row.productId,
    recipeId: row.recipeId,
    name: row.nameSnapshot,
    grams: row.grams,
    portionName: row.portionName,
    energyKcal: row.energyKcal,
    proteinG: row.proteinG,
    fatG: row.fatG,
    carbsG: row.carbsG,
    isComplete: row.completeness == 1,
    note: row.note,
    createdAt: row.createdAt,
    updatedAt: row.updatedAt,
    localRevision: row.localRevision,
  );

  DiaryNutritionTarget? _mapTarget(NutritionTarget? row) {
    if (row == null) return null;
    return DiaryNutritionTarget(
      id: row.id,
      energyKcal: row.energyKcal,
      proteinG: row.proteinG,
      fatG: row.fatG,
      carbsG: row.carbsG,
      waterMl: row.waterMl,
      source: row.source,
    );
  }
}
