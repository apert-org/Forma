import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:forma/features/progress/presentation/record_radar_page.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/progress/presentation/progress_widgets.dart';
import 'package:forma/features/progress/presentation/record_radar.dart';

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });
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
                  body: RepaintBoundary(
                    key: const ValueKey('radar-canvas'),
                    child: ListView(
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
                          onDayTap: (_) {},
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
            if (!empty) {
              await expectLater(
                find.byType(MaterialApp),
                matchesGoldenFile(
                  'goldens/calendar_${dark ? 'dark' : 'light'}_$scale.png',
                ),
              );
            }
            await tester.drag(find.byType(ListView), const Offset(0, -600));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            semantics.dispose();
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  workoutLibraryProvider.overrideWith(
                    (ref) => Stream.value(const WorkoutLibrary()),
                  ),
                  recordGrowthProvider.overrideWith(
                    (ref) => [
                      for (var i = 0; i < RecordAxis.values.length; i++)
                        RecordGrowth(
                          RecordAxis.values[i],
                          empty ? null : [25.0, 15.0, 40.0, 0.0, 20.0, 35.0][i],
                          2,
                        ),
                    ],
                  ),
                ],
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: dark ? FormaTheme.dark : FormaTheme.light,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(scale),
                      disableAnimations: true,
                    ),
                    child: child!,
                  ),
                  home: const RecordRadarPage(),
                ),
              ),
            );
            await tester.pumpAndSettle();
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile(
                'goldens/radar_${empty ? 'empty_' : ''}${dark ? 'dark' : 'light'}_$scale.png',
              ),
            );
            if (!empty) {
              await tester.binding.setSurfaceSize(const Size(390, 260));
              await tester.pumpWidget(
                MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: dark ? FormaTheme.dark : FormaTheme.light,
                  builder: (context, child) => MediaQuery(
                    data: MediaQuery.of(context)
                        .copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
                  home: Scaffold(
                    body: Padding(
                      padding: const EdgeInsets.all(20),
                      child: FormaWeightChart(
                        height: 180,
                        detailed: true,
                        points: [
                          for (var i = 0; i < 5; i++)
                            WeightPoint(
                              id: '$i',
                              day: [
                                '2026-11-01',
                                '2026-11-02',
                                '2026-11-10',
                                '2026-11-14',
                                '2026-11-17',
                              ][i],
                              kg: [80.0, 77.0, 78.0, 74.0, 76.0][i],
                              mg: [
                                80000000,
                                77000000,
                                78000000,
                                74000000,
                                76000000,
                              ][i],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();
              await expectLater(
                find.byType(MaterialApp),
                matchesGoldenFile(
                  'goldens/weight_curve_${dark ? 'dark' : 'light'}_$scale.png',
                ),
              );
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
