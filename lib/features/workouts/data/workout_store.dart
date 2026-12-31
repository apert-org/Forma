import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart'
    hide WorkoutProgram, WorkoutDeviceState;
import '../../../core/identity/id_generator.dart';
import '../../../core/time/clock.dart';
import '../domain/workout_plan.dart';
import 'exercise_catalog.dart';

class WorkoutStore {
  WorkoutStore(this.db, this.clock, this.ids, this.catalog);
  final ExerciseCatalog catalog;
  final AppDatabase db;
  final Clock clock;
  final IdGenerator ids;

  Future<List<QueryRow>> _rows(String table) =>
      db.customSelect('SELECT * FROM $table WHERE deleted_at IS NULL').get();

  Future<QueryRow?> _row(String table, String id) => db
      .customSelect(
        'SELECT * FROM $table WHERE id = ? AND deleted_at IS NULL',
        variables: [Variable(id)],
      )
      .getSingleOrNull();

  Future<List<QueryRow>> _sessionSetRows(String sessionId) => db
      .customSelect(
        'SELECT * FROM workout_sets WHERE session_id = ? AND deleted_at IS NULL',
        variables: [Variable(sessionId)],
      )
      .get();

  Json _payload(QueryRow r) => jsonDecode(r.read<String>('payload')) as Json;

  Future<void> _put(
    String table,
    String id,
    Json payload, {
    int? expected,
    Map<String, Object> insertFields = const {},
  }) async {
    final existing = await _row(table, id);
    if (expected != null &&
        (existing?.readNullable<int>('local_revision') ?? 0) != expected) {
      throw StaleWorkoutEdit();
    }
    final revision = (existing?.readNullable<int>('local_revision') ?? 0) + 1;
    final timestamp = clock.timestampUtc();
    final fields = {
      'id': id,
      'payload': jsonEncode(payload),
      'created_at': existing?.readNullable<String>('created_at') ?? timestamp,
      'updated_at': timestamp,
      'local_revision': revision,
      ...insertFields,
    };
    await db.customStatement(
      'INSERT INTO $table (${fields.keys.join(',')}) VALUES (${List.filled(fields.length, '?').join(',')}) ON CONFLICT(id) DO UPDATE SET payload = excluded.payload, updated_at = excluded.updated_at, local_revision = excluded.local_revision, deleted_at = NULL',
      fields.values.toList(),
    );
  }

  Stream<WorkoutLibrary> watch() => db
      .customSelect(
        // Drift caches watch queries by SQL, not readsFrom. Keep this distinct
        // from nutrition's invalidation query so both table sets stay observed.
        'SELECT 1 AS workout_library_change',
        readsFrom: {
          db.workoutPrograms,
          db.workoutCustomExercises,
          db.workoutOccurrences,
          db.workoutSessions,
          db.workoutSelection,
          db.workoutFavorites,
          db.workoutSets,
        },
      )
      .watch()
      .asyncMap((_) => load());

  Stream<WorkoutDeviceState?> watchDeviceState(String sessionId) => db
      .customSelect(
        // Distinct SQL keeps Drift's watch cache separate from workoutLibrary.
        'SELECT payload AS device_state_payload FROM workout_device_state WHERE session_id = ?',
        variables: [Variable(sessionId)],
        readsFrom: {db.workoutDeviceState},
      )
      .watchSingleOrNull()
      .map(
        (row) => row == null
            ? null
            : WorkoutDeviceState.fromJson(
                jsonDecode(row.read<String>('device_state_payload')) as Json,
              ),
      );

  Future<WorkoutLibrary> load() => db.transaction(() async {
    final programs = await _rows('workout_programs');
    final custom = await _rows('workout_custom_exercises');
    final favorites = await _rows('workout_favorites');
    final exceptions = await _rows('workout_occurrences');
    final sessions = await _rows('workout_sessions');
    final selection = (await _rows('workout_selection')).firstOrNull;
    final starts = <WorkoutStart>[];
    WorkoutStart? active;
    for (final r in sessions) {
      final payload = _payload(r);
      final start = WorkoutStart.fromJson(
        payload,
        r.read<int>('local_revision'),
      );
      starts.add(start);
      if (active == null && payload['status'] == 'active') {
        active = start;
      }
    }
    final sessionIds = {for (final s in starts) s.id};
    final facts = <CompletedWorkoutSet>[];
    final completedSets = <CompletedWorkoutSet>[];
    final historySets = <CompletedWorkoutSet>[];
    final activeId = active?.id;
    for (final r in await _rows('workout_sets')) {
      final sessionId = r.read<String>('session_id');
      if (!sessionIds.contains(sessionId)) continue;
      final fact = CompletedWorkoutSet.fromJson(
        _payload(r),
        r.read<int>('local_revision'),
      );
      facts.add(fact);
      if (activeId != null && sessionId == activeId) {
        completedSets.add(fact);
      } else {
        historySets.add(fact);
      }
    }
    final previous = active == null
        ? const <String, CompletedWorkoutSet>{}
        : _computePreviousSets(active, starts, facts);
    final history = starts.where((s) => s.status != 'active').toList()
      ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    return WorkoutLibrary(
      favorites: favorites
          .map(_payload)
          .where((p) => p['selected'] == true)
          .map((p) => p['exercise_key'] as String)
          .toSet(),
      programs: programs
          .map(
            (r) => WorkoutProgram.fromJson(
              _payload(r),
              r.read<int>('local_revision'),
            ),
          )
          .toList(),
      customExercises: custom
          .map((r) => ExerciseSnapshot.fromJson(_payload(r)))
          .toList(),
      exceptions: exceptions
          .map((r) => PlannedOccurrence.fromJson(_payload(r)))
          .toList(),
      selectedProgramId: selection == null
          ? null
          : _payload(selection)['program_id'] as String?,
      history: history,
      deviceState: active == null ? null : await deviceState(active.id),
      active: active,
      completedSets: completedSets,
      historySets: historySets,
      previousSets: previous,
    );
  });

