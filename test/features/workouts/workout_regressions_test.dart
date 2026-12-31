import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide WorkoutProgram;
import 'package:forma/design_system/design_system.dart';
import 'package:forma/features/nutrition/application/nutrition_diary_provider.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/progress/application/progress_provider.dart';
import 'package:forma/features/today/presentation/today_page.dart';
import 'package:forma/features/workouts/application/workout_provider.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';
import 'package:forma/features/workouts/presentation/actual_set_row.dart';
import 'package:forma/features/workouts/presentation/program_editor_page.dart';
import 'package:go_router/go_router.dart';

import '../../support/test_helpers.dart';

void main() {
  final catalog = ExerciseCatalog.decode(
    File('assets/exercises/catalog.json').readAsStringSync(),
  );
  const baseTime = DeviceTime(1793534400000, 1000, 'boot');

  late AppDatabase db;
  late WorkoutStore store;
  late SequenceIds ids;
  late FixedClock clock;

  setUpAll(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('app.apert.forma/workout'),
          (call) async => switch (call.method) {
            'sample' => {
              'utc_ms': baseTime.utcMs,
              'elapsed_ms': baseTime.elapsedMs,
              'boot_id': baseTime.bootId,
            },
            'requestNotifications' => false,
            _ => null,
          },
        );
  });

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    ids = SequenceIds();
    clock = FixedClock();
    store = WorkoutStore(db, clock, ids, catalog);
  });

  tearDown(() async {
    await db.close();
  });

  ExerciseSnapshot benchSnapshot() => ExerciseSnapshot.catalog(
    catalog.byId('workout-guide:exercise-bench-press')!,
  );

  ExerciseSnapshot squatSnapshot() => ExerciseSnapshot.catalog(
    catalog.byId('workout-guide:exercise-squat') ?? catalog.exercises.last,
  );

  test('workoutSetProgress excludes skipped exercises consistently in finish and summary', () async {
    final p = await store.saveProgram(
      expectedRevision: 0,
      standalone: false,
      title: 'Skip Progress',
      effectiveFrom: '2026-11-01',
      sessions: [
        SessionTemplate(
          id: ids.next(),
          title: 'Upper',
          weekdays: const [7],
          exercises: [
            Prescription(
              id: ids.next(),
              exercise: benchSnapshot(),
              sets: const [
                PlannedSet(reps: 8, loadMg: 60000000),
                PlannedSet(reps: 8, loadMg: 60000000),
              ],
            ),
            Prescription(
              id: ids.next(),
              exercise: squatSnapshot(),
              sets: [
                PlannedSet.defaultFor(squatSnapshot().kind),
                PlannedSet.defaultFor(squatSnapshot().kind),
              ],
            ),
          ],
        ),
      ],
    );
    final session = await store.start(
      programId: p.id,
      templateId: p.current.sessions.single.id,
      day: '2026-11-01',
      zoneId: 'UTC',
      offsetMinutes: 0,
      time: baseTime,
    );
    final ex1 = session.template.exercises[0];
    final ex2 = session.template.exercises[1];

    // Log 2 sets on ex1 and 1 set on ex2, then skip ex2.
    await store.completeSet(
      sessionId: session.id,
      exerciseId: ex1.id,
      position: 0,
      actual: const PlannedSet(reps: 8, loadMg: 60000000),
      expectedRevision: 0,
    );
    await store.completeSet(
      sessionId: session.id,
      exerciseId: ex1.id,
      position: 1,
      actual: const PlannedSet(reps: 8, loadMg: 60000000),
      expectedRevision: 0,
    );
    await store.completeSet(
      sessionId: session.id,
      exerciseId: ex2.id,
      position: 0,
      actual: PlannedSet.defaultFor(ex2.exercise.kind),
      expectedRevision: 0,
    );
    await store.changeSession(session, action: 'skip', exerciseId: ex2.id);

    final loaded = await store.load();
    final progress = workoutSetProgress(loaded.active!, loaded.completedSets);
    expect(progress.completed, 2);
    expect(progress.total, 2);

    final done = await store.finish(loaded.active!, baseTime);
    expect(done.status, 'completed');
  });

  test('WorkoutStore.watch skips device-state ticks while watchDeviceState updates', () async {
    final p = await store.saveProgram(
      expectedRevision: 0,
      standalone: false,
      title: 'Timer Isolation',
      effectiveFrom: '2026-11-01',
      sessions: [
        SessionTemplate(
          id: ids.next(),
          title: 'Day 1',
          weekdays: const [7],
          exercises: [
            Prescription(
              id: ids.next(),
              exercise: benchSnapshot(),
              sets: const [PlannedSet(reps: 5, loadMg: 50000000)],
            ),
          ],
        ),
      ],
    );
    final session = await store.start(
      programId: p.id,
      templateId: p.current.sessions.single.id,
      day: '2026-11-01',
      zoneId: 'UTC',
      offsetMinutes: 0,
      time: baseTime,
    );

    var libraryEmissions = 0;
    final libSub = store.watch().listen((_) => libraryEmissions++);
    addTearDown(libSub.cancel);
    final deviceEvents = StreamIterator(store.watchDeviceState(session.id));
    addTearDown(deviceEvents.cancel);

    expect(await deviceEvents.moveNext(), isTrue);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final baselineLibraryEmissions = libraryEmissions;

    final nextDevice = deviceEvents.moveNext();
    await store.updateDevice(
      session.id,
      const DeviceTime(1793534405000, 6000, 'boot'),
      state: 'running',
      remaining: 90000,
    );
    expect(await nextDevice.timeout(const Duration(seconds: 2)), isTrue);
    expect(deviceEvents.current?.timerState, 'running');
    expect(deviceEvents.current?.remainingMs, 90000);

    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect(libraryEmissions, baselineLibraryEmissions);
  });

  test('start validates offsetMinutes within +-840 and sessionFacts filters by session', () async {
    final p = await store.saveProgram(
      expectedRevision: 0,
      standalone: false,
      title: 'Bounds',
      effectiveFrom: '2026-11-01',
      sessions: [
        SessionTemplate(
          id: ids.next(),
          title: 'Push',
          weekdays: const [7],
          exercises: [
            Prescription(
              id: ids.next(),
              exercise: benchSnapshot(),
              sets: const [PlannedSet(reps: 5, loadMg: 40000000)],
            ),
          ],
        ),
      ],
    );
    await expectLater(
      () => store.start(
        programId: p.id,
        templateId: p.current.sessions.single.id,
        day: '2026-11-01',
        zoneId: 'UTC',
        offsetMinutes: 900,
      ),
      throwsArgumentError,
    );

    final s1 = await store.start(
      programId: p.id,
      templateId: p.current.sessions.single.id,
      day: '2026-11-01',
      zoneId: 'UTC',
      offsetMinutes: 840,
      time: baseTime,
    );
    await store.completeSet(
      sessionId: s1.id,
      exerciseId: s1.template.exercises.single.id,
      position: 0,
      actual: const PlannedSet(reps: 5, loadMg: 40000000),
      expectedRevision: 0,
    );
    await store.finish(s1, baseTime);

    clock.advance(const Duration(minutes: 10));
    final s2 = await store.start(
      programId: p.id,
      templateId: p.current.sessions.single.id,
      day: '2026-11-01',
      zoneId: 'UTC',
      offsetMinutes: -840,
      time: const DeviceTime(1793535000000, 601000, 'boot'),
    );
    await store.completeSet(
      sessionId: s2.id,
      exerciseId: s2.template.exercises.single.id,
      position: 0,
      actual: const PlannedSet(reps: 6, loadMg: 45000000),
      expectedRevision: 0,
    );

    expect(await store.sessionFacts(s1.id), hasLength(1));
    expect((await store.sessionFacts(s1.id)).single.actual.reps, 5);
    expect(await store.sessionFacts(s2.id), hasLength(1));
    expect((await store.sessionFacts(s2.id)).single.actual.reps, 6);

    final loaded = await store.load();
    final prevSlot = setSlot(s2.template.exercises.single.id, 0);
    expect(loaded.previousSets[prevSlot]?.actual.reps, 5);
    expect(loaded.previousSets[prevSlot]?.actual.loadMg, 40000000);
  });

  testWidgets(
    'ProgramEditorPage preserves shared multi-day template ID when unchanged',
    (tester) async {
      final sharedId = ids.next();
      final program = await store.saveProgram(
        expectedRevision: 0,
        standalone: false,
        title: 'Shared Plan',
        effectiveFrom: '2026-11-01',
        sessions: [
          SessionTemplate(
            id: sharedId,
            title: 'Full Body',
            weekdays: const [1, 3, 5],
            exercises: [
              Prescription(
                id: ids.next(),
                exercise: benchSnapshot(),
                sets: const [PlannedSet(reps: 10, loadMg: 20000000)],
              ),
            ],
          ),
        ],
      );

      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/editor',
            builder: (_, _) => ProgramEditorPage(program: program),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            workoutStoreProvider.overrideWith((ref) async => store),
            exerciseCatalogProvider.overrideWith((ref) async => catalog),
            idGeneratorProvider.overrideWithValue(ids),
            clockProvider.overrideWithValue(clock),
          ],
          child: MaterialApp.router(
            theme: FormaTheme.dark,
            routerConfig: router,
          ),
        ),
      );
      await drain(tester);
      unawaited(router.push('/editor'));
      await drain(tester);
      await tester.tap(find.text('Save program'));
      await drain(tester);

      final saved = (await tester.runAsync(() => store.load()))!
          .programs
          .single;
      expect(saved.current.sessions, hasLength(1));
      expect(saved.current.sessions.single.id, sharedId);
      expect(saved.current.sessions.single.weekdays, [1, 3, 5]);
    },
  );

  testWidgets(
    'ActualSetRow horizontal drag scrub accumulator survives parent rebuilds',
    (tester) async {
      final p = Prescription(
        id: 'p1',
        exercise: benchSnapshot(),
        sets: const [PlannedSet(reps: 10, loadMg: 20000000)],
      );
      var rebuildTick = 0;
      late StateSetter triggerRebuild;

      await tester.pumpWidget(
        MaterialApp(
          theme: FormaTheme.dark,
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) {
                triggerRebuild = setState;
                return ActualSetRow(
                  key: ValueKey('row'),
                  prescription: p,
                  position: 0,
                  fact: null,
                  previous: null,
                  enabled: true,
                  onSave: (_, _) async {},
                  onUndo: (_) async {},
                  next: rebuildTick.isEven,
                );
              },
            ),
          ),
        ),
      );

      final pill = find.text('20 kg');
      expect(pill, findsOneWidget);
      final gesture = await tester.startGesture(tester.getCenter(pill));
      // Cross touch slop so horizontal drag begins, then accumulate 12px (< 18px).
      await gesture.moveBy(const Offset(20, 0));
      await tester.pump();
      await gesture.moveBy(const Offset(12, 0));
      await tester.pump();
      triggerRebuild(() => rebuildTick++);
      await tester.pump();
      await gesture.moveBy(const Offset(10, 0));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();

      expect(find.text('22.5 kg'), findsOneWidget);
    },
  );

  testWidgets('TodayPage hides water target suffix when target.waterMl <= 0', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(393, 852));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(clock),
          workoutLibraryProvider.overrideWith(
            (ref) => Stream.value(const WorkoutLibrary()),
          ),
          todayNutritionSummaryProvider.overrideWith(
            (ref) => Stream.value(
              DayNutritionSummary(
                date: '2026-11-01',
                target: const DiaryNutritionTarget(
                  id: 't1',
                  energyKcal: 2000,
                  proteinG: 150,
                  fatG: 70,
                  carbsG: 200,
                  waterMl: 0,
                ),
              ),
            ),
          ),
          progressEntriesProvider.overrideWith((ref) => Stream.value(const [])),
        ],
        child: MaterialApp(
          theme: FormaTheme.dark,
          home: const Scaffold(body: TodayPage()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('of 0 L'), findsNothing);
    expect(find.textContaining('of 0.0 L'), findsNothing);
  });
}
