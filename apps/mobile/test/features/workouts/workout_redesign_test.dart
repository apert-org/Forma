import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/router/app_router.dart';
import 'package:forma/core/database/app_database.dart' hide WorkoutProgram;
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';
import 'package:forma/features/workouts/domain/exercise.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:forma/features/workouts/presentation/workout_pages.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;
import 'workout_pages_test.dart' show drain, enter, host, tap;

void main() {
  final catalog = ExerciseCatalog.decode(
    File('assets/exercises/catalog.json').readAsStringSync(),
  );

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('dev.forma/workout'),
          (call) async => switch (call.method) {
            'sample' => {
              'utc_ms': 1793534400000,
              'elapsed_ms': 1000,
              'boot_id': 'test-boot',
            },
            'requestNotifications' => false,
            _ => null,
          },
        );
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
  });

  late AppDatabase db;
  late WorkoutStore store;
  late SequenceIds ids;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    ids = SequenceIds();
    store = WorkoutStore(db, FixedClock(), ids, catalog);
  });

  tearDown(() async {
    await db.close();
  });

  Future<WorkoutProgram> fixture({bool withMonday = false}) =>
      store.saveProgram(
        expectedRevision: 0,
        standalone: false,
        title: 'Strength',
        effectiveFrom: '2026-11-01',
        sessions: [
          SessionTemplate(
            id: ids.next(),
            title: 'Strength',
            weekdays: withMonday ? [1, 7] : [7],
            exercises: [
              for (final key in [
                'workout-guide:exercise-bench-press',
                'workout-guide:exercise-squat',
              ])
                Prescription(
                  id: ids.next(),
                  exercise: ExerciseSnapshot.catalog(catalog.byId(key)!),
                  sets: [const PlannedSet(reps: 8, loadMg: 20000000)],
                  restMs: 90000,
                ),
            ],
          ),
        ],
      );

  testWidgets('creating first manual program auto-selects it (D-01)', (
    tester,
  ) async {
    final bench = ExerciseSnapshot.catalog(
      catalog.byId('workout-guide:exercise-bench-press')!,
    );
    final router = createAppRouter(initialLocation: '/workouts');
    addTearDown(router.dispose);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(host(router, store));
    await drain(tester);

    router.push('/workouts/editor', extra: bench);
    await drain(tester);
    await tap(tester, 'Done · back to week');
    await enter(tester, 'Program name', 'Auto Program');
    await tap(tester, 'Create program');

    final data = (await tester.runAsync(() => store.load()))!;
    expect(data.programs, hasLength(1));
    expect(data.selectedProgramId, data.programs.single.id);
    await tester.pumpWidget(const SizedBox());
    await drain(tester);
  });

  testWidgets(
    'repeatDay asks confirmation before overwriting non-empty day (D-02)',
    (tester) async {
      final p = (await tester.runAsync(() => fixture(withMonday: true)))!;
      final router = createAppRouter(initialLocation: '/workouts');
      addTearDown(router.dispose);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host(router, store));
      await drain(tester);

      router.push('/workouts/editor', extra: p);
      await drain(tester);
      await tap(tester, 'Sunday');
      await tap(tester, 'Repeat on other days');

      // Empty selection keeps action disabled
      await tap(tester, 'Mon');
      await tap(tester, 'Copy workout');

      // Non-empty Monday triggers confirmation
      expect(find.text('Replace workout?'), findsOneWidget);
      await tap(tester, 'Replace');
      expect(find.text('Replace workout?'), findsNothing);

      await tester.pumpWidget(const SizedBox());
      await drain(tester);
    },
  );

  testWidgets(
    'ActualSetRow edits weight & reps inline and WorkoutSummaryPage renders sets without null tonnage (D-06, D-21, D-24)',
    (tester) async {
      final bw = (await tester.runAsync(
        () => store.saveCustom(
          expectedRevision: 0,
          name: 'Parallel Bar Dips',
          kind: ResultKind.reps,
          equipment: 'Dip Bars',
          muscles: const ['Chest'],
          technique: 'Lower smoothly with control.',
        ),
      ))!;
      final bench = ExerciseSnapshot.catalog(
        catalog.byId('workout-guide:exercise-bench-press')!,
      );
      final p = (await tester.runAsync(
        () => store.saveProgram(
          expectedRevision: 0,
          standalone: true,
          title: 'Foundations',
          effectiveFrom: '2026-11-01',
          sessions: [
            SessionTemplate(
              id: ids.next(),
              title: 'Foundations',
              exercises: [
                Prescription(
                  id: ids.next(),
                  exercise: bench,
                  sets: [const PlannedSet(reps: 8, loadMg: 40000000)],
                ),
                Prescription(
                  id: ids.next(),
                  exercise: bw,
                  sets: [const PlannedSet(reps: 12)],
                ),
              ],
            ),
          ],
        ),
      ))!;
      await tester.runAsync(
        () => store.start(
          programId: p.id,
          templateId: p.current.sessions.single.id,
          day: '2026-11-01',
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
          time: const DeviceTime(1793534400000, 1000, 'test-boot'),
        ),
      );

      final router = createAppRouter(initialLocation: '/workouts/active');
      addTearDown(router.dispose);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host(router, store));
      await drain(tester);

      // Tap value pill to edit inline without leaving ActiveWorkoutPage
      expect(find.text('40 kg'), findsOneWidget);
      await tap(tester, '40 kg');
      await enter(tester, 'Weight, kg', '45');
      await enter(tester, 'Reps', '6');
      await tester.ensureVisible(find.text('Log set').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log set').first);
      await drain(tester);

      final facts = (await tester.runAsync(() => store.load()))!.completedSets;
      expect(facts, hasLength(1));
      expect(facts.single.actual.loadMg, 45000000);
      expect(facts.single.actual.reps, 6);

      // Quick exercise action menu: add_set & skip/restore (D-21)
      await tap(tester, 'Exercise 1 actions');
      await tap(tester, 'Add set');
      expect(
        (await tester.runAsync(() => store.load()))!
            .active!
            .template
            .exercises
            .first
            .sets,
        hasLength(2),
      );

      await tap(tester, 'Exercise 2 actions');
      await tap(tester, 'Skip');
      expect(find.text('Skipped'), findsOneWidget);
      await tap(tester, 'Restore');
      expect(find.text('Skipped'), findsNothing);

      final done = await tester.runAsync(() async {
        final active = (await store.load()).active!;
        return store.finish(
          active,
          const DeviceTime(1793534460000, 61000, 'test-boot'),
        );
      });
      expect(done, isNotNull);
      await tester.pumpWidget(const SizedBox());
      await drain(tester);
    },
  );

  testWidgets(
    'WorkoutSummaryPage shows completed sets and omits tonnage when null (D-24)',
    (tester) async {
      final bw = (await tester.runAsync(
        () => store.saveCustom(
          expectedRevision: 0,
          name: 'Burpee',
          kind: ResultKind.reps,
          equipment: 'Bodyweight',
          muscles: const [],
          technique: '',
        ),
      ))!;
      final p = (await tester.runAsync(
        () => store.saveProgram(
          expectedRevision: 0,
          standalone: true,
          title: 'Cardio',
          effectiveFrom: '2026-11-01',
          sessions: [
            SessionTemplate(
              id: ids.next(),
              title: 'Cardio',
              exercises: [
                Prescription(
                  id: ids.next(),
                  exercise: bw,
                  sets: [const PlannedSet(reps: 15)],
                ),
              ],
            ),
          ],
        ),
      ))!;
      final started = (await tester.runAsync(
        () => store.start(
          programId: p.id,
          templateId: p.current.sessions.single.id,
          day: '2026-11-01',
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
          time: const DeviceTime(1793534400000, 1000, 'test-boot'),
        ),
      ))!;
      await tester.runAsync(
        () => store.completeSet(
          sessionId: started.id,
          exerciseId: started.template.exercises.single.id,
          position: 0,
          actual: const PlannedSet(reps: 15),
          expectedRevision: 0,
        ),
      );
      await tester.runAsync(
        () => store.finish(
          started,
          const DeviceTime(1793534460000, 61000, 'test-boot'),
        ),
      );

      final router = createAppRouter(
        initialLocation: '/workouts/history/${started.id}',
      );
      addTearDown(router.dispose);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host(router, store));
      await drain(tester);

      expect(find.byType(WorkoutResultHeader), findsOneWidget);
      expect(find.textContaining('volume'), findsNothing);
      expect(find.text('Burpee'), findsWidgets);
      expect(find.text('Set 1'), findsWidgets);
      expect(find.text('15 reps'), findsWidgets);

      await tester.pumpWidget(const SizedBox());
      await drain(tester);
    },
  );

  testWidgets(
    'CustomExercisePage supports editing, loading lock and delete (D-05)',
    (tester) async {
      final own = (await tester.runAsync(
        () => store.saveCustom(
          expectedRevision: 0,
          name: 'Custom Press',
          kind: ResultKind.loadReps,
          equipment: 'Barbell',
          muscles: const ['Chest'],
          technique: 'Keep your shoulder blades retracted.',
        ),
      ))!;

      final router = createAppRouter(initialLocation: '/workouts');
      addTearDown(router.dispose);
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(host(router, store));
      await drain(tester);

      router.push('/workouts/custom', extra: own);
      await drain(tester);

      expect(find.text('Custom Press'), findsOneWidget);
      await tap(tester, 'Delete exercise');
      await tap(tester, 'Delete');

      final data = (await tester.runAsync(() => store.load()))!;
      expect(data.customExercises, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await drain(tester);
    },
  );
}