  static Map<String, CompletedWorkoutSet> _computePreviousSets(
    WorkoutStart active,
    List<WorkoutStart> starts,
    List<CompletedWorkoutSet> facts,
  ) {
    final earlier =
        starts
            .where(
              (s) =>
                  s.id != active.id &&
                  s.startedAt.compareTo(active.startedAt) <= 0,
            )
            .toList()
          ..sort((a, b) {
            final time = b.startedAt.compareTo(a.startedAt);
            return time == 0 ? b.id.compareTo(a.id) : time;
          });
    if (earlier.isEmpty) return const {};

    final rankBySession = <String, int>{
      for (var i = 0; i < earlier.length; i++) earlier[i].id: i,
    };
    final bestByKey =
        <
          ({String key, ResultKind kind, String equipment, int position}),
          ({int rank, CompletedWorkoutSet fact})
        >{};

    for (final fact in facts) {
      final rank = rankBySession[fact.sessionId];
      if (rank == null) continue;
      final slotKey = (
        key: fact.exercise.key,
        kind: fact.exercise.kind,
        equipment: fact.exercise.equipment,
        position: fact.position,
      );
      final current = bestByKey[slotKey];
      if (current == null ||
          rank < current.rank ||
          (rank == current.rank &&
              (fact.completedAt.compareTo(current.fact.completedAt) > 0 ||
                  (fact.completedAt == current.fact.completedAt &&
                      fact.id.compareTo(current.fact.id) > 0)))) {
        bestByKey[slotKey] = (rank: rank, fact: fact);
      }
    }

    final previous = <String, CompletedWorkoutSet>{};
    for (final p in active.template.exercises) {
      for (var i = 0; i < p.sets.length; i++) {
        final match =
            bestByKey[(
              key: p.exercise.key,
              kind: p.exercise.kind,
              equipment: p.exercise.equipment,
              position: i,
            )];
        if (match != null) {
          previous[setSlot(p.id, i)] = match.fact;
        }
      }
    }
    return previous;
  }

  /// Repeated delivery of a confirmation is a no-op. Edits use a revision check.
  Future<CompletedWorkoutSet> completeSet({
    required String sessionId,
    required String exerciseId,
    required int position,
    required PlannedSet actual,
    required int expectedRevision,
    DeviceTime? time,
  }) => db.transaction(() async {
    final sessionRow = await _row('workout_sessions', sessionId);
    if (sessionRow == null || _payload(sessionRow)['status'] != 'active') {
      throw StateError('Active session unavailable');
    }
    final session = WorkoutStart.fromJson(_payload(sessionRow));
    final prescription = session.template.exercises
        .where((p) => p.id == exerciseId)
        .firstOrNull;
    if (prescription == null ||
        session.skippedExerciseIds.contains(exerciseId) ||
        position < 0 ||
        position >= prescription.sets.length) {
      throw ArgumentError('Set unavailable');
    }
    validateActual(actual, prescription.exercise.kind);
    final row = await db
        .customSelect(
          'SELECT * FROM workout_sets WHERE session_id = ? AND exercise_id = ? AND position = ? AND deleted_at IS NULL',
          variables: [
            Variable(sessionId),
            Variable(exerciseId),
            Variable(position),
          ],
        )
        .getSingleOrNull();
    final old = row == null
        ? null
        : CompletedWorkoutSet.fromJson(
            _payload(row),
            row.read<int>('local_revision'),
          );
    if (old != null && old.actual == actual) {
      return old;
    }
    if ((old?.localRevision ?? 0) != expectedRevision) throw StaleWorkoutEdit();
    final fact = CompletedWorkoutSet(
      id: old?.id ?? ids.next(),
      sessionId: sessionId,
      exerciseId: exerciseId,
      position: position,
      exercise: prescription.exercise,
      actual: actual,
      planned: prescription.sets[position],
      completedAt: old?.completedAt ?? clock.timestampUtc(),
      localRevision: expectedRevision + 1,
    );
    await _put(
      'workout_sets',
      fact.id,
      fact.toJson(),
      expected: expectedRevision,
      insertFields: {
        'session_id': sessionId,
        'exercise_id': exerciseId,
        'position': position,
      },
    );
    if (time != null) {
      final device =
          await deviceState(sessionId) ??
          WorkoutDeviceState(sessionId: sessionId, anchor: time);
      await _saveDevice(
        old == null && (prescription.restMs ?? 0) > 0
            ? device.update(
                time,
                state: 'running',
                remaining: prescription.restMs,
                restSetId: fact.id,
              )
            : device.update(time),
      );
    }
    db.notifyUpdates({
      TableUpdate.onTable(db.workoutSets),
      TableUpdate.onTable(db.workoutDeviceState),
    });
    return fact;
  });

