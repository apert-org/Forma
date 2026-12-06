import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/food_provider.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/presentation/food_edit_sheet.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;

Future<void> drain(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pumpAndSettle();
  }
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.last);
  await tester.pumpAndSettle();
  await tester.tap(finder.last);
  await drain(tester);
}

void main() {
  setUpAll(() async {
    final loader = FontLoader('Onest')
      ..addFont(rootBundle.load('assets/fonts/Onest.ttf'));
    await loader.load();
  });

  for (final dark in [true, false]) {
    testWidgets('NutritionPage full scenario: dark=$dark', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      final db = AppDatabase(NativeDatabase.memory());
      final ids = SequenceIds();
      final clock = FixedClock();
      final owner = LocalProfile(id: localProfileId, displayName: 'Test');
      await db
          .into(db.localProfiles)
          .insert(
            LocalProfilesCompanion.insert(
              id: owner.id,
              displayName: Value(owner.displayName),
              createdAt: clock.nowUtc().toIso8601String(),
              updatedAt: clock.nowUtc().toIso8601String(),
            ),
          );
      final foodStore = FoodStore(db, clock, ids, owner.id);
      final diaryStore = NutritionDiaryStore(db, clock, ids);

      // Preload a product in the library
      await foodStore.save(
        FoodProduct(
          id: 'food-cottage',
          accountId: owner.id,
          name: 'Cottage cheese 5%',
          nutrientsPer100g: FoodNutrients(
            energyMkcal: 121000,
            proteinMg: 16000,
            fatMg: 5000,
            carbsMg: 3000,
          ),
          portions: [
            FoodPortion(id: 'portion-pack', name: 'Pack', massMg: 200000),
          ],
        ),
        expectedRevision: 0,
      );

      final router = createAppRouter(initialLocation: '/nutrition');
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        router.dispose();
        await db.close();
        await tester.binding.setSurfaceSize(null);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            deviceZoneProvider.overrideWithValue(() async => 'UTC'),
            foodStoreProvider.overrideWith((ref) async => foodStore),
            nutritionDiaryStoreProvider.overrideWith((ref) async => diaryStore),
            idGeneratorProvider.overrideWithValue(ids),
            clockProvider.overrideWithValue(clock),
            activeProfileProvider.overrideWith(() => FixtureProfile(owner)),
          ],
          child: MaterialApp.router(
            debugShowCheckedModeBanner: false,
            routerConfig: router,
            theme: dark ? FormaTheme.dark : FormaTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
          ),
        ),
      );

      await drain(tester);

      // 1. Verify Head row and Week strip
      expect(
        find.byKey(const ValueKey('section-title-Nutrition')),
        findsOneWidget,
      );
      expect(find.text('Mon'), findsOneWidget);
      expect(find.text('Tue'), findsOneWidget);
      expect(find.text('Wed'), findsOneWidget);
      expect(find.text('Thu'), findsOneWidget);
      expect(find.text('Fri'), findsOneWidget);
      expect(find.text('Sat'), findsOneWidget);
      expect(find.text('Sun'), findsOneWidget);

      // 2. Verify Day Totals and 4 meals
      expect(find.text('eaten'), findsOneWidget);
      expect(find.text('Protein'), findsOneWidget);
      expect(find.text('Fat'), findsOneWidget);
      expect(find.text('Carbs'), findsOneWidget);
      expect(find.text('Breakfast'), findsOneWidget);
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Dinner'), findsOneWidget);
      expect(find.text('Snack'), findsOneWidget);
      expect(find.text('Water'), findsOneWidget);

      // 3. Add water via + button
      final waterBtn = find.byTooltip('Add 250 ml water');
      await tap(tester, waterBtn);
      expect(find.textContaining('250 ml'), findsOneWidget);

      final calendarDate = ProviderScope.containerOf(
        tester.element(find.byType(MaterialApp)),
      ).read(selectedNutritionDateProvider);
      final calendarDayKey = ValueKey(
        'day-cell-${calendarDate.year}-${calendarDate.month.toString().padLeft(2, '0')}-${calendarDate.day.toString().padLeft(2, '0')}',
      );

      // 4. Tap "+ Add" in Lunch
      final addMealButtons = find.text('Add');
      expect(addMealButtons, findsNWidgets(4));
      await tap(tester, addMealButtons.at(1)); // Lunch

      // 5. FoodLibraryPage: select 'Cottage cheese 5%'
      expect(find.text('Foods'), findsOneWidget);
      expect(find.text('Cottage cheese 5%'), findsOneWidget);
      await tap(tester, find.text('Cottage cheese 5%'));

      // 6. FoodPortionAddPage: verify details, change portion via 1-tap chip and add
      expect(find.text('Food & portion'), findsOneWidget);
      expect(find.text('Cottage cheese 5%'), findsWidgets);
      expect(find.text('Pack (200 g)'), findsOneWidget);
      await tap(tester, find.text('Pack (200 g)'));
      expect(find.text('200 g'), findsOneWidget);
      expect(find.text('242'), findsOneWidget); // 121 * 2

      await tap(tester, find.text('Add to lunch'));

      // 7. Verified back on NutritionPage with updated food and calories in lunch
      expect(find.text('Lunch'), findsOneWidget);
      expect(find.text('Cottage cheese 5%'), findsOneWidget);
      expect(find.text('242 kcal'), findsWidgets); // lunch header & row

      tester
          .state<ScrollableState>(
            find
                .descendant(
                  of: find.byKey(const PageStorageKey('Nutrition')),
                  matching: find.byType(Scrollable),
                )
                .first,
          )
          .position
          .jumpTo(0);
      await drain(tester);
      expect(find.byKey(calendarDayKey), findsOneWidget);

      // 8. Open FoodEditSheet by tapping on 'Cottage cheese 5%' row
      await tap(tester, find.text('Cottage cheese 5%'));
      expect(find.text('Save changes'), findsOneWidget);
      expect(find.text('Delete entry'), findsOneWidget);
      expect(
        Navigator.of(tester.element(find.byType(FoodEditSheet))),
        tester.state<NavigatorState>(find.byType(Navigator).first),
      );
      expect(find.text('Save changes').hitTestable(), findsOneWidget);

      // Change grams +10 in edit sheet
      await tap(tester, find.byTooltip('Increase Portion weight, g'));
      expect(find.text('210'), findsOneWidget);
      await tap(tester, find.text('Save changes'));

      expect(find.text('210 g'), findsOneWidget);
      expect(find.text('P 33.6'), findsOneWidget);
      expect(find.text('F 10.5'), findsOneWidget);
      expect(find.text('C 6.3'), findsOneWidget);

      // Move entry to Dinner via FoodEditSheet segment bar
      await tap(tester, find.text('Cottage cheese 5%'));
      await tap(
        tester,
        find.descendant(
          of: find.byType(FoodEditSheet),
          matching: find.text('Dinner'),
        ),
      );
      await tap(tester, find.text('Save changes'));
      expect(find.text('210 g'), findsOneWidget);

      // 9. Delete entry
      await tap(tester, find.text('Cottage cheese 5%'));
      await tap(tester, find.text('Delete entry'));
      await tap(tester, find.text('Delete'));
      expect(find.text('Cottage cheese 5%'), findsNothing);

      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await drain(tester);
    });
  }
}

class FixtureProfile extends LocalProfileController {
  FixtureProfile(this.profile);
  final LocalProfile profile;
  @override
  Future<LocalProfile> build() async => profile;
}
