import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/design_system/design_system.dart';
import 'package:forma/features/assistant/application/assistant_provider.dart';
import 'package:forma/features/assistant/data/assistant_tools.dart';
import 'package:forma/features/assistant/domain/assistant.dart';
import 'package:forma/features/assistant/presentation/assistant_photo_review.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';

import '../../support/test_helpers.dart';

Future<void> _drain(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 50)),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await _drain(tester);
}

final banana = FoodProduct(
  id: 'banana',
  name: 'Fresh Banana',
  accountId: localProfileId,
  nutrientsPer100g: FoodNutrients(
    energyMkcal: 89000,
    proteinMg: 1100,
    fatMg: 300,
    carbsMg: 22800,
  ),
);

AgentItem photoItem() => AgentItem(
  role: 'tool',
  operationId: 'photo',
  result: {
    'status': 'awaiting_confirmation',
    'photo_food': {
      'date': '2026-11-14',
      'meal': 'snack',
      'items': [
        {'name': 'Fresh Banana', 'product_id': 'banana', 'grams': 180},
      ],
    },
    'card': {'title': 'Food from photo', 'rows': <dynamic>[]},
  },
);

class PhotoController extends AgentController {
  @override
  AgentState build() => AgentState(items: [photoItem()]);
}

void main() {
  setUpAll(loadFormaTestFonts);

  for (final dark in [true, false]) {
    testWidgets(
      'photo review catalog calculation, large text keyboard and replacement dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 740));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              agentControllerProvider.overrideWith(PhotoController.new),
              activeProfileProvider.overrideWith(_FixtureProfile.new),
              foodLibraryProvider.overrideWith(
                (ref) =>
                    Stream.value(FoodLibrary(products: [SavedFood(banana, 1)])),
              ),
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
              home: AssistantPhotoReview(item: photoItem()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final input = find.byType(TextField);
        await tester.scrollUntilVisible(
          input,
          240,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.enterText(input, '125');
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        await tester.pumpAndSettle();
        expect(find.text('111.3 kcal'), findsOneWidget);
        expect(find.text('Save to diary').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        tester.view.viewInsets = const FakeViewPadding(bottom: 220);
        await tester.pumpAndSettle();
        expect(find.text('Save to diary').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, 600));
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Replace product'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Replace product'));
        await tester.pumpAndSettle();
        expect(find.text('Choose product'), findsOneWidget);
        expect(
          tester
              .getSize(
                find.descendant(
                  of: find.byType(TextField),
                  matching: find.byType(SvgPicture),
                ),
              )
              .width,
          lessThanOrEqualTo(24),
        );
        await tester.enterText(find.byType(TextField), 'banana');
        await tester.pumpAndSettle();
        await tester.tap(find.text('Fresh Banana'));
        await tester.pumpAndSettle();
        expect(find.text('Review food'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('photo review rejects mass above 5000 g to match tool bounds', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agentControllerProvider.overrideWith(PhotoController.new),
          activeProfileProvider.overrideWith(_FixtureProfile.new),
          foodLibraryProvider.overrideWith(
            (ref) =>
                Stream.value(FoodLibrary(products: [SavedFood(banana, 1)])),
          ),
        ],
        child: MaterialApp(
          theme: FormaTheme.dark,
          home: AssistantPhotoReview(item: photoItem()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '5001');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save to diary'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.textContaining('5,000 g'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'web-sourced food saves in one tap and displays source and live totals immediately',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      final db = AppDatabase(NativeDatabase.memory()), ids = SequenceIds();
      final clock = FixedClock();
      final store = FoodStore(db, clock, ids, localProfileId);
      final nutrition = NutritionDiaryStore(db, clock, ids);
      final catalog = ExerciseCatalog.decode(
        File('assets/exercises/catalog.json').readAsStringSync(),
      );
      final workouts = WorkoutStore(db, clock, ids, catalog);
      final tools = AssistantTools(
        db: db,
        clock: clock,
        ids: ids,
        accountId: localProfileId,
        foods: store,
        nutrition: nutrition,
        workouts: workouts,
        zoneId: 'UTC',
        offsetMinutes: 0,
      );
      late AgentJson prepared;
      await tester.runAsync(() async {
        await db
            .into(db.localProfiles)
            .insert(
              LocalProfilesCompanion.insert(
                id: localProfileId,
                createdAt: clock.timestampUtc(),
                updatedAt: clock.timestampUtc(),
              ),
            );
        prepared = await tools.execute('web-op', 'preview_photo_food', {
          'date': '2026-11-14',
          'meal': 'snack',
          'source': 'web',
          'items': [
            {
              'name': 'Raspberry Protein Bar',
              'brand': 'Example Nutrition',
              'source_note': 'Open Food Facts',
              'product_id': null,
              'grams': 60,
              'per_100g': {
                'energy_kcal': 290,
                'protein_g': 33,
                'fat_g': 7.1,
                'carbs_g': 5.8,
              },
            },
          ],
        });
      });
      final webItem = AgentItem(
        role: 'tool',
        operationId: 'web-op',
        result: prepared,
      );
      final controller = _ToolsController(webItem, tools);

      addTearDown(() async {
        await db.close();
        await tester.binding.setSurfaceSize(null);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agentControllerProvider.overrideWith(() => controller),
            assistantToolsProvider.overrideWith((ref) async => tools),
            idGeneratorProvider.overrideWithValue(ids),
            foodStoreProvider.overrideWith((ref) async => store),
            activeProfileProvider.overrideWith(_FixtureProfile.new),
          ],
          child: MaterialApp(
            theme: FormaTheme.dark,
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: FormaButton(
                    label: 'Open review',
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => AssistantPhotoReview(item: webItem),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await _drain(tester);
      await _tap(tester, find.text('Open review'));

      expect(find.text('Source: Open Food Facts'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('174 kcal'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('174 kcal'), findsOneWidget);
      expect(find.text('19.8 g'), findsOneWidget);
      expect(find.text('4.3 g'), findsOneWidget);
      expect(find.text('3.5 g'), findsOneWidget);

      await _tap(tester, find.text('Save to diary'));

      expect(find.text('Open review'), findsOneWidget);
      final products = (await store.watch().first).products;
      expect(products, hasLength(1));
      expect(products.single.product.name, 'Raspberry Protein Bar');
      expect(products.single.product.brand, 'Example Nutrition');
      expect(products.single.product.nutrientsEstimated, isFalse);
      final entries = await db.select(db.nutritionDiaryEntries).get();
      expect(entries, hasLength(1));
      expect(entries.single.grams, 60);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle();
    },
  );
}

class _FixtureProfile extends LocalProfileController {
  @override
  Future<LocalProfile> build() async => const LocalProfile(id: localProfileId);
}

class _ToolsController extends AgentController {
  _ToolsController(this.item, this.tools);
  final AgentItem item;
  final AssistantTools tools;

  @override
  AgentState build() => AgentState(items: [item]);

  @override
  Future<void> updatePhoto(String id, AgentJson args) async {
    final res = await tools.updatePhoto(id, args);
    state = AgentState(
      items: [AgentItem(role: 'tool', operationId: id, result: res)],
    );
  }

  @override
  Future<void> confirm(String id, bool accept) async {
    final res = await tools.confirm(id, accept: accept);
    state = AgentState(
      items: [AgentItem(role: 'tool', operationId: id, result: res)],
    );
  }

  @override
  Future<void> confirmPhotoWithNewProducts({
    required String operationId,
    required AgentJson draft,
    required List<FoodProduct> newProducts,
    required Map<int, String> itemProductIds,
    Uint8List? photoBytes,
  }) async {
    final res = await tools.confirmPhotoWithNewProducts(
      operationId: operationId,
      draft: draft,
      newProducts: newProducts,
      itemProductIds: itemProductIds,
      photoBytes: photoBytes,
    );
    state = AgentState(
      items: [AgentItem(role: 'tool', operationId: operationId, result: res)],
    );
  }
}
