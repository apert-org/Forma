import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/food_store.dart';

import '../../support/test_helpers.dart';

Finder field(String label) {
  final textField = find.byWidgetPredicate(
    (w) => w is TextField && w.decoration?.labelText == label,
  );
  if (textField.evaluate().isNotEmpty) return textField;
  return find.descendant(
    of: find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
    ),
    matching: find.byType(TextField),
  );
}

Future<void> enter(WidgetTester tester, String label, String value) async {
  final target = field(label).last;
  await tester.ensureVisible(target);
  await tester.enterText(target, value);
  tester.testTextInput.hide();
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(finder.last);
  await tester.tap(finder.last);
  await drain(tester);
}

void main() {
  setUpAll(loadFormaTestFonts);

  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'personal food flow, unknowns, mass, favorite and draft: dark=$dark scale=$scale',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(390, 844));
          final db = AppDatabase(NativeDatabase.memory());
          final ids = SequenceIds();
          final clock = FixedClock();
          final store = FoodStore(db, clock, ids);
          final router = createAppRouter(
            initialLocation: '/nutrition/products',
          );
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
                foodStoreProvider.overrideWith((ref) async => store),
                idGeneratorProvider.overrideWithValue(ids),
              ],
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
          expect(find.text('Save your first food.'), findsOneWidget);
          await tap(tester, find.text('New food'));
          await enter(tester, 'Name', 'Test food');
          await enter(tester, 'Calories, kcal', '121');
          await enter(tester, 'Fat, g', '0');
          await tap(tester, find.text('Add portion'));
          await enter(tester, 'Portion name', 'Cup');
          await tap(tester, find.text('Save food'));
          expect(
            find.text(
              'Enter a name and a weight greater than zero for each portion',
            ),
            findsOneWidget,
          );
          await enter(tester, 'Portion weight, g', '180.5');
          await tap(tester, find.text('Save food'));
          expect(find.text('Test food'), findsOneWidget);
          final food = (await store.watch().first).products.single;
          expect(food.product.nutrientsPer100g.proteinMg, isNull);
          expect(food.product.nutrientsPer100g.fatMg, 0);
          await tap(tester, find.byTooltip('Add to favorites: Test food'));
          expect((await store.watch().first).favorites, {food.product.id});
          await enter(tester, 'Search by name or brand', 'does not exist');
          expect(find.text('Nothing found.'), findsOneWidget);
          await enter(tester, 'Search by name or brand', '');
          await tap(tester, find.text('Test food'));
          await enter(tester, 'Weight, g', '12.5');
          expect(find.text('12.5 g'), findsOneWidget);
          expect(find.text('15.1 kcal'), findsOneWidget);
          expect(find.text('Portion macros are incomplete'), findsOneWidget);
          await tap(tester, find.text('In grams'));
          await tap(tester, find.text('Cup').last);
          await enter(tester, 'Servings', '1.5');
          expect(find.text('270.75 g'), findsOneWidget);
          expect(find.text('327.6 kcal'), findsOneWidget);
          await tap(tester, find.text('Edit food'));
          await enter(tester, 'Name', 'Unsaved food');
          await tap(tester, find.byTooltip('Back'));
          expect(find.text('Discard changes?'), findsOneWidget);
          await tap(tester, find.text('Discard changes'));
          expect(
            (await store.watch().first).products.single.product.name,
            'Test food',
          );
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
          await tester.pumpAndSettle();
        },
      );
    }
  }
}
