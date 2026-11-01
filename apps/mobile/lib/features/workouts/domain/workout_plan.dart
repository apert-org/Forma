import '../../../core/quantity.dart';
export '../../../core/quantity.dart';
import 'exercise.dart';

typedef Json = Map<String, dynamic>;

class StaleWorkoutEdit implements Exception {}

String exerciseCount(int n) => '$n ${n == 1 ? 'exercise' : 'exercises'}';

String setCount(int n) => '$n ${n == 1 ? 'set' : 'sets'}';

String diaryDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime parseDay(String s) {
  final d = DateTime.parse(s);
  if (diaryDate(d) != s) throw ArgumentError('Invalid date');
  return d;
}

const resultLabels = {
  ResultKind.loadReps: 'Weight & reps',
  ResultKind.reps: 'Reps',
  ResultKind.duration: 'Time',
  ResultKind.durationDistance: 'Time & distance',
  ResultKind.assistedReps: 'Assisted reps',
};

class ExerciseSnapshot {
  ExerciseSnapshot({
    required this.key,
    required this.name,
    required this.kind,
    this.technique = '',
    this.equipment = '',
    List<String> muscles = const [],
  }) : muscles = List.unmodifiable(muscles);
  factory ExerciseSnapshot.catalog(Exercise e) => ExerciseSnapshot(
    key: e.key,
    name: e.name,
    kind: e.resultKind,
    technique: e.technique ?? '',
    equipment: e.equipment,
    muscles: e.muscles,
  );
  factory ExerciseSnapshot.fromJson(Json j) => ExerciseSnapshot(
    key: j['key'],
    name: j['name'],
    kind: ResultKind.values.byName(j['kind']),
    technique: j['technique'],
    equipment: j['equipment'],
    muscles: List<String>.from(j['muscles']),
  );
  final String key, name, technique, equipment;
  final ResultKind kind;
  final List<String> muscles;
  Json toJson() => {
    'key': key,
    'name': name,
    'kind': kind.name,
    'technique': technique,
    'equipment': equipment,
    'muscles': muscles,
  };
  void validate() {
    if (key.isEmpty || name.trim().isEmpty) {
      throw ArgumentError('Exercise name required');
    }
  }
}

class PlannedSet {
  const PlannedSet({
    this.reps,
    this.loadMg,
    this.assistanceMg,
    this.durationMs,
    this.distanceMm,
  });
  factory PlannedSet.fromJson(Json j) => PlannedSet(
    reps: j['reps'],
    loadMg: j['load_mg'],
    assistanceMg: j['assistance_mg'],
    durationMs: j['duration_ms'],
    distanceMm: j['distance_mm'],
  );
  factory PlannedSet.defaultFor(ResultKind kind) {
    switch (kind) {
      case ResultKind.reps:
        return const PlannedSet(reps: 10);
      case ResultKind.loadReps:
        return const PlannedSet(reps: 10, loadMg: 20000000);
      case ResultKind.assistedReps:
        return const PlannedSet(reps: 10, assistanceMg: 10000000);
      case ResultKind.duration:
        return const PlannedSet(durationMs: 30000);
      case ResultKind.durationDistance:
        return const PlannedSet(durationMs: 60000, distanceMm: 100000);
    }
  }
  final int? reps, loadMg, assistanceMg, durationMs, distanceMm;
  Json toJson() => {
    'reps': reps,
    'load_mg': loadMg,
    'assistance_mg': assistanceMg,
    'duration_ms': durationMs,
    'distance_mm': distanceMm,
  };
  void validate(ResultKind kind) {
    for (final v in [reps, loadMg, assistanceMg, durationMs, distanceMm]) {
      if (v != null && (v < 0 || v > 9007199254740991)) {
        throw ArgumentError('Invalid target');
      }
    }
    final timed =
        kind == ResultKind.duration || kind == ResultKind.durationDistance;
    if ((timed && (reps != null || loadMg != null || assistanceMg != null)) ||
        (!timed && (durationMs != null || distanceMm != null)) ||
        (kind != ResultKind.durationDistance && distanceMm != null) ||
        (kind != ResultKind.loadReps && loadMg != null) ||
        (kind != ResultKind.assistedReps && assistanceMg != null) ||
        reps == 0 ||
        durationMs == 0 ||
        distanceMm == 0) {
      throw ArgumentError('Incompatible target');
    }
  }