  /// Retract a confirmed fact, preserving its tombstone and a durable delete.
  Future<void> undoSet(CompletedWorkoutSet expected, DeviceTime time) =>
      db.transaction(() async {
        final session = await _row('workout_sessions', expected.sessionId);
        if (session == null || _payload(session)['status'] != 'active') {
          throw StaleWorkoutEdit();
        }
        final row = await db
            .customSelect(
              'SELECT * FROM workout_sets WHERE id = ?',
              variables: [Variable(expected.id)],
            )
            .getSingleOrNull();
        if (row == null ||
            row.read<String>('session_id') != expected.sessionId) {
          throw StaleWorkoutEdit();
        }
        if (row.readNullable<String>('deleted_at') != null) {
          return;
        }
        if (row.read<int>('local_revision') != expected.localRevision) {
          throw StaleWorkoutEdit();
        }
        final latest = await db
            .customSelect(
              r"SELECT id FROM workout_sets WHERE session_id = ? AND deleted_at IS NULL ORDER BY json_extract(payload, '$.completed_at') DESC, id DESC LIMIT 1",
              variables: [Variable(expected.sessionId)],
            )
            .getSingleOrNull();
        final timestamp = clock.timestampUtc();
        await db.customStatement(
          'UPDATE workout_sets SET deleted_at = ?, updated_at = ?, local_revision = local_revision + 1 WHERE id = ?',
          [timestamp, timestamp, expected.id],
        );
        final device = await deviceState(expected.sessionId);
        // Only clear the rest timer if this set still owns it.
        if (device != null &&
            (device.restSetId == expected.id ||
                (device.restSetId == null &&
                    latest?.read<String>('id') == expected.id))) {
          await _saveDevice(device.update(time, state: 'idle', remaining: 0));
        }
        db.notifyUpdates({
          TableUpdate.onTable(db.workoutSets),
          TableUpdate.onTable(db.workoutDeviceState),
        });
      });

  Future<WorkoutDeviceState?> deviceState(String sessionId) async {
    if (await _row('workout_sessions', sessionId) == null) return null;
    final row = await db
        .customSelect(
          'SELECT payload FROM workout_device_state WHERE session_id = ?',
          variables: [Variable(sessionId)],
        )
        .getSingleOrNull();
    return row == null ? null : WorkoutDeviceState.fromJson(_payload(row));
  }

  Future<void> _saveDevice(WorkoutDeviceState state) => db.customStatement(
    'INSERT INTO workout_device_state (session_id,payload) VALUES (?,?) ON CONFLICT(session_id) DO UPDATE SET payload = excluded.payload',
    [state.sessionId, jsonEncode(state.toJson())],
  );

  Future<void> updateDevice(
    String sessionId,
    DeviceTime now, {
    String? state,
    int? remaining,
    bool? sound,
    bool? vibration,
    bool? notifications,
  }) => db.transaction(() async {
    final row = await _row('workout_sessions', sessionId);
    if (row == null || _payload(row)['status'] != 'active') {
      throw StateError('Active session unavailable');
    }
    if (remaining != null && (remaining < 0 || remaining > 86400000)) {
      throw ArgumentError('Invalid timer');
    }
    if (state != null &&
        !['idle', 'running', 'paused', 'finished'].contains(state)) {
      throw ArgumentError('Invalid timer state');
    }
    final old =
        await deviceState(sessionId) ??
        WorkoutDeviceState(sessionId: sessionId, anchor: now);
    await _saveDevice(
      old.update(
        now,
        state: state,
        remaining: remaining,
        sound: sound,
        vibration: vibration,
        notifications: notifications,
      ),
    );
    if (sound != null || vibration != null || notifications != null) {
      final previous = await db
          .customSelect(
            'SELECT payload FROM workout_rest_preferences WHERE id = ?',
            variables: [Variable('default')],
          )
          .getSingleOrNull();
      await db.customStatement(
        'INSERT INTO workout_rest_preferences(id,payload) VALUES (?,?) ON CONFLICT(id) DO UPDATE SET payload = excluded.payload',
        [
          'default',
          jsonEncode({
            if (previous != null) ..._payload(previous),
            'sound': sound ?? old.sound,
            'vibration': vibration ?? old.vibration,
            'notifications': notifications ?? old.notifications,
          }),
        ],
      );
      db.notifyUpdates({TableUpdate.onTable(db.workoutRestPreferences)});
    }
    db.notifyUpdates({TableUpdate.onTable(db.workoutDeviceState)});
  });

