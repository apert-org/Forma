import '../../../core/quantity.dart';
import '../../../core/time/clock.dart' show parseDay;

export '../../../core/quantity.dart';

typedef Json = Map<String, dynamic>;

class StaleWorkoutEdit implements Exception {}

enum ResultKind { loadReps, reps, duration, durationDistance, assistedReps }

/// Shared, read-only catalog reference. Source identity is never a display name.
class Exercise {
  Exercise({
    required this.sourceNamespace,
    required this.sourceId,
    required this.name,
    required this.resultKind,
    required List<String> muscles,
    required this.equipment,
    required this.image,
    required this.animation,
    this.technique,
    this.commonErrors,
    this.searchAlias = '',
  }) : muscles = List.unmodifiable(muscles);

  final String sourceNamespace;
  final String sourceId;
  String get key => '$sourceNamespace:$sourceId';
  final String name;
  final ResultKind resultKind;
  final List<String> muscles;
  final String equipment;
  final String image;
  final String animation;
  final String? technique;
  final String? commonErrors;
  final String searchAlias;
}

String exerciseCount(int n) => '$n ${n == 1 ? 'exercise' : 'exercises'}';

String setCount(int n) => '$n ${n == 1 ? 'set' : 'sets'}';

String workoutStatusLabel(String status) => switch (status) {
  'abandoned' => 'Stopped',
  'partial' => 'Partially completed',
  'completed' => 'Completed',
  'active' => 'Workout in progress',
  'skipped' => 'Skipped',
  _ => status,
};

const resultLabels = {
  ResultKind.loadReps: 'Weight & reps',
  ResultKind.reps: 'Reps',
  ResultKind.duration: 'Time',
  ResultKind.durationDistance: 'Time & distance',
  ResultKind.assistedReps: 'Assisted reps',
};

