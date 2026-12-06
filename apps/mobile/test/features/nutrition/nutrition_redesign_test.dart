import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/assistant/application/ai_settings_provider.dart';
import 'package:forma/features/assistant/data/food_photo_input.dart';
import 'package:forma/features/assistant/domain/assistant.dart';
import 'package:forma/features/nutrition/application/food_photo_estimator.dart';
import 'package:forma/features/nutrition/application/food_provider.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/food_photo_estimate.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/nutrition/presentation/food_editor.dart';
import 'package:forma/features/nutrition/presentation/food_photo_page.dart';
import 'package:forma/features/nutrition/presentation/nutrition_goals_page.dart';
import 'package:forma/features/nutrition/presentation/nutrition_widgets.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;
import 'food_photo_flow_test.dart' show CameraFixture;

class _FixtureProfile extends LocalProfileController {
  @override
  Future<LocalProfile> build() async => const LocalProfile(id: localProfileId);
}

class _GrantedConsent extends AiConsentController {
  @override
  Future<bool> build() async => true;
}

class _BrandEstimator extends FoodPhotoEstimator {
  _BrandEstimator(super.ref);
  @override
  Future<FoodPhotoEstimate> estimate(AgentPhoto photo) async =>
      FoodPhotoEstimate(
        name: 'Greek yogurt',
        brand: 'Fage',
        nutrients: FoodNutrients(
          energyMkcal: 67000,
          proteinMg: 8000,
          fatMg: 2000,
          carbsMg: 4200,
        ),
      );
}

class _NotConfiguredEstimator extends FoodPhotoEstimator {
  _NotConfiguredEstimator(super.ref);
  @override
  Future<FoodPhotoEstimate> estimate(AgentPhoto photo) =>
      Future.error(const AgentFailure('not_configured'));
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });

  testWidgets(
    'NutritionSummary shows overflow when complete and hides remaining when incomplete',
    (tester) async {
      const target = DiaryNutritionTarget(
        id: 't1',
        energyKcal: 2000,
        proteinG: 150,
        fatG: 70,
        carbsG: 200,
        waterMl: 2500,
        source: 'manual',
      );
      final overSummary = DayNutritionSummary(
        date: '2026-11-01',
        target: target,
        entries: const [
          DiaryFoodEntry(
            id: 'e1',
            diaryDate: '2026-11-01',
            zoneId: 'UTC',
            offsetMinutes: 0,
            meal: MealType.lunch,
            name: 'Dinner',
            grams: 500,
            energyKcal: 2150,
            proteinG: 140,
            fatG: 80,
            carbsG: 210,
            createdAt: '2026-11-01T12:00:00Z',
            updatedAt: '2026-11-01T12:00:00Z',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.dark,
          home: Scaffold(
            body: NutritionSummary(summary: overSummary, compact: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Over by +150 kcal'), findsOneWidget);

      final incompleteSummary = DayNutritionSummary(
        date: '2026-11-01',
        target: target,
        entries: const [
          DiaryFoodEntry(
            id: 'e2',
            diaryDate: '2026-11-01',
            zoneId: 'UTC',
            offsetMinutes: 0,
            meal: MealType.breakfast,
            name: 'No kcal',
            grams: 100,
            createdAt: '2026-11-01T09:00:00Z',
            updatedAt: '2026-11-01T09:00:00Z',
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.dark,
          home: Scaffold(
            body: NutritionSummary(summary: incompleteSummary, compact: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('left'), findsNothing);
      expect(find.text('Macros are incomplete'), findsOneWidget);
    },
  );

  testWidgets(
    'FoodEditorPage exits cleanly untouched and preserves brand on photo estimate',
    (tester) async {
      final db = AppDatabase(NativeDatabase.memory());
      final clock = FixedClock(), ids = SequenceIds();
      final foods = FoodStore(db, clock, ids, localProfileId);
      final container = ProviderContainer(
        overrides: [
          activeProfileProvider.overrideWith(_FixtureProfile.new),
          aiConsentProvider.overrideWith(_GrantedConsent.new),
          foodStoreProvider.overrideWith((ref) async => foods),
          foodPhotoInputProvider.overrideWithValue(CameraFixture()),
          foodPhotoEstimatorProvider.overrideWith(
            (ref) => _BrandEstimator(ref),
          ),
          idGeneratorProvider.overrideWithValue(ids),
        ],
      );
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        container.dispose();
        await tester.runAsync(db.close);
      });

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: FormaTheme.dark,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(builder: (_) => const FoodEditorPage()),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Untouched Back skips exit confirmation
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsNothing);
      expect(find.text('Open'), findsOneWidget);

      // Photo estimate preserves brand
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Fill from photo with AI'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Take photo'));
      await tester.pumpAndSettle();
      expect(find.text('Greek yogurt'), findsOneWidget);
      expect(find.text('Fage'), findsOneWidget);
    },
  );

  testWidgets('FoodPhotoPage offers AI settings when AI is not configured', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final clock = FixedClock(), ids = SequenceIds();
    final foods = FoodStore(db, clock, ids, localProfileId);
    final container = ProviderContainer(
      overrides: [
        activeProfileProvider.overrideWith(_FixtureProfile.new),
        aiConsentProvider.overrideWith(_GrantedConsent.new),
        foodStoreProvider.overrideWith((ref) async => foods),
        foodPhotoInputProvider.overrideWithValue(CameraFixture()),
        foodPhotoEstimatorProvider.overrideWith(
          (ref) => _NotConfiguredEstimator(ref),
        ),
      ],
    );
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      container.dispose();
      await tester.runAsync(db.close);
    });

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: FormaTheme.dark,
          home: const FoodPhotoPage(recognize: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('food-photo-open-ai-settings-btn')),
      findsOneWidget,
    );
    expect(find.text('Open AI settings'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    expect(find.text('Fill in manually'), findsOneWidget);
  });

  testWidgets('NutritionGoalsPage ratio presets populate coherent macros', (
    tester,
  ) async {
    final db = AppDatabase(NativeDatabase.memory());
    final ids = SequenceIds(), clock = FixedClock();
    final store = NutritionDiaryStore(db, clock, ids);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.runAsync(db.close);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nutritionDiaryStoreProvider.overrideWith((ref) async => store),
          idGeneratorProvider.overrideWithValue(ids),
          clockProvider.overrideWithValue(clock),
        ],
        child: MaterialApp(
          theme: FormaTheme.dark,
          home: const NutritionGoalsPage(),
        ),
      ),
    );
    await tester.runAsync(
      () async => Future<void>.delayed(const Duration(milliseconds: 30)),
    );
    await tester.pumpAndSettle();

    final kcalField = find.byWidgetPredicate(
      (w) =>
          w is TextField &&
          w.decoration?.semanticCounterText == 'Calories, kcal',
    );
    await tester.enterText(kcalField, '2000');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();

    final chip = find.text('Balanced\n30/30/40');
    await tester.scrollUntilVisible(
      chip,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();

    // 2000 * 0.30 / 4 = 150 protein, 2000 * 0.30 / 9 = 67 fat, 2000 * 0.40 / 4 = 200 carbs
    expect(find.text('150'), findsOneWidget);
    expect(find.text('67'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
  });
}
