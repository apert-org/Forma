import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;

void main() {
  test(
    'DiaryRecipe calculates Kcal and macros with yieldGrams and portions',
    () {
      final recipe = DiaryRecipe(
        id: 'r1',
        title: 'Milk oatmeal',
        ingredients: const [
          RecipeIngredient(
            productId: 'p1',
            name: 'Rolled oats',
            grams: 100,
            energyKcal: 340,
            proteinG: 12,
            fatG: 8,
            carbsG: 54,
          ),
          RecipeIngredient(
            productId: 'p2',
            name: 'Milk 2.5%',
            grams: 200,
            energyKcal: 120,
            proteinG: 6,
            fatG: 5,
            carbsG: 10,
          ),
        ],
        yieldGrams: 250, // reduced to 250 g after cooking
        yieldPortions: 2,
        createdAt: '2026-11-01T12:00:00Z',
        updatedAt: '2026-11-01T12:00:00Z',
        localRevision: 1,
      );

      expect(recipe.totalRawGrams, 300);
      expect(recipe.totalKcal, 460);
      expect(recipe.totalProtein, 18);
      expect(recipe.totalFat, 13);
      expect(recipe.totalCarbs, 64);

      // Per 100g based on yieldGrams 250: (460 / 250) * 100 = 184
      expect(recipe.calculatedKcalPer100g, 184);
      expect(recipe.calculatedProteinPer100g, (18 / 250) * 100);
      expect(recipe.calculatedFatPer100g, (13 / 250) * 100);
      expect(recipe.calculatedCarbsPer100g, (64 / 250) * 100);
    },
  );

  test('Save and watch recipes in NutritionDiaryStore', () async {
    final directory = await Directory.systemTemp.createTemp('forma_recipe_');
    final file = File('${directory.path}/forma.sqlite');
    final db = AppDatabase(NativeDatabase(file));
    final ids = SequenceIds();
    final clock = FixedClock();
    final store = NutritionDiaryStore(db, clock, ids);

    final recipeId = await store.saveRecipe(
      title: 'Cottage cheese pancakes',
      ingredients: const [
        RecipeIngredient(
          productId: 'p-cottage',
          name: 'Cottage cheese 5%',
          grams: 200,
          energyKcal: 242,
          proteinG: 32,
          fatG: 10,
          carbsG: 6,
        ),
        RecipeIngredient(
          productId: 'p-egg',
          name: 'Egg',
          grams: 55,
          energyKcal: 80,
          proteinG: 7,
          fatG: 6,
          carbsG: 0.5,
        ),
      ],
      yieldGrams: 220,
      yieldPortions: 4,
    );

    final recipes = await store.watchRecipes().first;
    expect(recipes.length, 1);
    expect(recipes.first.id, recipeId);
    expect(recipes.first.title, 'Cottage cheese pancakes');
    expect(recipes.first.ingredients.length, 2);
    expect(recipes.first.yieldGrams, 220);
    expect(recipes.first.yieldPortions, 4);

    // Delete recipe
    await store.deleteRecipe(recipeId);
    final empty = await store.watchRecipes().first;
    expect(empty, isEmpty);

    await db.close();
    await directory.delete(recursive: true);
  });
}