bool _listEquals<T>(List<T> a, List<T> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// Completed and total planned sets for a session, excluding skipped exercises.
({int completed, int total}) workoutSetProgress(
  WorkoutStart session,
  Iterable<CompletedWorkoutSet> facts,
) {
  final skipped = session.skippedExerciseIds.toSet();
  final total = session.template.exercises
      .where((p) => !skipped.contains(p.id))
      .fold<int>(0, (n, p) => n + p.sets.length);
  final completed = facts.where((f) => !skipped.contains(f.exerciseId)).length;
  return (completed: completed, total: total);
}

/// Planned occurrences on [day] not yet represented by history or the active workout.
List<PlannedOccurrence> pendingPlannedOccurrences(
  WorkoutLibrary data,
  String day,
) {
  final active = data.active;
  return data
      .onDay(day)
      .where(
        (e) =>
            e.status == 'planned' &&
            !data.history.any(
              (s) =>
                  s.day == day &&
                  ((e.id != null && s.occurrenceId == e.id) ||
                      (s.programId == e.programId &&
                          s.sourceTemplateId == e.template.id)),
            ) &&
            !(e.id != null && active?.occurrenceId == e.id) &&
            !(active?.day == day &&
                active?.programId == e.programId &&
                active?.sourceTemplateId == e.template.id),
      )
      .toList();
}

/// Parses text-field inputs into a validated [PlannedSet].
PlannedSet parsePlannedSet({
  required ResultKind kind,
  required String repsText,
  required String loadText,
  required String durationText,
  required String distanceText,
  bool requireActual = false,
}) {
  final timed =
      kind == ResultKind.duration || kind == ResultKind.durationDistance;
  final trimmedReps = repsText.trim();
  if (!timed &&
      trimmedReps.isNotEmpty &&
      !RegExp(r'^\d+$').hasMatch(trimmedReps)) {
    throw const FormatException();
  }
  final parsed = PlannedSet(
    reps: timed ? null : parseQuantity(repsText, 1),
    loadMg: kind == ResultKind.loadReps
        ? parseQuantity(loadText, 1000000)
        : null,
    assistanceMg: kind == ResultKind.assistedReps
        ? parseQuantity(loadText, 1000000)
        : null,
    durationMs: timed ? parseQuantity(durationText, 1000) : null,
    distanceMm: kind == ResultKind.durationDistance
        ? parseQuantity(distanceText, 1000)
        : null,
  );
  if (requireActual) {
    validateActual(parsed, kind);
  } else {
    parsed.validate(kind);
  }
  return parsed;
}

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
    key: j['key'] as String,
    name: j['name'] as String,
    kind: ResultKind.values.byName(j['kind'] as String),
    technique: j['technique'] as String,
    equipment: j['equipment'] as String,
    muscles: List<String>.from(j['muscles'] as Iterable<Object?>),
  );
  final String key, name, technique, equipment;
  final ResultKind kind;
  final List<String> muscles;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ExerciseSnapshot &&
          key == other.key &&
          name == other.name &&
          kind == other.kind &&
          technique == other.technique &&
          equipment == other.equipment &&
          _listEquals(muscles, other.muscles);

  @override
  int get hashCode => Object.hash(
    key,
    name,
    kind,
    technique,
    equipment,
    Object.hashAll(muscles),
  );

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
    reps: j['reps'] as int?,
    loadMg: j['load_mg'] as int?,
    assistanceMg: j['assistance_mg'] as int?,
    durationMs: j['duration_ms'] as int?,
    distanceMm: j['distance_mm'] as int?,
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

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlannedSet &&
          reps == other.reps &&
          loadMg == other.loadMg &&
          assistanceMg == other.assistanceMg &&
          durationMs == other.durationMs &&
          distanceMm == other.distanceMm;

  @override
  int get hashCode =>
      Object.hash(reps, loadMg, assistanceMg, durationMs, distanceMm);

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
    id: j['id'] as String,
    exercise: ExerciseSnapshot.fromJson(j['exercise'] as Json),
    sets: (j['sets'] as List<dynamic>)
        .map((x) => PlannedSet.fromJson(x as Json))
        .toList(),
    restMs: j['rest_ms'] as int?,
    stepKind: j['step_kind'] as String,
  );
  final String id, stepKind;
  final ExerciseSnapshot exercise;
  final List<PlannedSet> sets;
  final int? restMs;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Prescription &&
          id == other.id &&
          stepKind == other.stepKind &&
          exercise == other.exercise &&
          restMs == other.restMs &&
          _listEquals(sets, other.sets);

  @override
  int get hashCode =>
      Object.hash(id, stepKind, exercise, restMs, Object.hashAll(sets));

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
    id: j['id'] as String,
    title: j['title'] as String,
    exercises: (j['exercises'] as List<dynamic>)
        .map((x) => Prescription.fromJson(x as Json))
        .toList(),
    weekdays: List<int>.from(j['weekdays'] as Iterable<Object?>),
  );
  final String id, title;
  final List<Prescription> exercises;
  final List<int> weekdays;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SessionTemplate &&
          id == other.id &&
          title == other.title &&
          _listEquals(exercises, other.exercises) &&
          _listEquals(weekdays, other.weekdays);

  @override
  int get hashCode => Object.hash(
    id,
    title,
    Object.hashAll(exercises),
    Object.hashAll(weekdays),
  );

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
    id: j['id'] as String,
    effectiveFrom: j['effective_from'] as String,
    title: j['title'] as String,
    sessions: (j['sessions'] as List<dynamic>)
        .map((x) => SessionTemplate.fromJson(x as Json))
        .toList(),
  );
  final String id, effectiveFrom, title;
  final List<SessionTemplate> sessions;
  Json toJson() => {
    'id': id,
    'effective_from': effectiveFrom,
    'title': title,
    'sessions': sessions.map((s) => s.toJson()).toList(),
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
    id: j['id'] as String,
    standalone: j['standalone'] as bool,
    localRevision: revision,
    revisions: (j['revisions'] as List<dynamic>)
        .map((x) => ProgramRevision.fromJson(x as Json))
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
    programId: j['program_id'] as String,
    revisionId: j['revision_id'] as String,
    template: SessionTemplate.fromJson(j['template'] as Json),
    day: j['day'] as String,
    id: j['id'] as String?,
    originalDay: j['original_day'] as String?,
    status: j['status'] as String,
    zoneId: j['zone_id'] as String?,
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
    id: j['id'] as String,
    day: j['day'] as String,
    zoneId: j['zone_id'] as String,
    offsetMinutes: j['offset_minutes'] as int,
    startedAt: j['started_at'] as String,
    template: SessionTemplate.fromJson(j['template'] as Json),
    programId: j['program_id'] as String?,
    revisionId: j['revision_id'] as String?,
    occurrenceId: j['occurrence_id'] as String?,
    sourceTemplateId: j['source_template_id'] as String?,
    originalTemplate: j['original_template'] == null
        ? null
        : SessionTemplate.fromJson(j['original_template'] as Json),
    status: j['status'] as String? ?? 'active',
    endedAt: j['ended_at'] as String?,
    note: j['note'] as String?,
    difficulty: j['difficulty'] as String?,
    activeDurationMs: j['active_duration_ms'] as int? ?? 0,
    localRevision: revision,
    skippedExerciseIds: List<String>.from(
      j['skipped_exercise_ids'] as Iterable<Object?>? ?? const <Object?>[],
    ),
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
    final parsed = parseDay(day);
    final result = <PlannedOccurrence>[];
    for (final p in programs.where((p) => p.id == selectedProgramId)) {
      final r = p.onDay(day);
      if (r != null) {
        for (final t in r.sessions.where(
          (s) => s.weekdays.contains(parsed.weekday),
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
        id: j['id'] as String,
        sessionId: j['session_id'] as String,
        exerciseId: j['exercise_id'] as String,
        position: j['position'] as int,
        exercise: ExerciseSnapshot.fromJson(j['exercise'] as Json),
        actual: PlannedSet.fromJson(j['actual'] as Json),
        planned: PlannedSet.fromJson(j['planned'] as Json),
        completedAt: j['completed_at'] as String,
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
    sessionId: j['session_id'] as String,
    anchor: DeviceTime(
      j['utc_ms'] as int,
      j['elapsed_ms'] as int,
      j['boot_id'] as String,
    ),
    accumulatedMs: j['accumulated_ms'] as int,
    timerState: j['timer_state'] as String,
    remainingMs: j['remaining_ms'] as int,
    targetUtcMs: j['target_utc_ms'] as int?,
    timerElapsedMs: j['timer_elapsed_ms'] as int?,
    timerBootId: j['timer_boot_id'] as String?,
    restSetId: j['rest_set_id'] as String?,
    sound: j['sound'] as bool,
    vibration: j['vibration'] as bool,
    notifications: j['notifications'] as bool,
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
