import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/progress/presentation/progress_widgets.dart';
import 'package:forma/features/progress/presentation/record_radar.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

import '../../support/test_helpers.dart';

void main() {
  setUpAll(loadFormaTestFonts);

  testWidgets(
    'standalone progress page keeps empty web and hides details until asked',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workoutLibraryProvider.overrideWith(
              (ref) => Stream.value(const WorkoutLibrary()),
            ),
          ],
          child: MaterialApp(
            theme: FormaTheme.dark,
            home: const RecordRadarPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('record-radar-web')), findsOneWidget);
      expect(find.text('No data yet'), findsOneWidget);
      expect(find.textContaining('absolute muscle strength'), findsNothing);
      await tester.tap(find.byTooltip('How progress is calculated'));
      await tester.pumpAndSettle();
      expect(find.text('How to read the radar chart'), findsOneWidget);
    },
  );

  testWidgets(
    'RecordRadar formats negative growth without a leading plus sign',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.dark,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: RecordRadar(
                values: [
                  RecordGrowth(RecordAxis.chest, -12.5, 2),
                  RecordGrowth(RecordAxis.back, 10.0, 2),
                  RecordGrowth(RecordAxis.legs, 0.0, 2),
                  RecordGrowth(RecordAxis.shoulders, null, 0),
                  RecordGrowth(RecordAxis.arms, null, 0),
                  RecordGrowth(RecordAxis.core, null, 0),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('−12.5%'), findsOneWidget);
      expect(find.text('+−12.5%'), findsNothing);
      expect(find.text('+10%'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
    },
  );

  testWidgets(
    'radar opens as a separate page from Progress and returns to it',
    (tester) async {
      final router = createAppRouter(initialLocation: '/progress');
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            workoutLibraryProvider.overrideWith(
              (ref) => Stream.value(const WorkoutLibrary()),
            ),
            progressEntriesProvider.overrideWith((ref) => Stream.value([])),
            monthlyNutritionCaloriesProvider.overrideWith(
              (ref) => Stream.value(
                const MonthlyNutritionSummary(
                  totalEnergyKcal: 0,
                  daysCount: 0,
                  averageDailyKcal: 0,
                  monthName: 'November',
                ),
              ),
            ),
          ],
          child: MaterialApp.router(
            theme: FormaTheme.dark,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('record-radar-web')), findsNothing);
      await tester.scrollUntilVisible(
        find.text('Record progress'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Record progress'));
      await tester.pumpAndSettle();
      expect(find.byType(RecordRadarPage), findsOneWidget);
      expect(find.byKey(const ValueKey('record-radar-web')), findsOneWidget);
      await tester.tap(find.byTooltip('Back').last);
      await tester.pumpAndSettle();
      expect(find.byType(RecordRadarPage), findsNothing);
    },
  );

  for (final dark in [true, false]) {
    for (final scale in [1.0, 2.0]) {
      for (final empty in [false, true]) {
        testWidgets(
          'seven calendar columns, record radar and semantics empty=$empty dark=$dark scale=$scale',
          (tester) async {
            await tester.binding.setSurfaceSize(
              Size(scale == 1 ? 390 : 320, 1000),
            );
            addTearDown(() => tester.binding.setSurfaceSize(null));
            final semantics = tester.ensureSemantics();
            await tester.pumpWidget(
              MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: dark ? FormaTheme.dark : FormaTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(scale),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: Scaffold(
                  body: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      FormaStreakGrid(
                        streak: const MonthlyStreak(
                          year: 2026,
                          month: 11,
                          monthName: 'November',
                          totalDays: 30,
                          trainedDays: {1, 3, 5, 7},
                          totalWorkouts: 4,
                        ),
                        onDateTap: (_) {},
                      ),
                      const SizedBox(height: 16),
                      RecordRadar(
                        values: [
                          for (var i = 0; i < RecordAxis.values.length; i++)
                            RecordGrowth(
                              RecordAxis.values[i],
                              empty
                                  ? null
                                  : [25.0, 15.0, 40.0, 0.0, 20.0, 35.0][i],
                              2,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final day2 = tester.getRect(
              find.byKey(const ValueKey('progress-calendar-day-2')),
            );
            final day8 = tester.getRect(
              find.byKey(const ValueKey('progress-calendar-day-8')),
            );
            expect(day2.top, day8.top);
            expect(day8.right, lessThanOrEqualTo(scale == 1 ? 370 : 300));
            expect(find.byType(SingleChildScrollView), findsNothing);
            expect(
              find.byKey(const ValueKey('record-radar-web')),
              findsOneWidget,
            );
            if (empty) expect(find.text('No data yet'), findsOneWidget);
            final adjacent = tester.getRect(
              find.byKey(const ValueKey('progress-calendar-adjacent-10-26')),
            );
            final first = tester.getRect(
              find.byKey(const ValueKey('progress-calendar-day-1')),
            );
            expect(adjacent.top, first.top);
            expect(first.left, greaterThan(adjacent.left));
            expect(
              find.bySemanticsLabel(RegExp('Record progress radar chart')),
              findsOneWidget,
            );
            await tester.drag(find.byType(ListView), const Offset(0, -600));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            semantics.dispose();
          },
        );
      }
    }
  }
}