  String summary(ResultKind kind) {
    final v = <String>[];
    if (loadMg != null) v.add('${quantityText(loadMg, 1000000)} kg');
    if (assistanceMg != null) {
      v.add('${quantityText(assistanceMg, 1000000)} kg assist');
    }
    if (reps != null) v.add('$reps reps');
    if (durationMs != null) v.add('${quantityText(durationMs, 1000)} s');
    if (distanceMm != null) v.add('${quantityText(distanceMm, 1000)} m');
    return v.isEmpty ? 'No target' : v.join(' · ');
  }
}

class Prescription {
  Prescription({
    required this.id,
    required this.exercise,
    required List<PlannedSet> sets,
    this.restMs,
    this.stepKind = 'main',
  }) : sets = List.unmodifiable(sets);
  factory Prescription.fromJson(Json j) => Prescription(
    id: j['id'],
    exercise: ExerciseSnapshot.fromJson(j['exercise']),
    sets: (j['sets'] as List).map((x) => PlannedSet.fromJson(x)).toList(),
    restMs: j['rest_ms'],
    stepKind: j['step_kind'],
  );
  final String id, stepKind;
  final ExerciseSnapshot exercise;
  final List<PlannedSet> sets;
  final int? restMs;
  Json toJson() => {
    'id': id,
    'exercise': exercise.toJson(),
    'sets': sets.map((s) => s.toJson()).toList(),
    'rest_ms': restMs,
    'step_kind': stepKind,
  };
  void validate() {
    exercise.validate();
    if (sets.isEmpty ||
        sets.length > 100 ||
        !['warmup', 'main', 'cooldown'].contains(stepKind) ||
        (restMs != null && (restMs! < 0 || restMs! > 86400000))) {
      throw ArgumentError('Invalid prescription');
    }
    for (final s in sets) {
      s.validate(exercise.kind);
    }
  }
}

class SessionTemplate {
  SessionTemplate({
    required this.id,
    required this.title,
    required List<Prescription> exercises,
    List<int> weekdays = const [],
  }) : exercises = List.unmodifiable(exercises),
       weekdays = List.unmodifiable(weekdays);
  factory SessionTemplate.fromJson(Json j) => SessionTemplate(
    id: j['id'],
    title: j['title'],
    exercises: (j['exercises'] as List)
        .map((x) => Prescription.fromJson(x))
        .toList(),
    weekdays: List<int>.from(j['weekdays']),
  );
  final String id, title;
  final List<Prescription> exercises;
  final List<int> weekdays;

  SessionTemplate copyWith({
    String? id,
    String? title,
    List<Prescription>? exercises,
    List<int>? weekdays,
  }) => SessionTemplate(
    id: id ?? this.id,
    title: title ?? this.title,
    exercises: exercises ?? this.exercises,
    weekdays: weekdays ?? this.weekdays,
  );

  Json toJson() => {
    'id': id,
    'title': title,
    'exercises': exercises.map((e) => e.toJson()).toList(),
    'weekdays': weekdays,
  };
  void validate() {
    if (id.isEmpty ||
        title.trim().isEmpty ||
        exercises.isEmpty ||
        weekdays.any((d) => d < 1 || d > 7) ||
        weekdays.toSet().length != weekdays.length ||
        exercises.map((e) => e.id).toSet().length != exercises.length) {
      throw ArgumentError('Invalid template');
    }
    for (final e in exercises) {
      e.validate();
    }
  }
}

class ProgramRevision {
  ProgramRevision({
    required this.id,
    required this.effectiveFrom,
    required this.title,
    required List<SessionTemplate> sessions,
  }) : sessions = List.unmodifiable(sessions);
  factory ProgramRevision.fromJson(Json j) => ProgramRevision(
    id: j['id'],
    effectiveFrom: j['effective_from'],
    title: j['title'],
    sessions: (j['sessions'] as List)
        .map((x) => SessionTemplate.fromJson(x))
        .toList(),
  );
  final String id, effectiveFrom, title;
  final List<SessionTemplate> sessions;
  Json toJson() => {
    'id': id,
    'effective_from': effectiveFrom,
    'title': title,
    'sessions': sessions.map((s) => s.toJson()).toList(),
    'zone_policy': 'current_local',
  };
}

