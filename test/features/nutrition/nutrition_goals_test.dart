import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/presentation/nutrition_goals_page.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';

import '../../support/test_helpers.dart';
import 'food_pages_test.dart' show field;

void main() {
  setUpAll(loadFormaTestFonts);

  testWidgets('NutritionGoalsPage saves target and rejects sub-1ml water', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    final db = AppDatabase(NativeDatabase.memory());
    final ids = SequenceIds();
    final clock = FixedClock();
    final profile = LocalProfile(id: localProfileId, displayName: 'Test');
    final diaryStore = NutritionDiaryStore(db, clock, ids);

    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await db.close();
      await tester.binding.setSurfaceSize(null);
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          nutritionDiaryStoreProvider.overrideWith((ref) async => diaryStore),
          workoutSetupProvider.overrideWith((ref) async => null),
          idGeneratorProvider.overrideWithValue(ids),
          clockProvider.overrideWithValue(clock),
          activeProfileProvider.overrideWith(() => FixtureProfile(profile)),
        ],
        child: MaterialApp(
          theme: FormaTheme.dark,
          home: const NutritionGoalsPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('Nutrition targets'), findsOneWidget);
    expect(find.text('2350'), findsNothing);
    expect((await diaryStore.loadDay('2026-11-01')).target, isNull);
    final labels = [
      'Calories, kcal',
      'Protein, g',
      'Fat, g',
      'Carbs, g',
      'Water, ml',
    ];
    final invalidValues = ['2100.5', '140.25', '62.5', '240', '0.4'];
    for (var i = 0; i < labels.length; i++) {
      final target = field(labels[i]);
      await tester.ensureVisible(target);
      await tester.enterText(target, invalidValues[i]);
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Save targets'));
    await tester.pumpAndSettle();
    expect(find.textContaining('water at least 1 ml'), findsOneWidget);
    expect((await diaryStore.loadDay('2026-11-01')).target, isNull);

    final waterField = field('Water, ml');
    await tester.ensureVisible(waterField);
    await tester.enterText(waterField, '2300');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save targets'));
    await drain(tester);

    final summary = await diaryStore.watchDay('2026-11-01').first;
    expect(summary.target?.energyKcal, 2100.5);
    expect(summary.target?.proteinG, 140.25);
    expect(summary.target?.fatG, 62.5);
    expect(summary.target?.carbsG, 240);
    expect(summary.target?.waterMl, 2300);

    await tester.pumpWidget(const SizedBox());
    await drain(tester);
  });
}

class FixtureProfile extends LocalProfileController {
  FixtureProfile(this.profile);
  final LocalProfile profile;
  @override
  Future<LocalProfile> build() async => profile;
}