  Future<WorkoutStart> _activeSession(String id, int expected) async {
    final row = await _row('workout_sessions', id);
    if (row == null || _payload(row)['status'] != 'active') {
      throw StateError('Active session unavailable');
    }
    if (row.read<int>('local_revision') != expected) throw StaleWorkoutEdit();
    return WorkoutStart.fromJson(_payload(row), expected);
  }

  Future<void> changeSession(
    WorkoutStart expected, {
    required String action,
    required String exerciseId,
    ExerciseSnapshot? replacement,
  }) => db.transaction(() async {
    final session = await _activeSession(expected.id, expected.localRevision);
    final exercises = [...session.template.exercises];
    final index = exercises.indexWhere((p) => p.id == exerciseId);
    if (index < 0) throw ArgumentError('Exercise unavailable');
    final p = exercises[index];
    final skipped = [...session.skippedExerciseIds];
    switch (action) {
      case 'up':
        if (index == 0) return;
        exercises.insert(index - 1, exercises.removeAt(index));
      case 'down':
        if (index == exercises.length - 1) return;
        exercises.insert(index + 1, exercises.removeAt(index));
      case 'skip':
        if (skipped.contains(p.id)) return;
        skipped.add(p.id);
      case 'restore':
        skipped.remove(p.id);
      case 'add_set':
        if (p.sets.length >= 100) throw ArgumentError('Too many sets');
        exercises[index] = Prescription(
          id: p.id,
          exercise: p.exercise,
          sets: [...p.sets, p.sets.last],
          restMs: p.restMs,
          stepKind: p.stepKind,
        );
      case 'replace':
        if (replacement == null) throw ArgumentError('Replacement required');
        final next = Prescription(
          id: ids.next(),
          exercise: replacement,
          sets: List.filled(p.sets.length, const PlannedSet()),
          restMs: p.restMs,
          stepKind: p.stepKind,
        );
        await _validateReferences([
          SessionTemplate(
            id: 'validation',
            title: 'validation',
            exercises: [next],
          ),
        ]);
        if (!skipped.contains(p.id)) skipped.add(p.id);
        exercises.insert(index + 1, next);
      default:
        throw ArgumentError('Unknown session operation');
    }
    final payload = session.toJson();
    payload['template'] = SessionTemplate(
      id: session.template.id,
      title: session.template.title,
      exercises: exercises,
      weekdays: session.template.weekdays,
    ).toJson();
    payload['skipped_exercise_ids'] = skipped;
    await _put(
      'workout_sessions',
      session.id,
      payload,
      expected: session.localRevision,
    );
    db.notifyUpdates({TableUpdate.onTable(db.workoutSessions)});
  });

  /// Apply the entire explicit edit atomically, including edits of confirmed facts.
  Future<void> saveSessionDraft(
    WorkoutStart expected,
    SessionTemplate draft,
    List<CompletedWorkoutSet> expectedFacts,
  ) => db.transaction(() async {
    final session = await _activeSession(expected.id, expected.localRevision);
    if (draft.id != session.template.id) throw ArgumentError('Invalid draft');
    draft.validate();
    final existingCustomKeys = session.template.exercises
        .map((p) => p.exercise.key)
        .where((k) => k.startsWith('custom:'))
        .toSet();
    await _validateReferences([draft], allowedCustomKeys: existingCustomKeys);
    final facts = await sessionFacts(session.id);
    if (facts.length != expectedFacts.length ||
        facts.any(
          (f) => !expectedFacts.any(
            (old) => old.id == f.id && old.localRevision == f.localRevision,
          ),
        )) {
      throw StaleWorkoutEdit();
    }
    final skipped = [...session.skippedExerciseIds];
    final exercises = [...draft.exercises];
    for (final p in session.template.exercises) {
      final next = exercises.where((e) => e.id == p.id).firstOrNull;
      final completed = facts.where((f) => f.exerciseId == p.id).toList();
      if (next == null) {
        // Removing an exercise cannot erase completed sports facts.
        if (completed.isNotEmpty) {
          exercises.add(p);
          if (!skipped.contains(p.id)) skipped.add(p.id);
        }
        continue;
      }
      if (next.exercise.key != p.exercise.key ||
          next.exercise.kind != p.exercise.kind) {
        throw ArgumentError('Replacement requires a new identity');
      }
      skipped.remove(p.id);
      for (final fact in completed) {
        if (fact.position >= next.sets.length) {
          throw ArgumentError('Completed set cannot be removed');
        }
        await completeSet(
          sessionId: session.id,
          exerciseId: p.id,
          position: fact.position,
          actual: next.sets[fact.position],
          expectedRevision: fact.localRevision,
        );
      }
    }
    final payload = session.toJson();
    payload['template'] = SessionTemplate(
      id: draft.id,
      title: draft.title,
      weekdays: draft.weekdays,
      exercises: exercises,
    ).toJson();
    payload['skipped_exercise_ids'] = skipped
        .where((id) => exercises.any((p) => p.id == id))
        .toList();
    await _put(
      'workout_sessions',
      session.id,
      payload,
      expected: session.localRevision,
    );
    db.notifyUpdates({
      TableUpdate.onTable(db.workoutSessions),
      TableUpdate.onTable(db.workoutSets),
    });
  });

