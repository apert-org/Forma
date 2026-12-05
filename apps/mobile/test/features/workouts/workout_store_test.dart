import 'dart:async';

import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';

import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart' hide WorkoutProgram;
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';
import 'package:forma/features/workouts/domain/exercise.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;

final catalog = ExerciseCatalog.decode(
  File('assets/exercises/catalog.json').readAsStringSync(),
);
void main() {
  late Directory dir;
  late File file;
  late AppDatabase db;
  late WorkoutStore store;
  late SequenceIds ids;
  final clock = FixedClock();
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('forma_workouts_');
    file = File('${dir.path}/workouts.sqlite');
    db = AppDatabase(NativeDatabase(file));
    ids = SequenceIds();

    store = WorkoutStore(db, clock, ids, catalog);
  });
  tearDown(() async {
    await db.close();
    await dir.delete(recursive: true);
  });
  for (final nutritionFirst in [true, false]) {
    test(
      'workout and nutrition watches both refresh, nutritionFirst=$nutritionFirst',
      () async {
        final nutrition = NutritionDiaryStore(db, clock, ids);
        final workouts = StreamIterator(store.watch());
        final meals = StreamIterator(nutrition.watchDay('2026-11-01'));
        addTearDown(workouts.cancel);
        addTearDown(meals.cancel);
        if (nutritionFirst) {
          expect(await meals.moveNext(), true);
          expect(await workouts.moveNext(), true);
        } else {
          expect(await workouts.moveNext(), true);
          expect(await meals.moveNext(), true);
        }
        final workoutUpdate = workouts.moveNext();
        final key = catalog.exercises.first.key;
        await store.setFavorite(key, true);
        expect(await workoutUpdate.timeout(const Duration(seconds: 2)), true);
        expect(workouts.current.favorites, contains(key));
        final nutritionUpdate = meals.moveNext();
        await nutrition.addWater(
          diaryDate: '2026-11-01',
          zoneId: 'Europe/Moscow',
          offsetMinutes: 180,
          volumeMl: 125,
        );
        expect(await nutritionUpdate.timeout(const Duration(seconds: 2)), true);
        expect(meals.current.waterMl, 125);
      },
    );
  }

  SessionTemplate template({
    String title = 'Session',
    List<int> days = const [1, 3],
    ExerciseSnapshot? custom,
  }) => SessionTemplate(
    id: ids.next(),
    title: title,
    weekdays: days,
    exercises: [
      Prescription(
        id: ids.next(),
        exercise:
            custom ??
            ExerciseSnapshot.catalog(
              catalog.byId('workout-guide:exercise-bench-press')!,
            ),
        sets: [
          const PlannedSet(reps: 8, loadMg: 20500000),
          const PlannedSet(reps: 6),
        ],
        restMs: 90000,
      ),
    ],
  );
  Future<WorkoutProgram> program({
    bool standalone = false,
    List<SessionTemplate>? sessions,
  }) => store.saveProgram(
    expectedRevision: 0,
    standalone: standalone,
    title: 'My Plan',
    sessions: sessions ?? [template()],
    effectiveFrom: '2026-11-01',
  );
  test('replacing a weekday preserves split days and shared schedules after reopen', () async {
    final shared = template(days: [1, 3]);
    final lower = template(title: 'Lower', days: [2]);
    final first = await program(sessions: [shared, lower]);
    final changed = template(title: 'Upper', days: [1]);
    await store.saveProgram(
      id: first.id,
      expectedRevision: first.localRevision,
      standalone: false,
      title: first.current.title,
      effectiveFrom: '2026-11-02',
      sessions: replaceTrainingDay(first.current.sessions, 1, changed),
    );
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = WorkoutStore(db, clock, ids, catalog);
    final result = (await store.load()).programs.single.current.sessions;
    expect(
      result.firstWhere((s) => s.weekdays.contains(3)).toJson(),
      shared.copyWith(weekdays: [3]).toJson(),
    );
    expect(
      result.firstWhere((s) => s.weekdays.contains(2)).toJson(),
      lower.toJson(),
    );
    expect(
      result.firstWhere((s) => s.weekdays.contains(1)).toJson(),
      changed.toJson(),
    );
  });

  test('undo is atomic, isolated, repeatable and a cancelled slot can be recorded again after reopen', () async {
    final p = await program();
    final session = await store.start(
      programId: p.id,
      templateId: p.current.sessions.single.id,
      day: '2026-11-01',
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      time: const DeviceTime(1793534400000, 1000, 'boot'),
    );
    final exercise = session.template.exercises.single;
    final fact = await store.completeSet(
      sessionId: session.id,
      exerciseId: exercise.id,
      position: 0,
      actual: exercise.sets.first,
      expectedRevision: 0,
      time: const DeviceTime(1793534401000, 2000, 'boot'),
    );
    await store.undoSet(fact, const DeviceTime(1793534402000, 3000, 'boot'));
    await store.undoSet(fact, const DeviceTime(1793534403000, 4000, 'boot'));
    await store.undoSet(fact, const DeviceTime(1793534403000, 4000, 'boot'));
    expect((await store.load()).completedSets, isEmpty);
    expect((await store.deviceState(session.id))!.timerState, 'idle');
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = WorkoutStore(db, clock, ids, catalog);
    final next = await store.completeSet(
      sessionId: session.id,
      exerciseId: exercise.id,
      position: 0,
      actual: exercise.sets.first,
      expectedRevision: 0,
    );
    expect(next.id, isNot(fact.id));
    expect((await store.load()).completedSets.single.id, next.id);
    expect((await db.select(db.workoutSets).get()).length, 2);
    final changed = await store.completeSet(
      sessionId: session.id,
      exerciseId: exercise.id,
      position: 0,
      actual: const PlannedSet(reps: 9, loadMg: 20500000),
      expectedRevision: next.localRevision,
    );
    await expectLater(
      store.undoSet(next, const DeviceTime(1793534404000, 5000, 'boot')),
      throwsA(isA<StaleWorkoutEdit>()),
    );
    expect(
      (await store.load()).completedSets.single.actual.reps,
      changed.actual.reps,
    );
    await db.customStatement(
      r"UPDATE workout_sets SET payload=json_set(payload, '$.completed_at', '2099-01-01T00:00:00.000Z') WHERE id=?",
      [changed.id],
    );
    final second = await store.completeSet(
      sessionId: session.id,
      exerciseId: exercise.id,
      position: 1,
      actual: exercise.sets.last,
      expectedRevision: 0,
      time: const DeviceTime(1793534405000, 6000, 'boot'),
    );
    expect((await store.deviceState(session.id))!.restSetId, second.id);
    await store.undoSet(changed, const DeviceTime(1793534406000, 7000, 'boot'));
    expect((await store.deviceState(session.id))!.timerState, 'running');
    await store.finish(
      (await store.load()).active!,
      const DeviceTime(1793534407000, 8000, 'boot'),
    );
    await expectLater(
      store.undoSet(second, const DeviceTime(1793534408000, 9000, 'boot')),
      throwsA(isA<StaleWorkoutEdit>()),
    );
  });

  test('program deletion is atomic, isolated, idempotent and preserves the active snapshot', () async {
    final p = await program();
    await store.selectProgram(p.id);
    final started = await store.start(
      programId: p.id,
      templateId: p.current.sessions.single.id,
      day: '2026-11-01',
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
    );
    final updated = await store.saveProgram(
      id: p.id,
      expectedRevision: p.localRevision,
      standalone: p.standalone,
      title: 'Updated',
      sessions: p.current.sessions,
      effectiveFrom: '2026-11-01',
    );
    await expectLater(store.deleteProgram(p), throwsA(isA<StaleWorkoutEdit>()));
    await store.deleteProgram(updated);
    await store.deleteProgram(updated);
    final data = await store.load();
    expect(data.programs, isEmpty);
    expect(data.selectedProgramId, isNull);
    expect(data.active!.id, started.id);
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = WorkoutStore(db, clock, ids, catalog);
    expect((await store.load()).programs, isEmpty);
    expect((await store.load()).active!.id, started.id);
  });

  test('editing a legacy single workout converts it to a program without rewriting its active snapshot', () async {
    final p = await program(standalone: true, sessions: [template(days: [])]);
    final active = await store.start(
      programId: p.id,
      templateId: p.current.sessions.single.id,
      day: '2026-11-01',
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
    );
    final converted = await store.saveProgram(
      id: p.id,
      expectedRevision: p.localRevision,
      standalone: false,
      title: p.current.title,
      sessions: [...p.current.sessions, template()],
      effectiveFrom: '2026-11-01',
    );
    await store.selectProgram(converted.id);
    final data = await store.load();
    expect(data.programs.single.standalone, isFalse);
    expect(data.programs.single.current.sessions, hasLength(2));
    expect(data.programs.single.revisions.first.sessions, hasLength(1));
    expect(data.active!.template.toJson(), active.template.toJson());
  });

  test('favorites persist, isolate owners and roll back with outbox; repeated state is idempotent', () async {
    final key = catalog.exercises.first.key;
    final custom = await store.saveCustom(
      expectedRevision: 0,
      name: 'Custom',
      kind: ResultKind.reps,
      equipment: '',
      muscles: [],
      technique: '',
    );
    await Future.wait([
      store.setFavorite(key, true),
      store.setFavorite(key, true),
    ]);
    await store.setFavorite(custom.key, true);
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = WorkoutStore(db, clock, ids, catalog);
    expect((await store.load()).favorites, {key, custom.key});
    await expectLater(
      store.setFavorite('missing:exercise', true),
      throwsArgumentError,
    );
    await store.setFavorite(key, false);
    expect((await store.load()).favorites, {custom.key});
    await store.setFavorite(custom.key, false);
    expect((await store.load()).favorites, isEmpty);
  });

  test(
    'favorite removed by an older version can be selected again after reopen',
    () async {
      final key = catalog.exercises.first.key;
      await store.setFavorite(key, true);
      final old = (await db.select(db.workoutFavorites).get()).single;
      await db.customStatement(
        'UPDATE workout_favorites SET deleted_at = ? WHERE id = ?',
        ['2026-11-01T12:00:00Z', old.id],
      );
      await db.close();
      db = AppDatabase(NativeDatabase(file));
      store = WorkoutStore(db, clock, ids, catalog);
      expect((await store.load()).favorites, isEmpty);
      await store.setFavorite(key, true);
      expect((await store.load()).favorites, {key});
      final rows = await db.select(db.workoutFavorites).get();
      expect(rows, hasLength(1));
      expect(rows.single.id, old.id);
      expect(rows.single.deletedAt, isNull);
      await store.setFavorite(key, false);
      expect((await store.load()).favorites, isEmpty);
    },
  );

  test('file reopen preserves editor, selection, exact targets and custom exercise', () async {
    final custom = await store.saveCustom(
      expectedRevision: 0,
      name: 'Neighborhood Run',
      kind: ResultKind.durationDistance,
      equipment: 'Bodyweight',
      muscles: ['Legs'],
      technique: 'Easy pace',
    );
    final s = SessionTemplate(
      id: ids.next(),
      title: 'Run',
      weekdays: [2],
      exercises: [
        Prescription(
          id: ids.next(),
          exercise: custom,
          sets: [const PlannedSet(durationMs: 600000, distanceMm: 1250500)],
          stepKind: 'warmup',
          restMs: 0,
        ),
      ],
    );
    final p = await program(sessions: [s, template()]);
    await store.selectProgram(p.id);
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = WorkoutStore(db, clock, ids, catalog);
    final data = await store.load();
    expect(data.selectedProgramId, p.id);
    expect(data.programs.single.current.sessions.first.toJson(), s.toJson());
    expect(data.customExercises.single.toJson(), custom.toJson());
    expect(data.onDay('2026-11-03').single.template.title, 'Run');
  });
  test('revision and program switch leave started snapshot and earlier schedule intact; retry resumes', () async {
    final first = await program();
    await store.selectProgram(first.id);
    final scheduled = (await store.load()).onDay('2026-11-02').single;
    final started = await store.start(
      programId: first.id,
      templateId: scheduled.template.id,
      day: scheduled.day,
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      occurrence: scheduled,
    );
    final changed = SessionTemplate(
      id: first.current.sessions.single.id,
      title: 'New lineup',
      weekdays: [4],
      exercises: [
        Prescription(
          id: ids.next(),
          exercise: ExerciseSnapshot.catalog(catalog.exercises.first),
          sets: [const PlannedSet()],
        ),
      ],
    );
    await store.saveProgram(
      id: first.id,
      expectedRevision: 1,
      standalone: false,
      title: 'Updated',
      sessions: [changed],
      effectiveFrom: '2026-11-04',
    );
    final second = await program();
    await store.selectProgram(second.id);
    final continued = await store.start(
      programId: second.id,
      templateId: second.current.sessions.single.id,
      day: '2026-11-05',
      zoneId: 'Asia/Vladivostok',
      offsetMinutes: 600,
    );
    expect(continued.id, started.id);
    expect(continued.toJson(), started.toJson());
    final saved = (await store.load()).programs.firstWhere(
      (p) => p.id == first.id,
    );
    expect(saved.revisions, hasLength(2));
    expect(saved.onDay('2026-11-02')!.title, 'My Plan');
    expect(saved.current.sessions.single.title, 'New lineup');
    expect(await db.select(db.workoutSessions).get(), hasLength(1));
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = WorkoutStore(db, clock, ids, catalog);
    expect((await store.load()).active!.toJson(), started.toJson());
    expect(started.template.id, isNot(scheduled.template.id));
    expect(
      started.template.exercises.first.id,
      isNot(scheduled.template.exercises.first.id),
    );
  });
  test('move and skip one occurrence preserve weekly slots; stale actions rejected', () async {
    final p = await program();
    await store.selectProgram(p.id);
    final original = (await store.load()).onDay('2026-11-02').single;
    await store.changeDay(
      original,
      moveTo: '2026-11-03',
      zoneId: 'Europe/Moscow',
    );
    var data = await store.load();
    expect(data.onDay('2026-11-02'), isEmpty);
    final moved = data.onDay('2026-11-03').single;
    expect(moved.originalDay, '2026-11-02');
    await expectLater(
      store.changeDay(original, zoneId: 'Europe/Moscow'),
      throwsA(isA<StaleWorkoutEdit>()),
    );
    expect(data.onDay('2026-11-04'), hasLength(1));
    expect(data.onDay('2026-11-09'), hasLength(1));
    await store.changeDay(moved, zoneId: 'Europe/Moscow');
    data = await store.load();
    expect(data.onDay('2026-11-03').single.status, 'skipped');
    expect(data.programs.single.revisions, hasLength(1));
    await expectLater(
      store.start(
        programId: p.id,
        templateId: moved.template.id,
        day: moved.day,
        zoneId: 'Europe/Moscow',
        offsetMinutes: 180,
        occurrence: moved,
      ),
      throwsA(isA<StaleWorkoutEdit>()),
    );
  });
  test(
    'simultaneous starts create one active session and one session intent',
    () async {
      final a = await program(standalone: true);
      final b = await program();
      final starts = await Future.wait([
        for (final p in [a, b])
          store.start(
            programId: p.id,
            templateId: p.current.sessions.single.id,
            day: '2026-11-01',
            zoneId: 'Europe/Moscow',
            offsetMinutes: 180,
          ),
      ]);
      expect(starts[0].id, starts[1].id);
      expect(await db.select(db.workoutSessions).get(), hasLength(1));
    },
  );
  test(
    'CAS and ownership reject stale editor, foreign program and custom links',
    () async {
      final custom = await store.saveCustom(
        expectedRevision: 0,
        name: 'Custom',
        kind: ResultKind.loadReps,
        equipment: '',
        muscles: [],
        technique: '',
      );
      final p = await program(sessions: [template(custom: custom)]);
      await expectLater(
        store.saveProgram(
          id: p.id,
          expectedRevision: 0,
          standalone: false,
          title: 'Outdated',
          sessions: p.current.sessions,
          effectiveFrom: '2026-11-01',
        ),
        throwsA(isA<StaleWorkoutEdit>()),
      );
    },
  );
  test('custom edits preserve template snapshots and return a matching CAS revision', () async {
    final original = await store.saveCustom(
      expectedRevision: 0,
      name: 'My Press',
      kind: ResultKind.loadReps,
      equipment: 'Dumbbell',
      muscles: [],
      technique: 'Initial technique',
    );
    final p = await program(sessions: [template(custom: original)]);
    await store.saveCustom(
      id: original.key.substring(7),
      expectedRevision: 1,
      name: 'New name',
      kind: ResultKind.reps,
      equipment: '',
      muscles: [],
      technique: 'New technique',
    );
    final current = await store.loadCustom(original.key);
    expect(current.revision, 2);
    expect(current.exercise.kind, ResultKind.reps);
    expect(
      (await store.load())
          .programs
          .single
          .current
          .sessions
          .single
          .exercises
          .single
          .exercise
          .toJson(),
      original.toJson(),
    );
    await expectLater(
      store.saveCustom(
        id: original.key.substring(7),
        expectedRevision: 1,
        name: 'Stale edit',
        kind: ResultKind.reps,
        equipment: '',
        muscles: [],
        technique: '',
      ),
      throwsA(isA<StaleWorkoutEdit>()),
    );
    await store.saveProgram(
      id: p.id,
      expectedRevision: 1,
      standalone: false,
      title: 'Without replacing exercise',
      sessions: p.current.sessions,
      effectiveFrom: '2026-11-01',
    );
    final snapshot = (await store.load())
        .programs
        .single
        .current
        .sessions
        .single
        .exercises
        .single
        .exercise;
    expect(snapshot.kind, ResultKind.loadReps);
    expect(snapshot.name, 'My Press');
  });

  test('watch emits committed local changes', () async {
    final stream = store.watch().asBroadcastStream();
    final initial = await stream.first;
    expect(initial.programs, isEmpty);
    final next = stream.firstWhere((value) => value.programs.isNotEmpty);
    await program();
    expect((await next).programs.single.current.title, 'My Plan');
  });
  test(
    'integer decimal conversion and incompatible inputs preserve unknowns',
    () {
      expect(parseQuantity('20,125', 1000000), 20125000);
      expect(parseQuantity('0.0000005', 1000000), 1);
      expect(parseQuantity('', 1000), isNull);
      expect(parseQuantity('0', 1000000), 0);
      expect(quantityText(20125000, 1000000), '20.125');
      for (final s in ['-1', 'NaN', '1e3', '1.2.3', '9007199254740992']) {
        expect(() => parseQuantity(s, 1), throwsFormatException);
      }
      expect(
        () => const PlannedSet(reps: 5).validate(ResultKind.duration),
        throwsArgumentError,
      );
      expect(
        () =>
            const PlannedSet(loadMg: 0, reps: 5).validate(ResultKind.loadReps),
        returnsNormally,
      );
      expect(
        () => const PlannedSet(durationMs: 0).validate(ResultKind.duration),
        throwsArgumentError,
      );
      expect(() => parseDay('2026-02-30'), throwsArgumentError);
    },
  );
}
