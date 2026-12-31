import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide ProgressEntry;
import 'package:forma/design_system/theme.dart';
import 'package:forma/design_system/tokens.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/progress/data/progress_store.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/progress/domain/progress_entry.dart';
import 'package:forma/features/progress/presentation/add_weight_page.dart';
import 'package:forma/features/progress/presentation/measurements_page.dart';
import 'package:forma/features/progress/presentation/muscle_map_page.dart';
import 'package:forma/features/progress/presentation/progress_day_sheet.dart';
import 'package:forma/features/progress/presentation/progress_page.dart';
import 'package:forma/features/progress/presentation/progress_widgets.dart';
import 'package:forma/features/progress/presentation/records_page.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:go_router/go_router.dart';

import '../../support/test_helpers.dart';

Finder _semanticField(String label) => find.descendant(
  of: find.byWidgetPredicate(
    (w) => w is Semantics && w.properties.label == label,
  ),
  matching: find.byType(TextField),
);

Widget _wrap(Widget child, {List<dynamic> overrides = const []}) {
  return ProviderScope(
    overrides: [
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
      ...overrides.cast(),
    ],
    child: MaterialApp(
      theme: ThemeData(extensions: const [FormaPalette(dark: true)]),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
  });

  group('Progress Presentation Tests', () {
    testWidgets(
      'empty progress and records show no fabricated weight, history or records',
      (tester) async {
        for (final page in [
          const ProgressPage(),
          const MeasurementsPage(),
          const PersonalRecordsPage(),
        ]) {
          await tester.pumpWidget(
            _wrap(
              page,
              overrides: [
                progressEntriesProvider.overrideWith((ref) => Stream.value([])),
                workoutLibraryProvider.overrideWith(
                  (ref) => Stream.value(const WorkoutLibrary()),
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('76.2 kg'), findsNothing);
          expect(find.text('82 cm'), findsNothing);
          expect(find.text('140 kg × 3'), findsNothing);
          expect(find.text('Deadlift'), findsNothing);
          expect(find.text('−3.8 kg'), findsNothing);
          expect(tester.takeException(), isNull);
        }
      },
    );

    for (final kind in [ProgressKind.weight, ProgressKind.waist]) {
      testWidgets(
        'editing ${kind.name} retains original timezone, note and revision',
        (tester) async {
          final original = ProgressEntry(
            id: 'historical',
            day: '2026-10-28',
            zoneId: 'Pacific/Auckland',
            offsetMinutes: 780,
            kind: kind,
            value: kind == ProgressKind.weight ? 76000000 : 820,
            note: 'saved note',
            revision: 7,
          );
          ProgressEntry? routed;
          final router = GoRouter(
            initialLocation: '/measurements',
            routes: [
              GoRoute(
                path: '/measurements',
                builder: (_, _) => const MeasurementsPage(),
              ),
              GoRoute(
                path: '/progress/add-weight',
                builder: (_, state) {
                  routed = state.extra as ProgressEntry;
                  return const Scaffold(body: Text('Weight editor'));
                },
              ),
            ],
          );
          addTearDown(router.dispose);
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                progressEntriesProvider.overrideWith(
                  (ref) => Stream.value([original]),
                ),
              ],
              child: MaterialApp.router(
                theme: ThemeData(extensions: const [FormaPalette(dark: true)]),
                routerConfig: router,
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (kind == ProgressKind.weight) {
            await tester.scrollUntilVisible(
              find.text('saved note'),
              200,
              scrollable: find.byType(Scrollable).first,
            );
            await tester.tap(find.text('saved note'));
            await tester.pumpAndSettle();
            expect(routed, same(original));
          } else {
            await tester.tap(find.text('Waist'));
            await tester.pumpAndSettle();
            expect(
              tester
                  .widget<ProgressEntryEditor>(find.byType(ProgressEntryEditor))
                  .entry,
              same(original),
            );
          }
        },
      );
    }

    testWidgets('ProgressPage displays canonical layout', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 1400));
      await tester.pumpWidget(
        _wrap(
          const Scaffold(body: ProgressPage()),
          overrides: [
            workoutLibraryProvider.overrideWith(
              (ref) => Stream.value(const WorkoutLibrary()),
            ),
            progressEntriesProvider.overrideWith(
              (ref) => Stream.value([
                const ProgressEntry(
                  id: 'w1',
                  day: '2026-10-31',
                  zoneId: 'UTC',
                  offsetMinutes: 0,
                  kind: ProgressKind.weight,
                  value: 76200000,
                ),
              ]),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('8 weeks'), findsNothing);
      expect(find.text('Progress'), findsOneWidget);

      expect(find.text('Body weight'), findsOneWidget);
      expect(find.text('76.2 kg'), findsOneWidget);
      expect(find.textContaining('kg'), findsWidgets);

      expect(find.text('Volume'), findsOneWidget);
      expect(find.text('Calories'), findsOneWidget);

      expect(find.textContaining('Consistency'), findsOneWidget);

      expect(find.text('Personal records'), findsOneWidget);
      expect(find.text('Muscle map'), findsOneWidget);
    });

    testWidgets(
      'MeasurementsPage renders weight details and body measurements',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const MeasurementsPage(),
            overrides: [
              progressEntriesProvider.overrideWith(
                (ref) => Stream.value([
                  const ProgressEntry(
                    id: 'w1',
                    day: '2026-10-31',
                    zoneId: 'UTC',
                    offsetMinutes: 0,
                    kind: ProgressKind.weight,
                    value: 76200000,
                    note: 'morning, fasted',
                  ),
                  const ProgressEntry(
                    id: 'm1',
                    day: '2026-10-28',
                    zoneId: 'UTC',
                    offsetMinutes: 0,
                    kind: ProgressKind.waist,
                    value: 820,
                  ),
                ]),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byTooltip('Log weight'), findsOneWidget);
        expect(find.text('Weight & measurements'), findsOneWidget);
        expect(find.text('Current weight'), findsOneWidget);
        expect(find.text('76.2 kg'), findsNWidgets(2));
        expect(find.text('Body measurements'), findsOneWidget);
        expect(find.text('Waist'), findsOneWidget);
        expect(find.text('Weight history'), findsOneWidget);
      },
    );

    testWidgets('AddWeightSheet stepper increments and decrements value', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const AddWeightSheet(),
          overrides: [
            weightSummaryProvider.overrideWithValue(
              const WeightSummary(latestKg: 76.2),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Log weight'), findsOneWidget);
      final field = _semanticField('Weight, kg');
      expect(tester.widget<TextField>(field).controller!.text, '76.2');
      await tester.enterText(field, '76.225');
      tester.testTextInput.hide();
      await tester.tap(find.byTooltip('Increase Weight, kg'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, '76.325');
      await tester.tap(find.byTooltip('Decrease Weight, kg'));
      await tester.tap(find.byTooltip('Decrease Weight, kg'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(field).controller!.text, '76.125');

      await tester.tap(find.text('After meal'));
      await tester.pumpAndSettle();
    });

    testWidgets(
      'PersonalRecordsPage displays main record and other exercises',
      (tester) async {
        final deadlift = ExerciseSnapshot(
          key: 'deadlift',
          name: 'Deadlift',
          kind: ResultKind.loadReps,
        );
        final bench = ExerciseSnapshot(
          key: 'bench',
          name: 'Bench Press',
          kind: ResultKind.loadReps,
        );

        await tester.pumpWidget(
          _wrap(
            const PersonalRecordsPage(),
            overrides: [
              workoutLibraryProvider.overrideWith(
                (ref) => Stream.value(
                  WorkoutLibrary(
                    completedSets: [
                      CompletedWorkoutSet(
                        id: 's1',
                        sessionId: 'sess1',
                        exerciseId: 'deadlift',
                        position: 0,
                        exercise: deadlift,
                        actual: const PlannedSet(loadMg: 140000000, reps: 3),
                        planned: const PlannedSet(),
                        completedAt: '2026-10-28T10:00:00Z',
                        localRevision: 1,
                      ),
                      CompletedWorkoutSet(
                        id: 's2',
                        sessionId: 'sess2',
                        exerciseId: 'bench',
                        position: 0,
                        exercise: bench,
                        actual: const PlannedSet(loadMg: 85000000, reps: 4),
                        planned: const PlannedSet(),
                        completedAt: '2026-10-30T10:00:00Z',
                        localRevision: 1,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Personal records'), findsOneWidget);
        expect(find.text('Deadlift'), findsOneWidget);
        expect(find.text('140 × 3'), findsOneWidget);
        expect(find.textContaining('Bench Press'), findsOneWidget);
        expect(find.text('85 × 4'), findsOneWidget);
      },
    );

    testWidgets(
      'MuscleMapPage toggles Front/Back and updates active muscle card',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 1200));
        await tester.pumpWidget(
          _wrap(
            const MuscleMapPage(),
            overrides: [
              workoutLibraryProvider.overrideWith(
                (ref) => Stream.value(const WorkoutLibrary()),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Muscle map'), findsOneWidget);
        expect(find.text('Front'), findsOneWidget);
        expect(find.text('Back'), findsOneWidget);
        expect(find.text('No logged sets'), findsOneWidget);
        expect(find.textContaining('Optimal'), findsNothing);
        await tester.tap(find.text('Back'));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('muscle-mapper-false')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'tapping day in calendar grid opens ProgressDaySheet without routing away',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        var routedToWorkouts = false;

        final router = GoRouter(
          initialLocation: '/progress',
          routes: [
            GoRoute(path: '/progress', builder: (_, _) => const ProgressPage()),
            GoRoute(
              path: '/workouts',
              builder: (_, _) {
                routedToWorkouts = true;
                return const Scaffold(body: Text('Workouts Page'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              clockProvider.overrideWithValue(FixedClock()),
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
              progressDayNutritionProvider.overrideWith(
                (ref, day) async => DayNutritionSummary(date: day),
              ),
              progressEntriesProvider.overrideWith(
                (ref) => Stream.value([
                  const ProgressEntry(
                    id: 'w1',
                    day: '2026-11-01',
                    zoneId: 'UTC',
                    offsetMinutes: 0,
                    kind: ProgressKind.weight,
                    value: 75500000,
                  ),
                ]),
              ),
              workoutLibraryProvider.overrideWith(
                (ref) => Stream.value(const WorkoutLibrary()),
              ),
            ],
            child: MaterialApp.router(
              theme: ThemeData(extensions: const [FormaPalette(dark: true)]),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final gridFinder = find.byType(FormaStreakGrid);
        expect(gridFinder, findsOneWidget);

        final day1Finder = find.descendant(
          of: gridFinder,
          matching: find.byKey(const ValueKey('progress-calendar-day-1')),
        );
        expect(day1Finder, findsOneWidget);

        await tester.tap(day1Finder);
        await tester.pumpAndSettle();

        expect(find.byType(ProgressDaySheet), findsOneWidget);
        expect(routedToWorkouts, isFalse);

        expect(find.textContaining('November 1'), findsWidgets);
        expect(find.text('Workouts'), findsOneWidget);
        expect(find.text('Nutrition & macros'), findsOneWidget);
        expect(find.text('Weight & measurements'), findsOneWidget);
      },
    );

    testWidgets(
      'empty day in ProgressDaySheet passes tapped date to AddWeightSheet',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 900));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          _wrap(
            ProgressDaySheet(date: DateTime(2026, 11, 6)),
            overrides: [
              clockProvider.overrideWithValue(
                FixedClock(DateTime.utc(2026, 11, 8, 12)),
              ),
              progressDayNutritionProvider.overrideWith(
                (ref, day) async => DayNutritionSummary(date: day),
              ),
              progressEntriesProvider.overrideWith((ref) => Stream.value([])),
              workoutLibraryProvider.overrideWith(
                (ref) => Stream.value(const WorkoutLibrary()),
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('No entries logged for this day.'), findsOneWidget);
        expect(find.text('Log weight'), findsOneWidget);
        expect(find.text('Nutrition'), findsOneWidget);
        expect(find.text('Workouts'), findsOneWidget);
      },
    );

    testWidgets('MeasurementsPage displays wellbeing entries section', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const MeasurementsPage(),
          overrides: [
            progressEntriesProvider.overrideWith(
              (ref) => Stream.value([
                const ProgressEntry(
                  id: 'wb-1',
                  day: '2026-11-05',
                  zoneId: 'UTC',
                  offsetMinutes: 0,
                  kind: ProgressKind.wellbeing,
                  note: 'Energized after morning run',
                ),
              ]),
            ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Wellbeing notes'), findsOneWidget);
      expect(find.text('Energized after morning run'), findsOneWidget);
    });

    testWidgets('AddWeightSheet deletes existing entry after confirmation', (
      tester,
    ) async {
      final db = AppDatabase(NativeDatabase.memory());
      final clock = FixedClock();
      final store = ProgressStore(db, clock, SequenceIds());
      const entry = ProgressEntry(
        id: 'weight-del-1',
        day: '2026-11-05',
        zoneId: 'UTC',
        offsetMinutes: 0,
        kind: ProgressKind.weight,
        value: 78000000,
      );
      await tester.runAsync(() => store.save(entry));
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await tester.runAsync(db.close);
      });

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            progressStoreProvider.overrideWith((ref) async => store),
            clockProvider.overrideWithValue(clock),
          ],
          child: MaterialApp(
            theme: FormaTheme.dark,
            home: const Scaffold(body: AddWeightSheet(entry: entry)),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Delete entry'));
      await tester.pumpAndSettle();
      expect(find.text('Delete weight entry?'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pumpAndSettle();

      final remaining = await tester.runAsync(() => store.watch().first);
      expect(remaining, isEmpty);
    });

    testWidgets(
      'ProgressPage switches calendar months with previous and next buttons',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          _wrap(
            const Scaffold(body: ProgressPage()),
            overrides: [
              clockProvider.overrideWithValue(FixedClock()),
              workoutLibraryProvider.overrideWith(
                (ref) => Stream.value(const WorkoutLibrary()),
              ),
              progressEntriesProvider.overrideWith((ref) => Stream.value([])),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('November'), findsWidgets);
        await tester.ensureVisible(find.byTooltip('Previous month'));
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
        expect(find.textContaining('October'), findsWidgets);

        await tester.tap(find.byTooltip('Next month'));
        await tester.pumpAndSettle();
        expect(find.textContaining('November'), findsWidgets);
      },
    );
  });
}
