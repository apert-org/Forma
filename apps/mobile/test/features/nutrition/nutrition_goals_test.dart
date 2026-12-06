import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/presentation/nutrition_goals_page.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;

Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Onest')
      ..addFont(rootBundle.load('assets/fonts/Onest.ttf'));
    await loader.load();
  });

  testWidgets('NutritionGoalsPage saves target and updates summary', (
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
    final values = ['2100.5', '140.25', '62.5', '240', '2300'];
    for (var i = 0; i < labels.length; i++) {
      final field = find.byWidgetPredicate(
        (w) => w is TextField && w.decoration?.semanticCounterText == labels[i],
      );
      await tester.ensureVisible(field);
      await tester.enterText(field, values[i]);
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Save targets'));
    await drain(tester);

    // Verify stored target
    final summary = await diaryStore.watchDay('2026-11-01').first;
    expect(summary.target?.energyKcal, 2100.5);
    expect(summary.target?.proteinG, 140.25);
    expect(summary.target?.fatG, 62.5);
    expect(summary.target?.carbsG, 240);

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