  Future<WorkoutStart> finish(
    WorkoutStart expected,
    DeviceTime now, {
    String? note,
    String? difficulty,
    bool saveToProgram = false,
    String? effectiveFrom,
  }) => db.transaction(() async {
    final row = await _row('workout_sessions', expected.id);
    if (row == null) throw StateError('Session unavailable');
    final session = WorkoutStart.fromJson(
      _payload(row),
      row.read<int>('local_revision'),
    );
    if (session.status != 'active') return session;
    if (session.localRevision != expected.localRevision) {
      throw StaleWorkoutEdit();
    }
    if (difficulty != null &&
        const [
              '1',
              '2',
              '3',
              '4',
              '5',
              'easy',
              'normal',
              'hard',
            ].contains(difficulty) ==
            false) {
      throw ArgumentError('Invalid difficulty');
    }
    if ((note?.length ?? 0) > 4000) throw ArgumentError('Note too long');
    final facts = (await _sessionSetRows(session.id))
        .map(
          (r) => CompletedWorkoutSet.fromJson(
            _payload(r),
            r.read<int>('local_revision'),
          ),
        )
        .toList();
    final progress = workoutSetProgress(session, facts);
    final device =
        await deviceState(session.id) ??
        WorkoutDeviceState(sessionId: session.id, anchor: now);
    final payload = session.toJson();
    payload.addAll({
      'status': progress.total > 0 && progress.completed >= progress.total
          ? 'completed'
          : 'partial',
      'ended_at': clock.timestampUtc(),
      'active_duration_ms': device.duration(now),
      'note': note?.trim().isEmpty == true ? null : note?.trim(),
      'difficulty': difficulty,
    });
    if (saveToProgram) {
      final programRow = session.programId == null
          ? null
          : await _row('workout_programs', session.programId!);
      if (programRow == null || session.sourceTemplateId == null) {
        throw StateError('Source unavailable');
      }
      final p = WorkoutProgram.fromJson(
        _payload(programRow),
        programRow.read<int>('local_revision'),
      );
      if (p.current.id != session.revisionId) throw StaleWorkoutEdit();
      final source = p.current.sessions
          .where((t) => t.id == session.sourceTemplateId)
          .firstOrNull;
      if (source == null) throw StateError('Source template unavailable');
      final changed = SessionTemplate(
        id: source.id,
        title: session.template.title,
        weekdays: source.weekdays,
        exercises: session.template.exercises
            .where((e) => !session.skippedExerciseIds.contains(e.id))
            .toList(),
      );
      if (effectiveFrom == null ||
          effectiveFrom.compareTo(p.current.effectiveFrom) < 0) {
        throw ArgumentError('Effective date required');
      }
      parseDay(effectiveFrom);
      await saveProgram(
        id: p.id,
        expectedRevision: p.localRevision,
        standalone: p.standalone,
        title: p.standalone ? session.template.title : p.current.title,
        effectiveFrom: effectiveFrom,
        sessions: p.current.sessions
            .map((t) => t.id == source.id ? changed : t)
            .toList(),
      );
    }
    await _put(
      'workout_sessions',
      session.id,
      payload,
      expected: session.localRevision,
    );
    await _saveDevice(device.update(now, state: 'idle', remaining: 0));
    db.notifyUpdates({
      TableUpdate.onTable(db.workoutSessions),
      TableUpdate.onTable(db.workoutDeviceState),
    });
    return WorkoutStart.fromJson(payload, session.localRevision + 1);
  });

  Future<List<CompletedWorkoutSet>> sessionFacts(String sessionId) async {
    if (await _row('workout_sessions', sessionId) == null) {
      throw StateError('Session unavailable');
    }
    return (await _sessionSetRows(sessionId))
        .map(
          (r) => CompletedWorkoutSet.fromJson(
            _payload(r),
            r.read<int>('local_revision'),
          ),
        )
        .toList();
  }

