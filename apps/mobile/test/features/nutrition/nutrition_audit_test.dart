import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/nutrition/presentation/nutrition_widgets.dart';
import 'package:forma/features/nutrition/presentation/water_sheet.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;
import 'nutrition_page_test.dart' show drain, tap;

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });
  for (final dark in [true, false]) {
    testWidgets(
      'nutrition summary is compact at normal font and readable at 200 percent dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(393, 852));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        for (final scale in [1.0, 2.0]) {
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    NutritionSummary(
                      key: const ValueKey('compact-summary'),
                      summary: DayNutritionSummary(date: '2026-11-14'),
                      compact: true,
                    ),
                  ],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (scale == 1) {
            expect(
              tester
                  .getSize(find.byKey(const ValueKey('compact-summary')))
                  .height,
              lessThanOrEqualTo(220),
            );
          }
          for (final label in ['Protein', 'Fat', 'Carbs', 'No target set']) {
            expect(find.text(label), findsOneWidget);
          }
          expect(tester.takeException(), isNull);
        }
      },
    );
  }
  for (final dark in [true, false]) {
    testWidgets(
      'unknown nutrition and exact water history at 320 / 200% dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 844));
        final db = AppDatabase(NativeDatabase.memory());
        final clock = FixedClock();
        final store = NutritionDiaryStore(db, clock, SequenceIds());
        await store.addWater(
          diaryDate: '2026-11-01',
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
          volumeMl: 250,
        );
        addTearDown(() async {
          await tester.pumpWidget(const SizedBox());
          await tester.pump();
          await tester.runAsync(db.close);
          await tester.binding.setSurfaceSize(null);
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nutritionDiaryStoreProvider.overrideWith((ref) async => store),
              clockProvider.overrideWithValue(clock),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  textScaler: const TextScaler.linear(2),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) => SingleChildScrollView(
                    child: Column(
                      children: [
                        NutritionSummary(
                          summary: DayNutritionSummary(
                            date: '2026-11-01',
                            entries: const [],
                            waterMl: 0,
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              showWaterSheet(context, '2026-11-01'),
                          child: const Text('Water history'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await drain(tester);
        expect(find.text('No target set'), findsOneWidget);
        expect(find.text('0'), findsNothing);
        await tap(tester, find.text('Water history'));
        await tap(tester, find.text('250 ml'));
        final input = find.byWidgetPredicate(
          (w) =>
              w is TextField &&
              w.decoration?.semanticCounterText == 'Volume, ml',
        );
        await tester.ensureVisible(input);
        await tester.enterText(input, '375');
        tester.testTextInput.hide();
        await tester.pumpAndSettle();
        await tap(tester, find.text('Save volume'));
        expect((await store.loadDay('2026-11-01')).waterMl, 375);
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            'goldens/water_${dark ? 'dark' : 'light'}_large.png',
          ),
        );
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        await drain(tester);
      },
    );
  }
}