class WorkoutProgram {
  WorkoutProgram({
    required this.id,
    required this.standalone,
    required this.localRevision,
    required List<ProgramRevision> revisions,
  }) : revisions = List.unmodifiable(revisions);
  factory WorkoutProgram.fromJson(Json j, int revision) => WorkoutProgram(
    id: j['id'],
    standalone: j['standalone'],
    localRevision: revision,
    revisions: (j['revisions'] as List)
        .map((x) => ProgramRevision.fromJson(x))
        .toList(),
  );
  final String id;
  final bool standalone;
  final int localRevision;
  final List<ProgramRevision> revisions;
  ProgramRevision get current => revisions.last;
  ProgramRevision? onDay(String day) {
    for (final r in revisions.reversed) {
      if (r.effectiveFrom.compareTo(day) <= 0) return r;
    }
    return null;
  }

  Json toJson() => {
    'id': id,
    'standalone': standalone,
    'revisions': revisions.map((r) => r.toJson()).toList(),
  };
}

class PlannedOccurrence {
  const PlannedOccurrence({
    required this.programId,
    required this.revisionId,
    required this.template,
    required this.day,
    this.id,
    this.originalDay,
    this.status = 'planned',
    this.zoneId,
  });
  factory PlannedOccurrence.fromJson(Json j) => PlannedOccurrence(
    programId: j['program_id'],
    revisionId: j['revision_id'],
    template: SessionTemplate.fromJson(j['template']),
    day: j['day'],
    id: j['id'],
    originalDay: j['original_day'],
    status: j['status'],
    zoneId: j['zone_id'],
  );
  final String programId, revisionId, day, status;
  final String? id, originalDay, zoneId;
  final SessionTemplate template;
  Json toJson() => {
    'program_id': programId,
    'revision_id': revisionId,
    'template': template.toJson(),
    'day': day,
    'id': id,
    'original_day': originalDay,
    'status': status,
    'zone_id': zoneId,
  };
}

class WorkoutStart {
  const WorkoutStart({
    required this.id,
    required this.day,
    required this.zoneId,
    required this.offsetMinutes,
    required this.startedAt,
    required this.template,
    this.programId,
    this.revisionId,
    this.occurrenceId,
    this.sourceTemplateId,
    this.originalTemplate,
    this.status = 'active',
    this.endedAt,
    this.note,
    this.difficulty,
    this.activeDurationMs = 0,
    this.localRevision = 1,
    this.skippedExerciseIds = const [],
  });
  factory WorkoutStart.fromJson(Json j, [int revision = 1]) => WorkoutStart(
    id: j['id'],
    day: j['day'],
    zoneId: j['zone_id'],
    offsetMinutes: j['offset_minutes'],
    startedAt: j['started_at'],
    template: SessionTemplate.fromJson(j['template']),
    programId: j['program_id'],
    revisionId: j['revision_id'],
    occurrenceId: j['occurrence_id'],
    sourceTemplateId: j['source_template_id'],
    originalTemplate: j['original_template'] == null
        ? null
        : SessionTemplate.fromJson(j['original_template']),
    status: j['status'] ?? 'active',
    endedAt: j['ended_at'],
    note: j['note'],
    difficulty: j['difficulty'],
    activeDurationMs: j['active_duration_ms'] ?? 0,
    localRevision: revision,
    skippedExerciseIds: List<String>.from(j['skipped_exercise_ids'] ?? []),
  );
  final String id, day, zoneId, startedAt;
  final int offsetMinutes;
  final String? programId, revisionId, occurrenceId;
  final SessionTemplate template;
  final SessionTemplate? originalTemplate;
  final String? sourceTemplateId, endedAt, note, difficulty;
  final String status;
  final int activeDurationMs, localRevision;
  final List<String> skippedExerciseIds;
  Json toJson() => {
    'id': id,
    'day': day,
    'zone_id': zoneId,
    'offset_minutes': offsetMinutes,
    'started_at': startedAt,
    'template': template.toJson(),
    'program_id': programId,
    'revision_id': revisionId,
    'occurrence_id': occurrenceId,
    'source_template_id': sourceTemplateId,
    'original_template': originalTemplate?.toJson(),
    'status': status,
    'ended_at': endedAt,
    'note': note,
    'difficulty': difficulty,
    'active_duration_ms': activeDurationMs,
    'skipped_exercise_ids': skippedExerciseIds,
  };
}