  Future<({bool sound, bool vibration, bool notifications})>
  restPreferences() async {
    final row = await db
        .customSelect(
          'SELECT payload FROM workout_rest_preferences WHERE id = ?',
          variables: [Variable('default')],
        )
        .getSingleOrNull();
    final value = row == null ? <String, dynamic>{} : _payload(row);
    return (
      sound: value['sound'] as bool? ?? true,
      vibration: value['vibration'] as bool? ?? true,
      notifications: value['notifications'] as bool? ?? false,
    );
  }

  Future<String?> saveRestPreferences({
    required bool sound,
    required bool vibration,
    required bool notifications,
    required DeviceTime time,
  }) => db.transaction(() async {
    final previous = await db
        .customSelect(
          'SELECT payload FROM workout_rest_preferences WHERE id = ?',
          variables: [Variable('default')],
        )
        .getSingleOrNull();
    await db.customStatement(
      'INSERT INTO workout_rest_preferences(id,payload) VALUES (?,?) ON CONFLICT(id) DO UPDATE SET payload = excluded.payload',
      [
        'default',
        jsonEncode({
          if (previous != null) ..._payload(previous),
          'sound': sound,
          'vibration': vibration,
          'notifications': notifications,
        }),
      ],
    );
    db.notifyUpdates({TableUpdate.onTable(db.workoutRestPreferences)});
    final active = (await _rows('workout_sessions'))
        .where((row) => _payload(row)['status'] == 'active')
        .firstOrNull;
    if (active != null) {
      await updateDevice(
        active.read<String>('id'),
        time,
        sound: sound,
        vibration: vibration,
        notifications: notifications,
      );
    }
    return active?.read<String>('id');
  });

  Future<void> setFavorite(String exerciseKey, bool selected) => db.transaction(
    () async {
      final exercise = exerciseKey.startsWith('custom:')
          ? await _row('workout_custom_exercises', exerciseKey.substring(7))
          : null;
      if (exerciseKey.startsWith('custom:')
          ? exercise == null
          : catalog.byId(exerciseKey) == null) {
        throw ArgumentError('Exercise unavailable');
      }
      final old = await db
          .customSelect(
            r"SELECT * FROM workout_favorites WHERE json_extract(payload, '$.exercise_key') = ?",
            variables: [Variable(exerciseKey)],
          )
          .getSingleOrNull();
      final wasDeleted = old?.readNullable<String>('deleted_at') != null;
      if ((old == null || wasDeleted) && !selected) return;
      if (old != null && !wasDeleted && _payload(old)['selected'] == selected) {
        return;
      }
      final payload = {'exercise_key': exerciseKey, 'selected': selected};
      if (old == null) {
        await _put('workout_favorites', ids.next(), payload);
      } else {
        // Reuse the unique exercise row instead of inserting a colliding key.
        await db.customStatement(
          'UPDATE workout_favorites SET payload = ?, updated_at = ?, local_revision = local_revision + 1, deleted_at = NULL WHERE id = ?',
          [jsonEncode(payload), clock.timestampUtc(), old.read<String>('id')],
        );
      }
      db.notifyUpdates({TableUpdate.onTable(db.workoutFavorites)});
    },
  );

  Future<void> _validateReferences(
    List<SessionTemplate> sessions, {
    Set<String> allowedCustomKeys = const {},
  }) async {
    for (final s in sessions) {
      s.validate();
      for (final p in s.exercises) {
        if (p.exercise.key.startsWith('custom:')) {
          if (allowedCustomKeys.contains(p.exercise.key)) continue;
          final id = p.exercise.key.substring(7);
          final own = await _row('workout_custom_exercises', id);
          if (own == null) {
            throw ArgumentError('Foreign or incompatible exercise');
          }
        } else if (catalog.byId(p.exercise.key)?.resultKind !=
            p.exercise.kind) {
          throw ArgumentError('Unknown exercise source');
        }
      }
    }
  }

  Future<WorkoutProgram> saveProgram({
    String? id,
    required int expectedRevision,
    required bool standalone,
    required String title,
    required List<SessionTemplate> sessions,
    required String effectiveFrom,
  }) => db.transaction(() async {
    parseDay(effectiveFrom);
    if (title.trim().isEmpty ||
        sessions.isEmpty ||
        sessions.map((s) => s.id).toSet().length != sessions.length ||
        (standalone && sessions.length != 1)) {
      throw ArgumentError('Invalid program');
    }
    final key = id ?? ids.next();
    final row = await _row('workout_programs', key);
    if (id != null && row == null) throw ArgumentError('Program unavailable');
    final old = row == null
        ? null
        : WorkoutProgram.fromJson(
            _payload(row),
            row.read<int>('local_revision'),
          );
    final allowedCustomKeys = old == null
        ? const <String>{}
        : old.current.sessions
              .expand((s) => s.exercises)
              .map((p) => p.exercise.key)
              .where((k) => k.startsWith('custom:'))
              .toSet();
    await _validateReferences(sessions, allowedCustomKeys: allowedCustomKeys);
    if (old != null &&
        ((!old.standalone && standalone) ||
            effectiveFrom.compareTo(old.current.effectiveFrom) < 0)) {
      throw ArgumentError('Invalid revision');
    }
    final program = WorkoutProgram(
      id: key,
      standalone: standalone,
      localRevision: expectedRevision + 1,
      revisions: [
        ...?old?.revisions,
        ProgramRevision(
          id: ids.next(),
          effectiveFrom: effectiveFrom,
          title: title.trim(),
          sessions: sessions,
        ),
      ],
    );
    await _put(
      'workout_programs',
      key,
      program.toJson(),
      expected: expectedRevision,
    );
    db.notifyUpdates({TableUpdate.onTable(db.workoutPrograms)});
    return program;
  });

