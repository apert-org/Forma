import 'dart:convert';
import 'dart:typed_data';

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/domain/food_library.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/nutrition/domain/food_search.dart';
import 'package:forma/features/settings/data/data_transfer_store.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;

void main() {
  late AppDatabase db;
  late FoodStore store;
  late Directory directory;
  late File file;
  late SequenceIds ids;
  final clock = FixedClock();

  FoodProduct food({String id = 'food', String name = 'Cottage cheese'}) =>
      FoodProduct(
        id: id,
        name: name,
        brand: 'Meadow',
        accountId: 'local',
        nutrientsPer100g: FoodNutrients(
          energyMkcal: 121000,
          proteinMg: null,
          fatMg: 0,
          carbsMg: 2500,
        ),
        portions: [FoodPortion(id: 'portion', name: 'Pack', massMg: 180500)],
      );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('forma_food_');
    file = File('${directory.path}/db.sqlite');
    db = AppDatabase(NativeDatabase(file));
    ids = SequenceIds();
    store = FoodStore(db, clock, ids, 'local');
  });

  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test('migration from v3 removes bundled foods and keeps personal foods and diary history', () async {
    await store.save(food(), expectedRevision: 0);
    const commonId = 'old-common';
    const commonName = 'Legacy food';
    await db
        .into(db.nutritionProducts)
        .insert(
          NutritionProductsCompanion.insert(
            id: commonId,
            payload: jsonEncode({'id': commonId, 'name': commonName}),
            createdAt: 'now',
            updatedAt: 'now',
          ),
        );
    await store.setFavorite(commonId, true);
    await store.remember(commonId);
    await db
        .into(db.nutritionDiaryEntries)
        .insert(
          NutritionDiaryEntriesCompanion.insert(
            id: 'history',
            diaryDate: '2026-11-01',
            zoneId: 'UTC',
            offsetMinutes: 0,
            meal: 'lunch',
            nameSnapshot: commonName,
            grams: 100,
            createdAt: 'now',
            updatedAt: 'now',
          ),
        );
    await db.customStatement('PRAGMA user_version = 3');
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = FoodStore(db, clock, ids, 'local');
    expect((await store.watch().first).products.single.product.id, 'food');
    expect(await db.select(db.nutritionFavorites).get(), isEmpty);
    expect(await db.select(db.nutritionRecent).get(), isEmpty);
    expect(
      (await db.select(db.nutritionDiaryEntries).get()).single.nameSnapshot,
      commonName,
    );
    expect(
      (await db.select(db.nutritionDiaryEntries).get()).single.energyKcal,
      isNull,
    );
  });

  test('product photos are atomic, private, persistent, excluded from archives and removed with product', () async {
    final bytes = Uint8List.fromList([137, 80, 78, 71]);
    await store.save(
      food(),
      expectedRevision: 0,
      photoBytes: bytes,
      replacePhoto: true,
    );
    expect(await store.loadPhoto('food'), bytes);
    expect(await FoodStore(db, clock, ids, 'other').loadPhoto('food'), isNull);
    await expectLater(
      store.save(food(name: 'stale'), expectedRevision: 0, replacePhoto: true),
      throwsA(isA<StaleFoodEdit>()),
    );
    expect(await store.loadPhoto('food'), bytes);
    final transfer = DataTransferStore(db, clock);
    final archive = await transfer.exportData();
    expect((archive['nutrition'] as Map).keys, isNot(contains('photos')));
    expect(jsonEncode(archive), isNot(contains(base64Encode(bytes))));
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = FoodStore(db, clock, ids, 'local');
    expect(await store.loadPhoto('food'), bytes);
    await store.delete((await store.watch().first).find('food')!);
    expect(await db.select(db.nutritionProductPhotos).get(), isEmpty);
  });

  test('products, portions, nutrients and search are consistent and survive reopen', () async {
    await store.save(food(), expectedRevision: 0);
    await store.remember('food');
    await store.setFavorite('food', true);

    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = FoodStore(db, clock, ids, 'local');

    final library = await store.watch().first;
    expect(library.products, hasLength(1));
    expect(library.favorites, {'food'});
    expect(library.recent, ['food']);

    final product = library.find('food')!.product;
    expect(product.name, 'Cottage cheese');
    expect(product.portions.single.massMg, 180500);
    expect(product.nutrientsPer100g.energyMkcal, 121000);
    expect(product.nutrientsPer100g.proteinMg, isNull);
    expect(product.nutrientsPer100g.carbsMg, 2500);

    final search = FoodSearch(
      accountId: 'local',
      products: library.products.map((p) => p.product),
    );
    expect(search.search('cot mead').single.id, 'food');
    expect(search.search('no such food'), isEmpty);
  });

  test('edit CAS, retry, stale deletion, tombstone and deleted favorite stay consistent', () async {
    await store.save(food(), expectedRevision: 0);
    final stale = (await store.watch().first).find('food')!;
    await store.save(food(name: 'Soft cottage cheese'), expectedRevision: 1);
    await expectLater(
      store.save(food(name: 'Overwrite'), expectedRevision: 1),
      throwsA(isA<StaleFoodEdit>()),
    );
    await expectLater(store.delete(stale), throwsA(isA<StaleFoodEdit>()));
    await store.setFavorite('food', true);
    await store.remember('food');
    final current = (await store.watch().first).find('food')!;
    await store.delete(current);
    await store.delete(current);
    expect((await store.watch().first).products, isEmpty);
    expect(await db.select(db.nutritionRecent).get(), isEmpty);

    await expectLater(
      store.save(food(), expectedRevision: 2),
      throwsA(isA<StaleFoodEdit>()),
    );
    await expectLater(
      store.setFavorite('food', true),
      throwsA(isA<StaleFoodEdit>()),
    );
  });
}