class WorkoutLibrary {
  const WorkoutLibrary({
    this.programs = const [],
    this.customExercises = const [],
    this.favorites = const {},
    this.exceptions = const [],
    this.selectedProgramId,
    this.active,
    this.completedSets = const [],
    this.historySets = const [],
    this.previousSets = const {},
    this.history = const [],
    this.deviceState,
  });
  final List<WorkoutProgram> programs;
  final List<ExerciseSnapshot> customExercises;
  final Set<String> favorites;
  final List<PlannedOccurrence> exceptions;
  final String? selectedProgramId;
  final WorkoutStart? active;
  final List<CompletedWorkoutSet> completedSets;
  final List<CompletedWorkoutSet> historySets;
  Iterable<CompletedWorkoutSet> get recordedSets => [
    ...historySets,
    ...completedSets,
  ];
  final List<WorkoutStart> history;
  final WorkoutDeviceState? deviceState;
  final Map<String, CompletedWorkoutSet> previousSets;
  List<PlannedOccurrence> onDay(String day) {
    parseDay(day);
    final result = <PlannedOccurrence>[];
    for (final p in programs.where((p) => p.id == selectedProgramId)) {
      final r = p.onDay(day);
      if (r != null) {
        for (final t in r.sessions.where(
          (s) => s.weekdays.contains(parseDay(day).weekday),
        )) {
          if (!exceptions.any(
            (e) =>
                e.programId == p.id &&
                e.template.id == t.id &&
                (e.originalDay ?? e.day) == day,
          )) {
            result.add(
              PlannedOccurrence(
                programId: p.id,
                revisionId: r.id,
                template: t,
                day: day,
              ),
            );
          }
        }
      }
      result.addAll(
        exceptions.where((e) => e.programId == p.id && e.day == day),
      );
    }
    return result.map((e) {
      if (e.id == null ||
          !history.any(
            (s) => s.occurrenceId == e.id && s.status != 'abandoned',
          )) {
        return e;
      }
      return PlannedOccurrence(
        programId: e.programId,
        revisionId: e.revisionId,
        template: e.template,
        day: e.day,
        id: e.id,
        originalDay: e.originalDay,
        status: 'completed',
        zoneId: e.zoneId,
      );
    }).toList();
  }
}

/// A confirmed fact; targets stay in WorkoutStart and are never counted here.
class CompletedWorkoutSet {
  const CompletedWorkoutSet({
    required this.id,
    required this.sessionId,
    required this.exerciseId,
    required this.position,
    required this.exercise,
    required this.actual,
    required this.planned,
    required this.completedAt,
    required this.localRevision,
  });
  factory CompletedWorkoutSet.fromJson(Json j, int revision) =>
      CompletedWorkoutSet(
        id: j['id'],
        sessionId: j['session_id'],
        exerciseId: j['exercise_id'],
        position: j['position'],
        exercise: ExerciseSnapshot.fromJson(j['exercise']),
        actual: PlannedSet.fromJson(j['actual']),
        planned: PlannedSet.fromJson(j['planned']),
        completedAt: j['completed_at'],
        localRevision: revision,
      );
  final String id, sessionId, exerciseId, completedAt;
  final int position, localRevision;
  final ExerciseSnapshot exercise;
  final PlannedSet actual, planned;
  bool get incompleteLoad =>
      exercise.kind == ResultKind.loadReps && actual.loadMg == null;
  Json toJson() => {
    'id': id,
    'session_id': sessionId,
    'exercise_id': exerciseId,
    'position': position,
    'exercise': exercise.toJson(),
    'result_kind': exercise.kind.name,
    'actual': actual.toJson(),
    'planned': planned.toJson(),
    'completed_at': completedAt,
    'status': 'completed',
    'incomplete_load': incompleteLoad,
  };
}

void validateActual(PlannedSet actual, ResultKind kind) {
  actual.validate(kind);
  final timed =
      kind == ResultKind.duration || kind == ResultKind.durationDistance;
  if ((timed ? actual.durationMs == null : actual.reps == null) ||
      (kind == ResultKind.durationDistance && actual.distanceMm == null) ||
      (kind == ResultKind.assistedReps && actual.assistanceMg == null)) {
    throw ArgumentError('Actual result required');
  }
}

String setSlot(String exerciseId, int position) => '$exerciseId:$position';

/// A native uptime sample avoids wall-clock changes while the device stays booted.
class DeviceTime {
  const DeviceTime(this.utcMs, this.elapsedMs, this.bootId);
  final int utcMs, elapsedMs;
  final String bootId;
}

