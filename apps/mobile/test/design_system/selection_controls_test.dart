import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/components.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/presentation/food_controls.dart';
import 'package:forma/features/nutrition/presentation/food_edit_sheet.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });
  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets('selection controls dark=$dark scale=$scale', (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 850));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final semantics = tester.ensureSemantics();

        var filter = 'all';
        var grams = 200.5;
        await tester.pumpWidget(
          MaterialApp(
            theme: dark ? FormaTheme.dark : FormaTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(scale),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, update) => ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    FormaSegmentBar<String>(
                      items: const {
                        'all': 'All',
                        'favorites': 'Favorites',
                        'my': 'Mine',
                      },
                      selected: filter,
                      onSelected: (value) => update(() => filter = value),
                    ),
                    const SizedBox(height: 14),
                    FormaSegmentBar<int>(
                      items: const {
                        0: 'Breakfast',
                        1: 'Lunch',
                        2: 'Dinner',
                        3: 'Snack',
                      },
                      selected: 0,
                      onSelected: (_) {},
                    ),
                    const SizedBox(height: 14),
                    FoodPortionField(
                      grams: grams,
                      onChanged: (value) => update(() => grams = value),
                    ),
                    const SizedBox(height: 14),
                    const FormaField(label: 'Display name'),
                    const SizedBox(height: 14),
                    FormaButton(label: 'Continue', onPressed: () {}),
                    const SizedBox(height: 14),
                    FormaButton(
                      label: 'Cancel',
                      secondary: true,
                      onPressed: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('Favorites'));
        await tester.pumpAndSettle();
        expect(filter, 'favorites');
        expect(
          tester
              .getSemantics(find.text('Favorites'))
              .flagsCollection
              .isSelected
              .toBoolOrNull(),
          isTrue,
        );
        await expectLater(
          find.byType(Scaffold),
          matchesGoldenFile(
            'goldens/selection_${dark ? 'dark' : 'light'}_$scale.png',
          ),
        );
        await tester.tap(find.byTooltip('Increase Portion weight, g'));
        await tester.pumpAndSettle();
        expect(grams, 210.5);
        final input = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.semanticCounterText == 'Portion weight, g',
        );
        expect(tester.widget<TextField>(input).controller!.text, '210.5');
        await tester.enterText(input, '0');
        await tester.pumpAndSettle();
        expect(find.text('Enter a weight from 1 to 5,000 g'), findsOneWidget);
        expect(grams, 210.5);
        await tester.enterText(input, '125.5');
        await tester.pumpAndSettle();
        expect(grams, 125.5);
        expect(tester.takeException(), isNull);
        semantics.dispose();
      });
    }
  }
  for (final dark in [true, false]) {
    testWidgets('portion sheet scrolls with large text dark=$dark', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      double? saved;
      await tester.pumpWidget(
        MaterialApp(
          theme: dark ? FormaTheme.dark : FormaTheme.light,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => FoodEditSheet.show(
                  context,
                  entry: const DiaryFoodEntry(
                    id: 'entry',
                    diaryDate: '2026-11-06',
                    zoneId: 'UTC',
                    offsetMinutes: 0,
                    meal: MealType.lunch,
                    name: 'Cottage cheese',
                    grams: 200.5,
                    createdAt: '2026-11-06T12:00:00Z',
                    updatedAt: '2026-11-06T12:00:00Z',
                    localRevision: 1,
                  ),
                  onSave: (value, _) async {
                    saved = value;
                  },
                  onDelete: () async {},
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<BottomSheet>(find.byType(BottomSheet)).showDragHandle,
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byTooltip('Increase Portion weight, g'));
      await tester.tap(find.byTooltip('Increase Portion weight, g'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Save changes'));
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(saved, 210.5);
      expect(find.byType(FoodEditSheet), findsNothing);
      expect(tester.takeException(), isNull);
    });
  }
}