  Future<void> deleteProgram(WorkoutProgram program) =>
      db.transaction(() async {
        final row = await _row('workout_programs', program.id);
        if (row == null) return;
        if (row.read<int>('local_revision') != program.localRevision) {
          throw StaleWorkoutEdit();
        }
        final selection = await _row('workout_selection', 'default');
        if (selection != null &&
            _payload(selection)['program_id'] == program.id) {
          await selectProgram(null);
        }
        final timestamp = clock.timestampUtc();
        await db.customStatement(
          'UPDATE workout_programs SET deleted_at = ?, updated_at = ?, local_revision = local_revision + 1 WHERE id = ?',
          [timestamp, timestamp, program.id],
        );
        db.notifyUpdates({TableUpdate.onTable(db.workoutPrograms)});
      });

  Future<ExerciseSnapshot> saveCustom({
    String? id,
    required int expectedRevision,
    required String name,
    required ResultKind kind,
    required String equipment,
    required List<String> muscles,
    required String technique,
  }) => db.transaction(() async {
    final key = id ?? ids.next();
    if (id != null && await _row('workout_custom_exercises', id) == null) {
      throw ArgumentError('Exercise unavailable');
    }
    final exercise = ExerciseSnapshot(
      key: 'custom:$key',
      name: name.trim(),
      kind: kind,
      equipment: equipment.trim(),
      muscles: muscles,
      technique: technique.trim(),
    );
    exercise.validate();
    await _put(
      'workout_custom_exercises',
      key,
      exercise.toJson(),
      expected: expectedRevision,
    );
    db.notifyUpdates({TableUpdate.onTable(db.workoutCustomExercises)});
    return exercise;
  });

  Future<({ExerciseSnapshot exercise, int revision})> loadCustom(
    String key,
  ) async {
    if (!key.startsWith('custom:')) {
      throw ArgumentError('Not a custom exercise');
    }
    final row = await _row('workout_custom_exercises', key.substring(7));
    if (row == null) throw ArgumentError('Exercise unavailable');
    return (
      exercise: ExerciseSnapshot.fromJson(_payload(row)),
      revision: row.read<int>('local_revision'),
    );
  }

  Future<void> deleteCustom(String key, int expectedRevision) =>
      db.transaction(() async {
        if (!key.startsWith('custom:')) {
          throw ArgumentError('Not a custom exercise');
        }
        final id = key.substring(7);
        final row = await _row('workout_custom_exercises', id);
        if (row == null) return;
        if (row.read<int>('local_revision') != expectedRevision) {
          throw StaleWorkoutEdit();
        }
        final timestamp = clock.timestampUtc();
        await db.customStatement(
          'UPDATE workout_custom_exercises SET deleted_at = ?, updated_at = ?, local_revision = local_revision + 1 WHERE id = ?',
          [timestamp, timestamp, id],
        );
        db.notifyUpdates({TableUpdate.onTable(db.workoutCustomExercises)});
      });

  Future<void> selectProgram(String? id) => db.transaction(() async {
    if (id != null) {
      final row = await _row('workout_programs', id);
      if (row == null) {
        throw ArgumentError('Program unavailable');
      }
    }
    final row = await _row('workout_selection', 'default');
    if (row != null && _payload(row)['program_id'] == id) return;
    await _put('workout_selection', 'default', {'program_id': id});
    db.notifyUpdates({TableUpdate.onTable(db.workoutSelection)});
  });

  Future<PlannedOccurrence> _resolve(PlannedOccurrence occurrence) async {
    final library = await load();
    final matches = library
        .onDay(occurrence.day)
        .where(
          (e) =>
              e.programId == occurrence.programId &&
              e.template.id == occurrence.template.id &&
              e.id == occurrence.id &&
              e.revisionId == occurrence.revisionId &&
              e.status == 'planned',
        );
    if (matches.length != 1) throw StaleWorkoutEdit();
    return matches.single;
  }

