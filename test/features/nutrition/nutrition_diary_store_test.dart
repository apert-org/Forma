import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';

import '../../support/test_helpers.dart';

void main() {
  late Directory directory;
  late File file;
  late AppDatabase db;
  late SequenceIds ids;
  late FixedClock clock;
  late NutritionDiaryStore store;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('forma_nutrition_diary_');
    file = File('${directory.path}/forma.sqlite');
    db = AppDatabase(NativeDatabase(file));
    ids = SequenceIds();
    clock = FixedClock();

    store = NutritionDiaryStore(db, clock, ids);
  });

  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test('MealType.fromValue parses known values and throws on unknown', () {
    expect(MealType.fromValue('breakfast'), MealType.breakfast);
    expect(MealType.fromValue('Dinner'), MealType.dinner);
    expect(() => MealType.fromValue('brunch'), throwsFormatException);
  });

  test('monthly history uses diary date, known zero, completeness, edits and deletion after restart', () async {
    Future<String> add(String day, double? kcal) => store.addEntry(
      diaryDate: day,
      zoneId: 'Pacific/Auckland',
      offsetMinutes: 780,
      meal: MealType.breakfast,
      name: 'Food',
      grams: 100,
      energyKcal: kcal,
    );
    final id = await add('2026-10-31', 300);
    await add('2026-10-31', 200);
    await add('2026-11-01', 0);
    await add('2026-11-02', null);
    await add('2026-12-01', null);
    var history = await store.watchMonthlyHistory().first;
    expect(history['2026-10']!.totalEnergyKcal, 500);
    expect(history['2026-10']!.daysCount, 1);
    expect(history['2026-10']!.isComplete, isTrue);
    expect(history['2026-11']!.totalEnergyKcal, 0);
    expect(history['2026-11']!.daysCount, 1);
    expect(history['2026-11']!.isComplete, isFalse);
    expect(history.containsKey('2026-12'), isFalse);
    final novStats = await store.watchMonthStats('2026-11').first;
    expect(novStats.daysCount, 1);
    expect(novStats.isComplete, isFalse);
    await store.updateEntry(id, newGrams: 50);
    expect(
      (await store.watchMonthlyHistory().first)['2026-10']!.totalEnergyKcal,
      350,
    );
    await store.deleteEntry(id);
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = NutritionDiaryStore(db, clock, ids);
    history = await store.watchMonthlyHistory().first;
    expect(history['2026-10']!.totalEnergyKcal, 200);
    expect(history['2026-11']!.totalEnergyKcal, 0);
  });

  test('targets honor effective_to and loadDayRange batches entries, water and targets', () async {
    await db
        .into(db.nutritionTargets)
        .insert(
          NutritionTargetsCompanion.insert(
            id: 'expired',
            effectiveFrom: '2026-11-01',
            effectiveTo: const Value('2026-11-02'),
            energyKcal: 1800,
            proteinG: 120,
            fatG: 60,
            carbsG: 195,
            waterMl: 2000,
            source: 'manual',
            createdAt: clock.timestampUtc(),
            updatedAt: clock.timestampUtc(),
          ),
        );
    await store.addEntry(
      diaryDate: '2026-11-01',
      zoneId: 'UTC',
      offsetMinutes: 0,
      meal: MealType.breakfast,
      name: 'Oats',
      grams: 100,
      energyKcal: 350,
    );
    await store.addWater(
      diaryDate: '2026-11-02',
      zoneId: 'UTC',
      offsetMinutes: 0,
      volumeMl: 500,
    );

    expect((await store.loadDay('2026-11-02')).target?.id, 'expired');
    expect((await store.loadDay('2026-11-03')).target, isNull);

    final range = await store.loadDayRange('2026-11-01', '2026-11-03');
    expect(range.keys.toList(), ['2026-11-01', '2026-11-02', '2026-11-03']);
    expect(range['2026-11-01']!.totalKcal, 350);
    expect(range['2026-11-01']!.target?.id, 'expired');
    expect(range['2026-11-02']!.waterMl, 500);
    expect(range['2026-11-02']!.target?.id, 'expired');
    expect(range['2026-11-03']!.entries, isEmpty);
    expect(range['2026-11-03']!.target, isNull);
  });

  test('updateEntry supports >5kg, optimistic concurrency and integer scaling from product', () async {
    final foods = FoodStore(db, clock, ids, 'local');
    await foods.save(
      FoodProduct(
        id: 'rice',
        name: 'Rice',
        accountId: 'local',
        nutrientsPer100g: FoodNutrients(
          energyMkcal: 130000,
          proteinMg: 2700,
          fatMg: 300,
          carbsMg: 28200,
        ),
      ),
      expectedRevision: 0,
    );
    final id = await store.addEntry(
      diaryDate: '2026-11-01',
      zoneId: 'UTC',
      offsetMinutes: 0,
      meal: MealType.lunch,
      name: 'Rice',
      productId: 'rice',
      grams: 100,
      energyKcal: 130,
      proteinG: 2.7,
      fatG: 0.3,
      carbsG: 28.2,
    );
    await store.updateEntry(id, newGrams: 10000, expectedRevision: 0);
    final updated = (await store.loadDay('2026-11-01')).entries.single;
    expect(updated.grams, 10000);
    expect(updated.energyKcal, 13000);
    expect(updated.localRevision, 1);

    await expectLater(
      store.updateEntry(id, newGrams: 150, expectedRevision: 0),
      throwsStateError,
    );

    // Repeated edits derived from per-100g product stay exact without drift.
    await store.updateEntry(id, newGrams: 33.333, expectedRevision: 1);
    await store.updateEntry(id, newGrams: 100, expectedRevision: 2);
    final roundTrip = (await store.loadDay('2026-11-01')).entries.single;
    expect(roundTrip.energyKcal, 130);
    expect(roundTrip.proteinG, 2.7);
    expect(roundTrip.fatG, 0.3);
    expect(roundTrip.carbsG, 28.2);
  });

  test('addWater validates date, zone and offset', () async {
    await expectLater(
      store.addWater(
        diaryDate: '2026-13-01',
        zoneId: 'UTC',
        offsetMinutes: 0,
        volumeMl: 250,
      ),
      throwsArgumentError,
    );
    await expectLater(
      store.addWater(
        diaryDate: '2026-11-01',
        zoneId: '   ',
        offsetMinutes: 0,
        volumeMl: 250,
      ),
      throwsArgumentError,
    );
    await expectLater(
      store.addWater(
        diaryDate: '2026-11-01',
        zoneId: 'UTC',
        offsetMinutes: 900,
        volumeMl: 250,
      ),
      throwsArgumentError,
    );
  });

  test('add, read, update, delete diary entry and water', () async {
    final entryId = await store.addEntry(
      diaryDate: '2026-11-01',
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      meal: MealType.breakfast,
      name: 'Oatmeal with berries',
      grams: 80,
      energyKcal: 340,
      proteinG: 12,
      fatG: 8,
      carbsG: 54,
    );

    await store.addWater(
      diaryDate: '2026-11-01',
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      volumeMl: 250,
    );

    var summary = await store.watchDay('2026-11-01').first;
    expect(summary.entries.length, 1);
    expect(summary.entries.first.name, 'Oatmeal with berries');
    expect(summary.totalKcal, 340);
    expect(summary.totalProtein, 12);
    expect(summary.totalFat, 8);
    expect(summary.totalCarbs, 54);
    expect(summary.waterMl, 250);
    expect(summary.target, isNull);
    expect(summary.remainKcal, isNull);
    expect(summary.kcalProgress, isNull);

    await store.updateEntry(entryId, newGrams: 160);
    summary = await store.watchDay('2026-11-01').first;
    expect(summary.entries.first.grams, 160);
    expect(summary.entries.first.energyKcal, 680);
    expect(summary.entries.first.proteinG, 24);

    await store.deleteEntry(entryId);
    summary = await store.watchDay('2026-11-01').first;
    expect(summary.entries, isEmpty);
    expect(summary.totalKcal, 0);
  });

  test('water revisions, day isolation and reopen', () async {
    await store.addWater(
      diaryDate: '2026-11-01',
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      volumeMl: 250,
    );
    final original = (await store.loadDay('2026-11-01')).waterEntries.single;
    await store.changeWater(original, volumeMl: 375);
    await expectLater(
      store.changeWater(original, volumeMl: 500),
      throwsStateError,
    );
    expect((await store.loadDay('2026-11-02')).waterEntries, isEmpty);
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = NutritionDiaryStore(db, clock, ids);
    final current = (await store.loadDay('2026-11-01')).waterEntries.single;
    expect(current.volumeMl, 375);
    await store.changeWater(current, remove: true);
    expect((await store.loadDay('2026-11-01')).waterEntries, isEmpty);
  });

  test('copyDay duplicates entries to another date', () async {
    await store.addEntry(
      diaryDate: '2026-11-01',
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      meal: MealType.lunch,
      name: 'Chicken breast with rice',
      grams: 280,
      energyKcal: 430,
      proteinG: 46,
      fatG: 6,
      carbsG: 48,
    );

    await store.copyDay(
      fromDate: '2026-11-01',
      toDate: '2026-11-02',
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
    );

    final summary = await store.watchDay('2026-11-02').first;
    expect(summary.entries.length, 1);
    expect(summary.entries.first.name, 'Chicken breast with rice');
    expect(summary.totalKcal, 430);
  });
}