class WorkoutDeviceState {
  const WorkoutDeviceState({
    required this.sessionId,
    required this.anchor,
    this.accumulatedMs = 0,
    this.timerState = 'idle',
    this.remainingMs = 0,
    this.targetUtcMs,
    this.timerElapsedMs,
    this.timerBootId,
    this.restSetId,
    this.sound = true,
    this.vibration = true,
    this.notifications = false,
  });
  factory WorkoutDeviceState.fromJson(Json j) => WorkoutDeviceState(
    sessionId: j['session_id'],
    anchor: DeviceTime(j['utc_ms'], j['elapsed_ms'], j['boot_id']),
    accumulatedMs: j['accumulated_ms'],
    timerState: j['timer_state'],
    remainingMs: j['remaining_ms'],
    targetUtcMs: j['target_utc_ms'],
    timerElapsedMs: j['timer_elapsed_ms'],
    timerBootId: j['timer_boot_id'],
    restSetId: j['rest_set_id'],
    sound: j['sound'],
    vibration: j['vibration'],
    notifications: j['notifications'],
  );
  final String sessionId, timerState;
  final DeviceTime anchor;
  final int accumulatedMs, remainingMs;
  final int? targetUtcMs, timerElapsedMs;
  final String? timerBootId, restSetId;
  final bool sound, vibration, notifications;
  int duration(DeviceTime now) =>
      accumulatedMs +
      (anchor.bootId == now.bootId && now.elapsedMs >= anchor.elapsedMs
          ? now.elapsedMs - anchor.elapsedMs
          : 0);
  int remaining(DeviceTime now) {
    if (timerState != 'running') return remainingMs;
    final left = timerBootId == now.bootId && timerElapsedMs != null
        ? timerElapsedMs! - now.elapsedMs
        : (targetUtcMs ?? now.utcMs) - now.utcMs;
    return left.clamp(0, 86400000);
  }

  Json toJson() => {
    'session_id': sessionId,
    'utc_ms': anchor.utcMs,
    'elapsed_ms': anchor.elapsedMs,
    'boot_id': anchor.bootId,
    'accumulated_ms': accumulatedMs,
    'timer_state': timerState,
    'remaining_ms': remainingMs,
    'target_utc_ms': targetUtcMs,
    'timer_elapsed_ms': timerElapsedMs,
    'timer_boot_id': timerBootId,
    'rest_set_id': restSetId,
    'sound': sound,
    'vibration': vibration,
    'notifications': notifications,
  };
  WorkoutDeviceState update(
    DeviceTime now, {
    String? state,
    int? remaining,
    String? restSetId,
    bool? sound,
    bool? vibration,
    bool? notifications,
  }) {
    final nextState = state ?? timerState;
    final left = remaining ?? this.remaining(now);
    return WorkoutDeviceState(
      sessionId: sessionId,
      anchor: now,
      accumulatedMs: duration(now),
      timerState: nextState,
      remainingMs: left,
      targetUtcMs: nextState == 'running' ? now.utcMs + left : null,
      timerElapsedMs: nextState == 'running' ? now.elapsedMs + left : null,
      timerBootId: now.bootId,
      restSetId: nextState == 'idle' ? null : restSetId ?? this.restSetId,
      sound: sound ?? this.sound,
      vibration: vibration ?? this.vibration,
      notifications: notifications ?? this.notifications,
    );
  }
}

/// External-load tonnage excludes unknown loads and assisted/bodyweight sets.
int? workoutTonnage(List<CompletedWorkoutSet> facts) {
  final loaded = facts
      .where(
        (f) =>
            f.exercise.kind == ResultKind.loadReps && f.actual.loadMg != null,
      )
      .toList();
  if (loaded.isEmpty) return null;
  var total = BigInt.zero;
  for (final f in loaded) {
    total += BigInt.from(f.actual.loadMg!) * BigInt.from(f.actual.reps ?? 0);
  }
  const maxInt64 = 0x7fffffffffffffff;
  if (total > BigInt.from(maxInt64)) return maxInt64;
  return total.toInt();
}

/// Replace one weekday, retaining every other day even in a shared template.
List<SessionTemplate> replaceTrainingDay(
  List<SessionTemplate> sessions,
  int weekday,
  SessionTemplate replacement,
) => [
  for (final session in sessions)
    if (!session.weekdays.contains(weekday))
      session
    else if (session.weekdays.length > 1)
      session.copyWith(
        weekdays: session.weekdays.where((d) => d != weekday).toList(),
      ),
  replacement.copyWith(weekdays: [weekday]),
];
