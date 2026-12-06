import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/core/identity/id_generator.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';

class FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 11, 1, 12);
}

class SequenceIds implements IdGenerator {
  int counter = 0;
  @override
  String next() =>
      '00000000-0000-4000-8000-${(++counter).toString().padLeft(12, '0')}';
}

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

  test('monthly history uses diary date, known zero, edits and deletion after restart', () async {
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
    await add('2026-12-01', null);
    var history = await store.watchMonthlyHistory().first;
    expect(history['2026-10']!.totalEnergyKcal, 500);
    expect(history['2026-10']!.daysCount, 1);
    expect(history['2026-11']!.totalEnergyKcal, 0);
    expect(history['2026-11']!.daysCount, 1);
    expect(history.containsKey('2026-12'), isFalse);
    expect((await store.watchMonthStats('2026-11').first).daysCount, 1);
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

    // Update grams
    await store.updateEntry(entryId, newGrams: 160);
    summary = await store.watchDay('2026-11-01').first;
    expect(summary.entries.first.grams, 160);
    expect(summary.entries.first.energyKcal, 680);
    expect(summary.entries.first.proteinG, 24);

    // Delete entry
    await store.deleteEntry(entryId);
    summary = await store.watchDay('2026-11-01').first;
    expect(summary.entries, isEmpty);
    expect(summary.totalKcal, 0);
  });

  test(
    'water revisions, day isolation, reopen and account invalidation',
    () async {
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
      store.ensureActive = () => throw StateError('Account changed');
      await expectLater(
        store.changeWater(current, remove: true),
        throwsStateError,
      );
      store.ensureActive = null;
      expect((await store.loadDay('2026-11-01')).waterMl, 375);
      await store.changeWater(current, remove: true);
      expect((await store.loadDay('2026-11-01')).waterEntries, isEmpty);
    },
  );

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