  Future<void> changeDay(
    PlannedOccurrence occurrence, {
    String? moveTo,
    required String zoneId,
  }) => db.transaction(() async {
    if (moveTo != null) {
      parseDay(moveTo);
      if (moveTo == occurrence.day) return;
    }
    if (zoneId.isEmpty) throw ArgumentError('Zone required');
    final current = await _resolve(occurrence);
    final library = await load();
    if (library.active?.occurrenceId == current.id && current.id != null) {
      throw StateError('Workout already started');
    }
    final key = current.id ?? ids.next();
    final changed = PlannedOccurrence(
      id: key,
      programId: current.programId,
      revisionId: current.revisionId,
      template: current.template,
      day: moveTo ?? current.day,
      originalDay: current.originalDay ?? current.day,
      status: moveTo == null ? 'skipped' : 'planned',
      zoneId: zoneId,
    );
    await _put('workout_occurrences', key, changed.toJson());
    db.notifyUpdates({TableUpdate.onTable(db.workoutOccurrences)});
  });

  Future<void> restoreOccurrence(
    PlannedOccurrence occurrence, {
    required String zoneId,
  }) => db.transaction(() async {
    if (zoneId.isEmpty) throw ArgumentError('Zone required');
    final library = await load();
    final matches = library
        .onDay(occurrence.day)
        .where(
          (e) =>
              e.programId == occurrence.programId &&
              e.template.id == occurrence.template.id &&
              e.id == occurrence.id &&
              e.revisionId == occurrence.revisionId &&
              e.status == 'skipped',
        );
    if (matches.length != 1) throw StaleWorkoutEdit();
    final current = matches.single;
    final key = current.id ?? ids.next();
    final restored = PlannedOccurrence(
      id: key,
      programId: current.programId,
      revisionId: current.revisionId,
      template: current.template,
      day: current.day,
      originalDay: current.originalDay,
      status: 'planned',
      zoneId: zoneId,
    );
    await _put('workout_occurrences', key, restored.toJson());
    db.notifyUpdates({TableUpdate.onTable(db.workoutOccurrences)});
  });

  Future<WorkoutStart> start({
    required String programId,
    required String templateId,
    required String day,
    required String zoneId,
    required int offsetMinutes,
    PlannedOccurrence? occurrence,
    DeviceTime? time,
  }) => db.transaction(() async {
    parseDay(day);
    if (zoneId.isEmpty || offsetMinutes.abs() > 840) {
      throw ArgumentError('Invalid time context');
    }
    final library = await load();
    if (library.active != null) return library.active!;
    final program = library.programs
        .where((p) => p.id == programId)
        .firstOrNull;
    if (program == null) throw ArgumentError('Program unavailable');
    final resolved = occurrence == null ? null : await _resolve(occurrence);
    if (resolved != null &&
        (resolved.programId != programId ||
            resolved.template.id != templateId ||
            resolved.day != day)) {
      throw ArgumentError('Invalid occurrence');
    }
    final revision = resolved?.revisionId ?? program.current.id;
    final template =
        resolved?.template ??
        program.current.sessions.where((s) => s.id == templateId).firstOrNull;
    if (template == null) throw ArgumentError('Template unavailable');
    String? occurrenceId = resolved?.id;
    if (resolved != null && occurrenceId == null) {
      occurrenceId = ids.next();
      final materialized = PlannedOccurrence(
        id: occurrenceId,
        programId: programId,
        revisionId: revision,
        template: template,
        day: day,
        originalDay: day,
        zoneId: zoneId,
      );
      await _put('workout_occurrences', occurrenceId, materialized.toJson());
    }
    // Deep snapshot and new child identities; editing templates cannot affect it.
    final snapshot = SessionTemplate(
      id: ids.next(),
      title: template.title,
      exercises: template.exercises
          .map(
            (p) => Prescription(
              id: ids.next(),
              exercise: ExerciseSnapshot.fromJson(p.exercise.toJson()),
              sets: p.sets.map((s) => PlannedSet.fromJson(s.toJson())).toList(),
              restMs: p.restMs,
              stepKind: p.stepKind,
            ),
          )
          .toList(),
    );
    final session = WorkoutStart(
      id: ids.next(),
      day: day,
      zoneId: zoneId,
      offsetMinutes: offsetMinutes,
      startedAt: clock.timestampUtc(),
      template: snapshot,
      programId: programId,
      revisionId: revision,
      occurrenceId: occurrenceId,
      sourceTemplateId: template.id,
      originalTemplate: snapshot,
    );
    await _put('workout_sessions', session.id, session.toJson());
    if (time != null) {
      final preferences = await restPreferences();
      await _saveDevice(
        WorkoutDeviceState(
          sessionId: session.id,
          anchor: time,
          sound: preferences.sound,
          vibration: preferences.vibration,
          notifications: preferences.notifications,
        ),
      );
    }
    db.notifyUpdates({
      TableUpdate.onTable(db.workoutDeviceState),
      TableUpdate.onTable(db.workoutSessions),
      TableUpdate.onTable(db.workoutOccurrences),
    });
    return session;
  });
}
