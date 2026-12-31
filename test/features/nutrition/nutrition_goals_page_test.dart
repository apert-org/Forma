import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/nutrition/presentation/nutrition_goals_page.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';

import '../../support/test_helpers.dart';

void main() {
  for (final dark in [true, false]) {
    testWidgets(
      'loads persisted target without opening diary, saves and restarts dark=$dark',
      (tester) async {
        final dir = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('forma-nutrition-goals-'),
        ))!;
        final file = File('${dir.path}/data.sqlite');
        var db = AppDatabase(NativeDatabase(file));
        final ids = SequenceIds();
        final clock = FixedClock(DateTime.utc(2026, 11, 3, 12));
        var store = NutritionDiaryStore(db, clock, ids);
        await tester.runAsync(() async {
          await store.saveTarget(
            const DiaryNutritionTarget(
              id: 'old',
              energyKcal: 1700,
              proteinG: 90,
              fatG: 50,
              carbsG: 180,
              waterMl: 2200,
              source: 'manual',
            ),
            effectiveFrom: '2026-11-02',
          );
          await store.saveTarget(
            const DiaryNutritionTarget(
              id: 'current',
              energyKcal: 2875,
              proteinG: 175,
              fatG: 80,
              carbsG: 350,
              waterMl: 2500,
              source: 'manual',
            ),
            effectiveFrom: '2026-11-03',
          );
        });
        Future<void> show() async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                databaseProvider.overrideWithValue(db),
                clockProvider.overrideWithValue(clock),
                idGeneratorProvider.overrideWithValue(ids),
                workoutSetupProvider.overrideWith((ref) async => null),
                nutritionDiaryStoreProvider.overrideWith((ref) async => store),
              ],
              child: MaterialApp(
                theme: dark ? FormaTheme.dark : FormaTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: const TextScaler.linear(2),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: const NutritionGoalsPage(),
              ),
            ),
          );
          await tester.runAsync(
            () async => Future<void>.delayed(const Duration(milliseconds: 50)),
          );
          await tester.pumpAndSettle();
        }

        await tester.binding.setSurfaceSize(const Size(320, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await show();
        expect(find.text('2875'), findsOneWidget);
        final plus = find.byWidgetPredicate(
          (w) => w is IconButton && w.tooltip == 'Increase Protein, g',
        );
        await tester.ensureVisible(plus);
        await tester.pumpAndSettle();
        await tester.ensureVisible(plus);
        await tester.pumpAndSettle();
        await tester.tap(plus);
        await tester.pump();
        final save = find.text('Save targets');
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        await tester.ensureVisible(save);
        await tester.pumpAndSettle();
        await tester.tap(save);
        await tester.runAsync(
          () async => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() async {
          expect((await store.loadDay('2026-11-03')).target!.proteinG, 180);
          expect((await store.loadDay('2026-11-02')).target!.proteinG, 90);
        });
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(db.close);
        db = AppDatabase(NativeDatabase(file));
        store = NutritionDiaryStore(db, clock, ids);
        await show();
        await tester.ensureVisible(find.text('Protein, g'));
        expect(find.text('180'), findsOneWidget);
        expect(find.text('2875'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await tester.runAsync(db.close);
        await tester.runAsync(() => dir.delete(recursive: true));
      },
    );
  }
}
