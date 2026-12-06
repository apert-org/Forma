import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/app/router/app_router.dart';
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
import 'package:forma/features/nutrition/presentation/food_pages.dart';
import 'package:forma/features/nutrition/presentation/nutrition_page.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;
import 'food_pages_test.dart' show drain, tap, enter, field;

final photo = AgentPhoto(
  File('assets/exercises/front-raise.png').readAsBytesSync(),
  'image/png',
);

class _GrantedConsent extends AiConsentController {
  @override
  Future<bool> build() async => true;
}

class CameraFixture extends FoodPhotoInput {
  int calls = 0;
  @override
  Future<AgentPhoto?> pick({required bool camera}) async {
    expect(camera, isTrue);
    calls++;
    return photo;
  }
}

class _FixtureProfile extends LocalProfileController {
  @override
  Future<LocalProfile> build() async => const LocalProfile(id: localProfileId);
}

class EstimatorFixture extends FoodPhotoEstimator {
  EstimatorFixture(super.ref);
  @override
  Future<FoodPhotoEstimate> estimate(AgentPhoto input) async =>
      FoodPhotoEstimate(
        name: 'Photo omelet',
        nutrients: FoodNutrients(
          energyMkcal: 180000,
          proteinMg: 12000,
          fatMg: 0,
        ),
      );
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });
  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'photo shortcut, editable estimate, local image and diary save dark=$dark scale=$scale',
        (tester) async {
          await tester.binding.setSurfaceSize(
            Size(scale == 1 ? 390 : 320, 844),
          );
          final db = AppDatabase(NativeDatabase.memory());
          final clock = FixedClock(), ids = SequenceIds();
          final foods = FoodStore(db, clock, ids, localProfileId);
          final nutrition = NutritionDiaryStore(db, clock, ids);
          final camera = CameraFixture();
          final container = ProviderContainer(
            overrides: [
              activeProfileProvider.overrideWith(_FixtureProfile.new),
              aiConsentProvider.overrideWith(_GrantedConsent.new),
              foodStoreProvider.overrideWith((ref) async => foods),
              nutritionDiaryStoreProvider.overrideWith(
                (ref) async => nutrition,
              ),
              foodPhotoInputProvider.overrideWithValue(camera),
              foodPhotoEstimatorProvider.overrideWith(
                (ref) => EstimatorFixture(ref),
              ),
              deviceZoneProvider.overrideWithValue(() async => 'UTC'),
              idGeneratorProvider.overrideWithValue(ids),
              clockProvider.overrideWithValue(clock),
            ],
          );
          final target = DateTime(2026, 10, 28);
          container.read(selectedNutritionDateProvider.notifier).set(target);
          final router = createAppRouter(initialLocation: '/nutrition');
          addTearDown(() async {
            await tester.pumpWidget(const SizedBox());
            await tester.pump();
            router.dispose();
            container.dispose();
            await db.close();
            await tester.binding.setSurfaceSize(null);
          });
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                routerConfig: router,
                theme: dark ? FormaTheme.dark : FormaTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
              ),
            ),
          );
          await drain(tester);
          await tap(tester, find.byTooltip('Add food from photo'));
          expect(camera.calls, 1);
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile(
              'goldens/photo_editor_${dark ? 'dark' : 'light'}_$scale.png',
            ),
          );
          await tester.scrollUntilVisible(
            field('Name'),
            250,
            scrollable: find
                .descendant(
                  of: find.byType(ListView).last,
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          expect(find.text('Photo omelet'), findsOneWidget);
          await enter(tester, 'Name', 'My omelet');
          await enter(tester, 'Calories, kcal', '175');
          await tap(tester, find.text('Save food'));
          expect(find.text('Food & portion'), findsOneWidget);
          final product = (await foods.watch().first).products.single.product;
          expect(product.name, 'My omelet');
          expect(product.nutrientsPer100g.energyMkcal, 175000);
          expect(product.nutrientsPer100g.carbsMg, isNull);
          expect(await foods.loadPhoto(product.id), photo.bytes);
          expect((await nutrition.loadDay('2026-10-28')).entries, isEmpty);
          final addLabel = MealType.forHour(clock.nowUtc().toLocal().hour)
              .addLabel;
          await tap(tester, find.text(addLabel));
          final day = await nutrition.loadDay('2026-10-28');
          expect(day.entries.single.energyKcal, 175);
          expect(day.entries.single.fatG, 0);
          expect(day.entries.single.carbsG, isNull);
          expect(find.byTooltip('Add food from photo'), findsOneWidget);
          // Reproduce the original bug: navigating back from a saved portion
          // must release the header lock and allow another complete photo flow.
          final shortcut = find.byTooltip('Add food from photo');
          await tester.ensureVisible(shortcut);
          await tester.pumpAndSettle();
          await tap(tester, shortcut);
          expect(camera.calls, 2);
          expect(find.text('New food'), findsOneWidget);
          await enter(tester, 'Name', 'Second omelet');
          await tap(tester, find.text('Save food'));
          await tap(tester, find.text(addLabel));
          expect((await nutrition.loadDay('2026-10-28')).entries.length, 2);
          await tester.ensureVisible(shortcut);
          await tester.pumpAndSettle();
          await tap(tester, shortcut);
          expect(camera.calls, 3);
          await tap(tester, find.byTooltip('Back').last);
          await tap(tester, find.text('Discard changes'));
          expect((await nutrition.loadDay('2026-10-28')).entries.length, 2);
          expect((await foods.watch().first).products.length, 2);
          await tester.scrollUntilVisible(
            find.text('My foods'),
            250,
            scrollable: find
                .descendant(
                  of: find.byType(NutritionPage),
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w is Scrollable &&
                        w.axisDirection == AxisDirection.down,
                  ),
                )
                .first,
          );
          await tester.pumpAndSettle();
          await tap(tester, find.text('My foods'));
          expect(find.byType(FoodLibraryPage), findsOneWidget);
          expect(
            find.descendant(
              of: find.byType(FoodLibraryPage),
              matching: find.text('My omelet'),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
