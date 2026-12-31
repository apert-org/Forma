import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/nutrition/domain/food_photo_estimate.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/nutrition/domain/food_search.dart';

FoodProduct personal(
  String id,
  String name, {
  String owner = 'guest',
  String? brand,
}) => FoodProduct(
  id: id,
  name: name,
  accountId: owner,
  brand: brand,
  nutrientsPer100g: FoodNutrients(),
);

void main() {
  test('decimal input preserves unknown, zero and exact milligrams', () {
    expect(parseFoodValue(''), isNull);
    expect(parseFoodValue('  '), isNull);
    expect(parseFoodValue('0'), 0);
    expect(parseFoodValue('125,5'), 125500);
    expect(parseFoodValue('0.0005'), 1);
    expect(parseFoodValue('0.00049'), 0);
    expect(parseFoodValue('9007199254740.991'), maxFoodInteger);
    for (final text in [
      '-1',
      'NaN',
      '1e3',
      '1,2.3',
      'Infinity',
      '9007199254740.992',
      '1' * 65,
    ]) {
      expect(() => parseFoodValue(text), throwsFormatException, reason: text);
    }
  });

  test('documented 200 g example retains unknown carbs and known zero fat', () {
    final nutrients = FoodNutrients(
      energyMkcal: 121000,
      proteinMg: 16000,
      fatMg: 0,
    );
    final result = nutrients.forMass(200000);
    expect(result.energyMkcal, 242000);
    expect(result.proteinMg, 32000);
    expect(result.fatMg, 0);
    expect(result.carbsMg, isNull);
    expect(result.isComplete, isFalse);
    expect(nutrients.forMass(null).toJson().values, everyElement(isNull));
  });

  test(
    'fractional mass and half-unit rounding use exact integer arithmetic',
    () {
      final values = FoodNutrients(
        energyMkcal: 123456,
        proteinMg: 1,
        fatMg: 0,
        carbsMg: 0,
      );
      expect(values.forMass(125500).energyMkcal, 154937);
      expect(values.forMass(50000).proteinMg, 1);
      expect(values.forMass(49999).proteinMg, 0);
      expect(values.isComplete, isTrue);
      expect(() => values.forMass(0), throwsArgumentError);
      expect(() => values.forMass(-1), throwsArgumentError);
      expect(
        () =>
            FoodNutrients(energyMkcal: maxFoodInteger).forMass(maxFoodInteger),
        throwsArgumentError,
      );
    },
  );

  test('portions require measured mass and preserve fractional counts', () {
    final portion = FoodPortion(id: 'slice', name: 'Slice', massMg: 32500);
    expect(portion.massFor(1500), 48750);
    expect(() => portion.massFor(0), throwsArgumentError);
    expect(
      () => FoodPortion(id: 'cup', name: 'Cup', massMg: 0),
      throwsArgumentError,
    );
    final product = FoodProduct(
      id: 'bread',
      name: 'Bread',
      accountId: 'guest',
      nutrientsPer100g: FoodNutrients(),
      portions: [portion],
    );
    expect(product.portion('slice'), same(portion));
    expect(() => product.portion('unknown'), throwsArgumentError);
  });

  test('serialization preserves unknown values, portions and ownership', () {
    final original = FoodProduct(
      id: 'sample:1',
      name: 'Test food',
      accountId: 'local',
      nutrientsPer100g: FoodNutrients(fatMg: 0),
      portions: [FoodPortion(id: 'piece', name: 'Piece', massMg: 125000)],
    );
    final copy = FoodProduct.fromJson(
      jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>,
    );
    expect(copy.toJson(), original.toJson());
    expect(copy.accountId, 'local');
    expect(copy.nutrientsPer100g.energyMkcal, isNull);
    expect(copy.nutrientsPer100g.fatMg, 0);
    expect(copy.portion('piece').massMg, 125000);
  });

  test('invalid products and portions are rejected', () {
    expect(() => personal('x', ' '), throwsArgumentError);
    expect(() => personal('x', 'Apple', owner: ''), throwsArgumentError);
    expect(() => FoodNutrients(proteinMg: -1), throwsArgumentError);
    expect(
      () => FoodNutrients(energyMkcal: maxFoodInteger + 1),
      throwsArgumentError,
    );
    final p = FoodPortion(id: 'p', name: 'Piece', massMg: 1000);
    expect(
      () => FoodProduct(
        id: 'x',
        name: 'Apple',
        accountId: 'guest',
        nutrientsPer100g: FoodNutrients(),
        portions: [p, p],
      ),
      throwsArgumentError,
    );
  });

  test('product portions are immutable snapshots', () {
    final portions = [FoodPortion(id: 'p', name: 'Piece', massMg: 1000)];
    final product = FoodProduct(
      id: 'x',
      name: 'Apple',
      accountId: 'guest',
      nutrientsPer100g: FoodNutrients(),
      portions: portions,
    );
    portions.clear();
    expect(product.portions, hasLength(1));
    expect(() => product.portions.clear(), throwsUnsupportedError);
  });

  test('search combines tokens, normalizes case and has an empty result', () {
    final search = FoodSearch(
      accountId: 'guest',
      products: [
        personal('1', 'Cottage cheese 5%', brand: 'Green Valley'),
        personal('2', 'Cottage cheese 9%'),
        personal('3', 'Apple'),
      ],
    );
    expect(search.search(' COTTAGE, green  ').map((p) => p.id), ['1']);
    expect(search.search('cottage 9').map((p) => p.id), ['2']);
    expect(search.search('nonexistent'), isEmpty);
    expect(search.search(''), hasLength(3));
  });

  test('search supports Unicode accented and Cyrillic queries', () {
    final search = FoodSearch(
      accountId: 'guest',
      products: [
        personal('cafe', 'Café au lait', brand: 'Paris'),
        personal('creme', 'Crème brûlée'),
        personal('yogurt', 'Йогурт греческий'),
      ],
    );
    expect(search.search('Café').map((p) => p.id), ['cafe']);
    expect(search.search('café').map((p) => p.id), ['cafe']);
    expect(search.search('Йогурт').map((p) => p.id), ['yogurt']);
    expect(search.search('йогурт греч').map((p) => p.id), ['yogurt']);
    expect(search.search('Crème').map((p) => p.id), ['creme']);
    expect(search.search('Кефир'), isEmpty);
  });

  test('detectFoodPhotoMime identifies jpeg, png and webp magic bytes', () {
    expect(detectFoodPhotoMime([0xFF, 0xD8, 0xFF, 0xE0]), 'image/jpeg');
    expect(detectFoodPhotoMime([0x89, 0x50, 0x4E, 0x47]), 'image/png');
    expect(
      detectFoodPhotoMime([
        0x52,
        0x49,
        0x46,
        0x46,
        0x00,
        0x00,
        0x00,
        0x00,
        0x57,
        0x45,
        0x42,
        0x50,
      ]),
      'image/webp',
    );
  });

  test('FoodPhotoEstimate parses exact decimal values without float drift', () {
    final estimate = FoodPhotoEstimate.fromJson({
      'name': 'Oatmeal',
      'per_100g': {
        'energy_kcal': 389.125,
        'protein_g': 16.9,
        'fat_g': 0,
        'carbs_g': 66.27,
      },
    });
    expect(estimate.nutrients.energyMkcal, 389125);
    expect(estimate.nutrients.proteinMg, 16900);
    expect(estimate.nutrients.fatMg, 0);
    expect(estimate.nutrients.carbsMg, 66270);
  });

  test('foreign profile is excluded from search, favorites and recents', () {
    final search = FoodSearch(
      accountId: 'guest',
      products: [
        personal('mine', 'My food'),
        personal('foreign', 'Other food', owner: 'other'),
      ],
    );
    expect(search.search('food').map((p) => p.id), ['mine']);
    expect(
      search.search('', favoritesOnly: true, favoriteIds: {'foreign'}),
      isEmpty,
    );
    expect(
      search.search('', recentIds: ['foreign']).map((p) => p.id),
      isNot(contains('foreign')),
    );
    expect(() => FoodSearch(accountId: '', products: []), throwsArgumentError);
  });

  test('empty search orders recent then favorite; ignores removed IDs', () {
    final search = FoodSearch(
      accountId: 'guest',
      products: [
        personal('apple', 'Apple'),
        personal('pear', 'Pear'),
        personal('milk', 'Milk'),
      ],
    );
    expect(
      search
          .search(
            '',
            recentIds: ['missing', 'apple', 'apple'],
            favoriteIds: {'milk'},
          )
          .map((p) => p.id),
      ['apple', 'milk', 'pear'],
    );
    expect(
      search
          .search('pear', recentIds: ['apple'], favoriteIds: {'milk'})
          .map((p) => p.id),
      ['pear'],
    );
    expect(
      search
          .search('', favoritesOnly: true, favoriteIds: {'milk', 'missing'})
          .map((p) => p.id),
      ['milk'],
    );
    expect(
      () => FoodSearch(
        accountId: 'guest',
        products: [personal('1', 'A'), personal('1', 'B')],
      ),
      throwsArgumentError,
    );
  });
}
