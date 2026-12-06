import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/design_system/scroll_behavior.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/progress/presentation/monthly_metric_sheet.dart';
import 'package:forma/features/progress/presentation/progress_page.dart';
import 'package:forma/features/progress/presentation/progress_widgets.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });
  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        'paired metrics open accessible monthly sheets dark=$dark scale=$scale',
        (tester) async {
          await tester.binding.setSurfaceSize(
            Size(scale == 1 ? 384 : 320, 844),
          );
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final semantics = tester.ensureSemantics();
          final points = List.generate(
            12,
            (i) => MonthlyMetricPoint(
              month: DateTime(2026, i + 1),
              value: i == 0
                  ? null
                  : i == 10
                  ? 0
                  : (i + 1) * 1500,
            ),
          );
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                clockProvider.overrideWithValue(
                  _FixedClock(DateTime.utc(2026, 12, 8, 12)),
                ),
                workoutLibraryProvider.overrideWith(
                  (ref) => Stream.value(const WorkoutLibrary()),
                ),
                progressEntriesProvider.overrideWith((ref) => Stream.value([])),
                monthlyVolumeProvider.overrideWith(
                  (ref) => const MonthlyVolumeSummary(
                    tonnageKg: 18000,
                    workoutCount: 3,
                    monthName: 'December',
                  ),
                ),
                monthlyNutritionCaloriesProvider.overrideWith(
                  (ref) => Stream.value(
                    const MonthlyNutritionSummary(
                      totalEnergyKcal: 56000,
                      daysCount: 24,
                      averageDailyKcal: 2333,
                      monthName: 'December',
                    ),
                  ),
                ),
                monthlyVolumeHistoryProvider.overrideWith((ref) => points),
                monthlyNutritionHistoryProvider.overrideWith(
                  (ref) => Stream.value(points),
                ),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: dark ? FormaTheme.dark : FormaTheme.light,
                scrollBehavior: const FormaScrollBehavior(),
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true,
                    padding: const EdgeInsets.only(bottom: 34),
                  ),
                  child: child!,
                ),
                home: Scaffold(
                  body: RepaintBoundary(
                    key: const ValueKey('canvas'),
                    child: ColoredBox(
                      color: (dark ? FormaTheme.dark : FormaTheme.light)
                          .scaffoldBackgroundColor,
                      child: const ProgressPage(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final tiles = find.byType(MonthlyMetricTile);
          if (scale == 1) {
            expect(
              tester.getTopLeft(tiles.first).dy,
              tester.getTopLeft(tiles.last).dy,
            );
          } else {
            expect(
              tester.getTopLeft(tiles.last).dy,
              greaterThan(tester.getBottomLeft(tiles.first).dy),
            );
          }
          expect(
            tester.getSize(tiles.first).height,
            tester.getSize(tiles.last).height,
          );
          expect(find.text('No trend'), findsNothing);
          expect(
            find.descendant(
              of: find.byType(MonthlyMetricTile),
              matching: find.text('No entries'),
            ),
            findsNothing,
          );
          await expectLater(
            find.byKey(const ValueKey('canvas')),
            matchesGoldenFile(
              'goldens/metrics_${dark ? 'dark' : 'light'}_$scale.png',
            ),
          );
          for (final tonnage in [true, false]) {
            final tile = tonnage ? tiles.first : tiles.last;
            await tester.ensureVisible(tile);
            await tester.pumpAndSettle();
            await tester.tap(tile);
            await tester.pumpAndSettle();
            expect(
              find.text(tonnage ? 'Monthly volume' : 'Monthly calories'),
              findsOneWidget,
            );
            expect(find.text('December 2026'), findsOneWidget);
            final unit = tonnage ? 'kg' : 'kcal';
            expect(find.text('18,000 $unit'), findsOneWidget);
            final zero = find.bySemanticsLabel('November 2026, 0 $unit');
            await tester.ensureVisible(zero);
            await tester.tap(zero);
            await tester.pumpAndSettle();
            expect(find.text('0 $unit'), findsOneWidget);
            if (tonnage) {
              await expectLater(
                find.byType(MaterialApp),
                matchesGoldenFile(
                  'goldens/monthly_sheet_${dark ? 'dark' : 'light'}_$scale.png',
                ),
              );
            }
            final absent = find.bySemanticsLabel('January 2026, — $unit');
            await tester.ensureVisible(absent);
            await tester.tap(absent);
            await tester.pumpAndSettle();
            expect(find.text('— $unit').hitTestable(), findsOneWidget);
            expect(
              find.byType(ProgressPage, skipOffstage: false),
              findsOneWidget,
            );
            Navigator.of(tester.element(find.text('Last 12 months'))).pop();
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }
          if (scale == 1) {
            await tester.ensureVisible(find.byType(FormaStreakGrid));
            await tester.pumpAndSettle();
            // The full week must be visible before any horizontal gesture.
            for (final weekday in [
              'Mon',
              'Tue',
              'Wed',
              'Thu',
              'Fri',
              'Sat',
              'Sun',
            ]) {
              expect(find.text(weekday).hitTestable(), findsOneWidget);
            }
          }
          semantics.dispose();
        },
      );
    }
  }
}

final class _FixedClock implements Clock {
  const _FixedClock(this._now);

  final DateTime _now;

  @override
  DateTime nowUtc() => _now;
}
