import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/identity/id_generator.dart';
import '../../../core/time/clock.dart';
import '../domain/food_product.dart';
import '../domain/nutrition_diary.dart';

class NutritionDiaryStore {
  NutritionDiaryStore(this.db, this.clock, this.ids);
  final AppDatabase db;
  final Clock clock;
  final IdGenerator ids;

  String get _nowUtc => clock.timestampUtc();

  void _validateDayMeta(String date, String zoneId, int offsetMinutes) {
    try {
      parseDay(date);
    } catch (_) {
      throw ArgumentError('Invalid diary date');
    }
    if (zoneId.trim().isEmpty || offsetMinutes.abs() > 840) {
      throw ArgumentError('Invalid time zone');
    }
  }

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
                    r.effectiveFrom.isSmallerOrEqualValue(date) &
                    (r.effectiveTo.isNull() |
                        r.effectiveTo.isBiggerOrEqualValue(date)),
              )
              ..orderBy([(r) => OrderingTerm.desc(r.effectiveFrom)])
              ..limit(1))
            .getSingleOrNull();

    return DayNutritionSummary(
      date: date,
      entries: entryRows.map(_mapEntry).toList(),
      waterMl: waterRows.fold<int>(0, (sum, r) => sum + r.volumeMl),
      target: _mapTarget(targetRow),
      waterEntries: waterRows.map(_mapWater).toList(),
    );
  }

  /// Loads inclusive `[fromDate, toDate]` summaries with 3 batched SQL queries.
  Future<Map<String, DayNutritionSummary>> loadDayRange(
    String fromDate,
    String toDate,
  ) async {
    final start = parseDay(fromDate);
    final end = parseDay(toDate);
    final startUtc = DateTime.utc(start.year, start.month, start.day);
    final endUtc = DateTime.utc(end.year, end.month, end.day);
    if (endUtc.isBefore(startUtc)) {
      throw ArgumentError('Invalid date range');
    }

    final entryRows =
        await (db.select(db.nutritionDiaryEntries)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.diaryDate.isBiggerOrEqualValue(fromDate) &
                    r.diaryDate.isSmallerOrEqualValue(toDate),
              )
              ..orderBy([(r) => OrderingTerm.asc(r.createdAt)]))
            .get();

    final waterRows =
        await (db.select(db.nutritionWaterEntries)..where(
              (r) =>
                  r.deletedAt.isNull() &
                  r.diaryDate.isBiggerOrEqualValue(fromDate) &
                  r.diaryDate.isSmallerOrEqualValue(toDate),
            ))
            .get();

    final targetRows =
        await (db.select(db.nutritionTargets)
              ..where(
                (r) =>
                    r.deletedAt.isNull() &
                    r.effectiveFrom.isSmallerOrEqualValue(toDate) &
                    (r.effectiveTo.isNull() |
                        r.effectiveTo.isBiggerOrEqualValue(fromDate)),
              )
              ..orderBy([(r) => OrderingTerm.desc(r.effectiveFrom)]))
            .get();

    final entriesByDay = <String, List<DiaryFoodEntry>>{};
    for (final row in entryRows) {
      (entriesByDay[row.diaryDate] ??= []).add(_mapEntry(row));
    }

    final waterByDay = <String, List<DiaryWaterEntry>>{};
    for (final row in waterRows) {
      (waterByDay[row.diaryDate] ??= []).add(_mapWater(row));
    }

    final daysCount = endUtc.difference(startUtc).inDays + 1;
    final result = <String, DayNutritionSummary>{};
    for (var i = 0; i < daysCount; i++) {
      final date = diaryDate(
        DateTime.utc(start.year, start.month, start.day + i),
      );
      NutritionTarget? matchingTarget;
      for (final t in targetRows) {
        if (t.effectiveFrom.compareTo(date) <= 0 &&
            (t.effectiveTo == null || t.effectiveTo!.compareTo(date) >= 0)) {
          matchingTarget = t;
          break;
        }
      }
      final dayWater = waterByDay[date] ?? const [];
      result[date] = DayNutritionSummary(
        date: date,
        entries: entriesByDay[date] ?? const [],
        waterMl: dayWater.fold<int>(0, (sum, w) => sum + w.volumeMl),
        waterEntries: dayWater,
        target: _mapTarget(matchingTarget),
      );
    }
    return result;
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
          var isComplete = true;
          for (final row in rows) {
            if (row.energyKcal != null) {
              totalKcal += row.energyKcal!;
              activeDays.add(row.diaryDate);
            } else {
              isComplete = false;
            }
          }
          return MonthNutritionStats(
            totalEnergyKcal: totalKcal,
            daysCount: activeDays.length,
            isComplete: isComplete,
          );
        });
  }

  Stream<Map<String, MonthNutritionStats>> watchMonthlyHistory() => db
      .customSelect(
        '''SELECT substr(diary_date, 1, 7) AS month,
                  SUM(energy_kcal) AS energy,
                  COUNT(DISTINCT CASE WHEN energy_kcal IS NOT NULL THEN diary_date END) AS days,
                  SUM(CASE WHEN energy_kcal IS NULL THEN 1 ELSE 0 END) AS unknown_rows
           FROM nutrition_diary_entries
           WHERE deleted_at IS NULL
           GROUP BY substr(diary_date, 1, 7)
           HAVING COUNT(energy_kcal) > 0''',
        readsFrom: {db.nutritionDiaryEntries},
      )
      .watch()
      .map(
        (rows) => {
          for (final row in rows)
            row.read<String>('month'): MonthNutritionStats(
              totalEnergyKcal: row.read<double>('energy'),
              daysCount: row.read<int>('days'),
              isComplete: row.read<int>('unknown_rows') == 0,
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
    _validateDayMeta(diaryDate, zoneId, offsetMinutes);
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
    int? expectedRevision,
  }) => db.transaction(() async {
    if (!newGrams.isFinite || newGrams <= 0 || newGrams > 100000) {
      throw ArgumentError('Invalid portion');
    }
    final now = _nowUtc;
    final old = await (db.select(
      db.nutritionDiaryEntries,
    )..where((r) => r.id.equals(id))).getSingleOrNull();

    if (old == null || old.deletedAt != null) return;
    if (expectedRevision != null && old.localRevision != expectedRevision) {
      throw StateError('Diary entry changed');
    }

    final newMassMg = (newGrams * 1000).round();
    double? newKcal;
    double? newProtein;
    double? newFat;
    double? newCarbs;

    // Prefer deriving directly from the linked product's stored per-100g units
    // so repeated edits never accumulate floating-point drift.
    FoodNutrients? per100g;
    if (old.productId != null) {
      final productRow =
          await (db.select(db.nutritionProducts)..where(
                (r) => r.id.equals(old.productId!) & r.deletedAt.isNull(),
              ))
              .getSingleOrNull();
      if (productRow != null) {
        try {
          final decoded =
              jsonDecode(productRow.payload) as Map<String, dynamic>;
          final rawNutrients =
              decoded['nutrients_per_100g'] as Map<String, dynamic>?;
          if (rawNutrients != null) {
            per100g = FoodNutrients.fromJson(rawNutrients);
          }
        } catch (_) {
          per100g = null;
        }
      }
    }

    if (per100g != null) {
      final scaled = per100g.forMass(newMassMg);
      newKcal = scaled.energyMkcal == null ? null : scaled.energyMkcal! / 1000;
      newProtein = scaled.proteinMg == null ? null : scaled.proteinMg! / 1000;
      newFat = scaled.fatMg == null ? null : scaled.fatMg! / 1000;
      newCarbs = scaled.carbsMg == null ? null : scaled.carbsMg! / 1000;
    } else {
      final oldMassMg = (old.grams * 1000).round();
      int? toPer100g(double? total) {
        if (total == null || oldMassMg <= 0) return null;
        final milli = (total * 1000).round();
        return roundFoodRatio(
          BigInt.from(milli) * BigInt.from(100000),
          BigInt.from(oldMassMg),
        );
      }

      final derived = FoodNutrients(
        energyMkcal: toPer100g(old.energyKcal),
        proteinMg: toPer100g(old.proteinG),
        fatMg: toPer100g(old.fatG),
        carbsMg: toPer100g(old.carbsG),
      ).forMass(newMassMg);
      newKcal = derived.energyMkcal == null
          ? null
          : derived.energyMkcal! / 1000;
      newProtein = derived.proteinMg == null ? null : derived.proteinMg! / 1000;
      newFat = derived.fatMg == null ? null : derived.fatMg! / 1000;
      newCarbs = derived.carbsMg == null ? null : derived.carbsMg! / 1000;
    }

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
    _validateDayMeta(diaryDate, zoneId, offsetMinutes);
    if (volumeMl <= 0 || volumeMl > 100000) {
      throw ArgumentError('Invalid water volume');
    }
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
    if (!remove && (volumeMl == null || volumeMl <= 0 || volumeMl > 100000)) {
      throw ArgumentError('Invalid water volume');
    }
    final row =
        await (db.select(db.nutritionWaterEntries)
              ..where((r) => r.id.equals(entry.id) & r.deletedAt.isNull()))
            .getSingleOrNull();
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
    parseDay(effectiveFrom);
    if (!target.energyKcal.isFinite ||
        target.energyKcal <= 0 ||
        target.waterMl < 1 ||
        !target.proteinG.isFinite ||
        target.proteinG < 0 ||
        !target.fatG.isFinite ||
        target.fatG < 0 ||
        !target.carbsG.isFinite ||
        target.carbsG < 0) {
      throw ArgumentError('Invalid nutrition target');
    }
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
    _validateDayMeta(toDate, zoneId, offsetMinutes);
    parseDay(fromDate);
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

  DiaryWaterEntry _mapWater(NutritionWaterEntry row) => DiaryWaterEntry(
    id: row.id,
    diaryDate: row.diaryDate,
    zoneId: row.zoneId,
    offsetMinutes: row.offsetMinutes,
    volumeMl: row.volumeMl,
    recordedAt: row.recordedAt,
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
