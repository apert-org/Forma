import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart' hide WorkoutProgram;
import 'package:forma/features/onboarding/data/onboarding_store.dart';
import 'package:forma/features/settings/data/settings_store.dart';
import 'package:forma/features/settings/domain/settings_preferences.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/workouts/data/workout_store.dart';
import 'package:forma/features/workouts/domain/exercise.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

import '../../core/database/app_database_test.dart'
    show FixedClock, SequenceIds;

void main() {
  late Directory directory;
  late File file;
  late AppDatabase db;
  late WorkoutStore store;
  late SequenceIds ids;
  late String owner;
  final clock = FixedClock();
  final catalog = ExerciseCatalog.decode(
    File('assets/exercises/catalog.json').readAsStringSync(),
  );
  const startTime = DeviceTime(1793534400000, 1000, 'boot');
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('forma_session_');
    file = File('${directory.path}/session.sqlite');
    db = AppDatabase(NativeDatabase(file));
    ids = SequenceIds();
    owner = 'account';
    store = WorkoutStore(db, clock, ids, catalog);
  });
  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });
  Future<WorkoutProgram> create({
    List<ResultKind> kinds = const [ResultKind.loadReps, ResultKind.reps],
  }) async {
    final exercises = <Prescription>[];
    for (final kind in kinds) {
      final exercise = await store.saveCustom(
        expectedRevision: 0,
        name: kind.name,
        kind: kind,
        equipment: '',
        muscles: [],
        technique: 'Technique',
      );
      exercises.add(
        Prescription(
          id: ids.next(),
          exercise: exercise,
          sets: [const PlannedSet(), const PlannedSet()],
          restMs: 60000,
        ),
      );
    }
    return store.saveProgram(
      expectedRevision: 0,
      standalone: true,
      title: 'Plan',
      effectiveFrom: '2026-11-01',
      sessions: [
        SessionTemplate(id: ids.next(), title: 'Session', exercises: exercises),
      ],
    );
  }

  Future<WorkoutStart> start(WorkoutProgram p) => store.start(
    programId: p.id,
    templateId: p.current.sessions.single.id,
    day: '2026-11-01',
    zoneId: 'Europe/Moscow',
    offsetMinutes: 180,
    time: startTime,
  );
  Future<int> intents() async => 0;
  Future<void> reopen() async {
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = WorkoutStore(db, clock, ids, catalog);
  }

  test('offline confirmation, lost response retry, restart and completion keep only confirmed facts', () async {
    final p = await create();
    final s = await start(p);
    final ex = s.template.exercises.first;
    const actual = PlannedSet(reps: 8, loadMg: 21250000);
    final results = await Future.wait(
      List.generate(
        2,
        (_) => store.completeSet(
          sessionId: s.id,
          exerciseId: ex.id,
          position: 0,
          actual: actual,
          expectedRevision: 0,
          time: startTime,
        ),
      ),
    );
    expect(results.map((r) => r.id).toSet(), hasLength(1));
    await reopen();
    final data = await store.load();
    expect(data.active!.id, s.id);
    expect(data.completedSets, hasLength(1));
    expect(data.completedSets.single.actual.toJson(), actual.toJson());
    expect(
      data.completedSets.single.planned.toJson(),
      const PlannedSet().toJson(),
    );
    expect(
      data.deviceState!.remaining(
        const DeviceTime(1793534410000, 11000, 'boot'),
      ),
      50000,
    );
    final done = await store.finish(
      data.active!,
      const DeviceTime(1793534430000, 31000, 'boot'),
      note: 'Note',
      difficulty: 'normal',
    );
    expect(done.status, 'partial');
    expect(done.activeDurationMs, 30000);
    await reopen();
    final history = await store.load();
    expect(history.active, isNull);
    expect(history.completedSets, isEmpty);
    expect(history.historySets.single.id, results.first.id);
    expect(
      calculateMonthlyVolume(history, now: DateTime(2026, 11)).tonnageKg,
      170,
    );
    expect(calculatePersonalRecords(history).single.metric, '21.25 × 8');
    expect((await store.load()).active, isNull);
    expect((await store.sessionFacts(s.id)), hasLength(1));
    final count = await intents();
    await store.finish(data.active!, startTime);
    expect(await intents(), count);
    final next = await start(p);
    final nextData = await store.load();
    expect(next.id, isNot(s.id));
    expect(nextData.completedSets, isEmpty);
    expect(
      nextData
          .previousSets[setSlot(next.template.exercises.first.id, 0)]!
          .actual
          .loadMg,
      21250000,
    );
    expect(
      nextData.previousSets[setSlot(next.template.exercises.first.id, 1)],
      isNull,
    );
  });
  test('all five result kinds preserve precision, unknown load and required fields', () async {
    final s = await start(await create(kinds: ResultKind.values));
    const actuals = [
      PlannedSet(reps: 8),
      PlannedSet(reps: 12),
      PlannedSet(durationMs: 31250),
      PlannedSet(durationMs: 120500, distanceMm: 1520500),
      PlannedSet(reps: 6, assistanceMg: 1250000),
    ];
    for (var i = 0; i < ResultKind.values.length; i++) {
      final p = s.template.exercises[i];
      await expectLater(
        store.completeSet(
          sessionId: s.id,
          exerciseId: p.id,
          position: 0,
          actual: const PlannedSet(),
          expectedRevision: 0,
        ),
        throwsArgumentError,
      );
      await store.completeSet(
        sessionId: s.id,
        exerciseId: p.id,
        position: 0,
        actual: actuals[i],
        expectedRevision: 0,
      );
    }
    await expectLater(
      store.completeSet(
        sessionId: s.id,
        exerciseId: s.template.exercises.first.id,
        position: 1,
        actual: const PlannedSet(reps: 0),
        expectedRevision: 0,
      ),
      throwsArgumentError,
    );
    await expectLater(
      store.completeSet(
        sessionId: s.id,
        exerciseId: s.template.exercises.last.id,
        position: 1,
        actual: const PlannedSet(reps: 8),
        expectedRevision: 0,
      ),
      throwsArgumentError,
    );
    await reopen();
    final facts = (await store.load()).completedSets;
    expect(facts, hasLength(5));
    for (var i = 0; i < facts.length; i++) {
      expect(facts[i].actual.toJson(), actuals[i].toJson());
    }
    expect(facts.first.incompleteLoad, isTrue);
    expect(facts.first.actual.loadMg, isNull);
    final same = await store.completeSet(
      sessionId: s.id,
      exerciseId: s.template.exercises.first.id,
      position: 0,
      actual: actuals.first,
      expectedRevision: 0,
    );
    expect(same.localRevision, 1);
    await store.completeSet(
      sessionId: s.id,
      exerciseId: s.template.exercises.first.id,
      position: 0,
      actual: const PlannedSet(reps: 8, loadMg: 0),
      expectedRevision: 1,
    );
    await expectLater(
      store.completeSet(
        sessionId: s.id,
        exerciseId: s.template.exercises.first.id,
        position: 0,
        actual: const PlannedSet(reps: 9),
        expectedRevision: 1,
      ),
      throwsA(isA<StaleWorkoutEdit>()),
    );
    expect((await store.load()).completedSets.first.actual.loadMg, 0);
  });
  test('rest survives pause, resume, process restart and wall clock jumps without UI ticks', () async {
    final s = await start(await create());
    final ex = s.template.exercises.first;
    await store.completeSet(
      sessionId: s.id,
      exerciseId: ex.id,
      position: 0,
      actual: const PlannedSet(reps: 8),
      expectedRevision: 0,
      time: startTime,
    );
    final before = await intents();
    const forwardWall = DeviceTime(1793541610000, 11000, 'boot');
    expect((await store.deviceState(s.id))!.remaining(forwardWall), 50000);
    await store.updateDevice(s.id, forwardWall, state: 'paused');
    await reopen();
    final paused = (await store.deviceState(s.id))!;
    expect(
      paused.remaining(const DeviceTime(1793500000000, 90000, 'boot')),
      50000,
    );
    await store.updateDevice(
      s.id,
      const DeviceTime(1793500000000, 90000, 'boot'),
      state: 'running',
    );
    final running = (await store.deviceState(s.id))!;
    expect(
      running.remaining(const DeviceTime(1793500001000, 91000, 'boot')),
      49000,
    );
    expect(
      running.remaining(const DeviceTime(1793500100000, 190000, 'boot')),
      0,
    );
    expect(
      running.remaining(const DeviceTime(1793500025000, 100, 'new-boot')),
      25000,
    );
    expect(await intents(), before);
    await store.updateDevice(
      s.id,
      forwardWall,
      state: 'idle',
      remaining: 0,
      sound: false,
      vibration: false,
    );
    expect((await store.deviceState(s.id))!.sound, isFalse);
  });
  test('session edits keep source and confirmed facts; future change requires explicit choice and rejects stale source', () async {
    final program = await create();
    final s = await start(program);
    final ex = s.template.exercises.first;
    await store.completeSet(
      sessionId: s.id,
      exerciseId: ex.id,
      position: 0,
      actual: const PlannedSet(reps: 8),
      expectedRevision: 0,
    );
    await store.changeSession(s, action: 'add_set', exerciseId: ex.id);
    var active = (await store.load()).active!;
    expect(active.template.exercises.first.sets, hasLength(3));
    expect(active.originalTemplate!.exercises.first.sets, hasLength(2));
    await expectLater(
      store.changeSession(s, action: 'skip', exerciseId: ex.id),
      throwsA(isA<StaleWorkoutEdit>()),
    );
    await store.changeSession(
      active,
      action: 'replace',
      exerciseId: ex.id,
      replacement: s.template.exercises.last.exercise,
    );
    active = (await store.load()).active!;
    expect(active.skippedExerciseIds, contains(ex.id));
    expect((await store.load()).completedSets.single.actual.reps, 8);
    await store.changeSession(
      active,
      action: 'up',
      exerciseId: active.template.exercises.last.id,
    );
    active = (await store.load()).active!;
    await store.finish(active, startTime);
    expect((await store.load()).programs.single.toJson(), program.toJson());
    final next = await start(program);
    await store.changeSession(
      next,
      action: 'add_set',
      exerciseId: next.template.exercises.first.id,
    );
    active = (await store.load()).active!;
    await store.finish(
      active,
      startTime,
      saveToProgram: true,
      effectiveFrom: '2026-11-01',
    );
    final changed = (await store.load()).programs.single;
    expect(changed.current.sessions.single.exercises.first.sets, hasLength(3));
    expect(changed.revisions.first.toJson(), program.current.toJson());
    final third = await start(changed);
    await store.saveProgram(
      id: changed.id,
      expectedRevision: changed.localRevision,
      standalone: true,
      title: 'New version',
      sessions: changed.current.sessions,
      effectiveFrom: '2026-11-01',
    );
    await expectLater(
      store.finish(
        third,
        startTime,
        saveToProgram: true,
        effectiveFrom: '2026-11-01',
      ),
      throwsA(isA<StaleWorkoutEdit>()),
    );
    expect((await store.load()).active!.id, third.id);
    await store.finish(third, startTime);
  });
  test('completed scheduled day cannot start twice and rest preferences carry into the next session', () async {
    final p = await create();
    final template = p.current.sessions.single;
    final scheduled = await store.saveProgram(
      expectedRevision: 0,
      standalone: false,
      title: 'Week',
      effectiveFrom: '2026-11-01',
      sessions: [
        SessionTemplate(
          id: ids.next(),
          title: 'Sunday',
          weekdays: [7],
          exercises: template.exercises,
        ),
      ],
    );
    await store.selectProgram(scheduled.id);
    final occurrence = (await store.load()).onDay('2026-11-01').single;
    final session = await store.start(
      programId: scheduled.id,
      templateId: occurrence.template.id,
      day: occurrence.day,
      zoneId: 'Europe/Moscow',
      offsetMinutes: 180,
      occurrence: occurrence,
      time: startTime,
    );
    await store.updateDevice(
      session.id,
      startTime,
      sound: false,
      vibration: false,
    );
    await store.finish(session, startTime);
    expect(
      (await store.load()).onDay(occurrence.day).single.status,
      'completed',
    );
    await expectLater(
      store.start(
        programId: scheduled.id,
        templateId: occurrence.template.id,
        day: occurrence.day,
        zoneId: 'Europe/Moscow',
        offsetMinutes: 180,
        occurrence: occurrence,
      ),
      throwsA(isA<StaleWorkoutEdit>()),
    );
    final next = await start(p);
    expect((await store.deviceState(next.id))!.sound, isFalse);
    expect((await store.deviceState(next.id))!.vibration, isFalse);
  });

  test('timer settings preserve appearance and changes to appearance preserve timer permission', () async {
    final settings = SettingsStore(db, owner);
    await settings.save(
      const SettingsPreferences(theme: AppThemePreference.light),
    );
    await store.saveRestPreferences(
      sound: false,
      vibration: true,
      notifications: false,
      time: startTime,
    );
    expect((await settings.load()).theme, AppThemePreference.light);
    await settings.save(
      const SettingsPreferences(theme: AppThemePreference.dark),
    );
    expect((await store.restPreferences()).notifications, isFalse);
    await store.saveRestPreferences(
      sound: false,
      vibration: true,
      notifications: true,
      time: startTime,
    );
    await settings.save(
      const SettingsPreferences(theme: AppThemePreference.light),
    );
    expect((await store.restPreferences()).notifications, isTrue);
  });
  test(
    'setup draft with no body weight survives process restart and is private',
    () async {
      final draft = {
        'step': 1,
        'completed': false,
        'goal': 'routine',
        'experience': 'beginner',
        'place': 'home',
        'days': [1, 3],
        'equipment': ['bodyweight'],
        'minutes': 30,
        'weight_text': '',
        'target_text': '',
      };
      await OnboardingStore(db, clock, owner).save(draft);
      await reopen();
      expect(
        jsonEncode(await OnboardingStore(db, clock, owner).load()),
        jsonEncode(draft),
      );
      await OnboardingStore(
        db,
        clock,
        owner,
      ).save({...draft, 'step': 2, 'completed': true});
      expect(
        (await OnboardingStore(db, clock, owner).load())!['weight_text'],
        '',
      );
    },
  );
  test('explicit session draft commits order, targets and fact edits together; failure rolls back every write', () async {
    final p = await create();
    final s = await start(p);
    final first = s.template.exercises.first,
        second = s.template.exercises.last;
    await store.completeSet(
      sessionId: s.id,
      exerciseId: first.id,
      position: 0,
      actual: const PlannedSet(reps: 8, loadMg: 20000000),
      expectedRevision: 0,
    );
    final facts = await store.sessionFacts(s.id);
    final changed = SessionTemplate(
      id: s.template.id,
      title: 'Edited',
      exercises: [
        second,
        Prescription(
          id: first.id,
          exercise: first.exercise,
          sets: [const PlannedSet(reps: 9, loadMg: 22500000), first.sets.last],
          restMs: first.restMs,
        ),
      ],
    );
    await store.saveSessionDraft(s, changed, facts);
    await reopen();
    final updated = await store.load();
    expect(updated.active!.template.title, 'Edited');
    expect(updated.active!.template.exercises.first.id, second.id);
    expect(updated.completedSets.single.actual.loadMg, 22500000);
    expect(updated.completedSets.single.planned.loadMg, isNull);
    expect(updated.programs.single.current.title, p.current.title);
    await expectLater(
      store.saveSessionDraft(s, changed, facts),
      throwsA(isA<StaleWorkoutEdit>()),
    );
  });
  test('session draft detects changed facts, cannot remove a confirmed slot and preserves removed exercise facts', () async {
    final p = await create();
    final s = await start(p);
    final first = s.template.exercises.first;
    final blank = await store.sessionFacts(s.id);
    await store.completeSet(
      sessionId: s.id,
      exerciseId: first.id,
      position: 1,
      actual: const PlannedSet(reps: 8, loadMg: 20000000),
      expectedRevision: 0,
    );
    await expectLater(
      store.saveSessionDraft(s, s.template, blank),
      throwsA(isA<StaleWorkoutEdit>()),
    );
    final facts = await store.sessionFacts(s.id);
    await expectLater(
      store.saveSessionDraft(
        s,
        SessionTemplate(
          id: s.template.id,
          title: s.template.title,
          exercises: [
            Prescription(
              id: first.id,
              exercise: first.exercise,
              sets: [const PlannedSet()],
            ),
          ],
        ),
        facts,
      ),
      throwsArgumentError,
    );
    await store.saveSessionDraft(
      s,
      SessionTemplate(
        id: s.template.id,
        title: s.template.title,
        exercises: [s.template.exercises.last],
      ),
      facts,
    );
    final updated = await store.load();
    expect(updated.active!.skippedExerciseIds, contains(first.id));
    expect(updated.completedSets.single.id, facts.single.id);
  });
  test('local rest preferences persist before first workout and remain isolated on reopen', () async {
    await store.saveRestPreferences(
      sound: false,
      vibration: false,
      notifications: false,
      time: startTime,
    );
    await reopen();
    expect((await store.restPreferences()).sound, isFalse);
    final p = await create();
    final s = await start(p);
    expect((await store.deviceState(s.id))!.sound, isFalse);
    await store.saveRestPreferences(
      sound: true,
      vibration: false,
      notifications: false,
      time: startTime,
    );
    expect((await store.deviceState(s.id))!.sound, isTrue);
  });
  test(
    'tonnage distinguishes unknown load, explicit zero and assisted exercise',
    () {
      CompletedWorkoutSet fact(
        int? load, {
        ResultKind kind = ResultKind.loadReps,
      }) => CompletedWorkoutSet(
        id: 'fact',
        sessionId: 'session',
        exerciseId: 'exercise',
        position: 0,
        exercise: ExerciseSnapshot(
          key: 'custom:test',
          name: 'Test',
          kind: kind,
        ),
        actual: PlannedSet(reps: 8, loadMg: load),
        planned: const PlannedSet(),
        completedAt: 'now',
        localRevision: 1,
      );
      expect(workoutTonnage([]), isNull);
      expect(workoutTonnage([fact(null)]), isNull);
      expect(workoutTonnage([fact(0)]), 0);
      expect(workoutTonnage([fact(20000000), fact(null)]), 160000000);
      expect(
        workoutTonnage([fact(null, kind: ResultKind.assistedReps)]),
        isNull,
      );
    },
  );
}
