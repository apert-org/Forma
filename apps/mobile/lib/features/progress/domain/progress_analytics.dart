import '../../../design_system/formatters.dart';
import '../../workouts/domain/exercise.dart';
import '../../workouts/domain/workout_plan.dart';
import 'progress_entry.dart';

class WeightPoint {
  const WeightPoint({
    required this.id,
    required this.day,
    required this.kg,
    required this.mg,
    this.note,
    this.revision = 0,
  });

  final String id;
  final String day;
  final double kg;
  final int mg;
  final String? note;
  final int revision;
}

class WeightSummary {
  const WeightSummary({
    this.latestKg,
    this.previousKg,
    this.previousDay,
    this.deltaKg,
    this.deltaText,
    this.points = const [],
    this.historyDesc = const [],
  });

  final double? latestKg;
  final double? previousKg;
  final String? previousDay;
  final double? deltaKg;
  final String? deltaText;
  final List<WeightPoint> points; // Chronological order for chart rendering
  final List<WeightPoint> historyDesc; // Newest first for list display

  bool get isEmpty => latestKg == null;
}

class BodyMeasurement {
  const BodyMeasurement({
    required this.id,
    required this.kind,
    required this.title,
    required this.currentCm,
    required this.day,
    this.previousCm,
    this.deltaCm,
    this.deltaText,
    this.revision = 0,
  });

  final String id;
  final ProgressKind kind;
  final String title;
  final double currentCm;
  final String day;
  final double? previousCm;
  final double? deltaCm;
  final String? deltaText;
  final int revision;
}

class WeeklyVolume {
  const WeeklyVolume({
    required this.weekNumber,
    required this.tonnageKg,
    required this.isCurrentWeek,
    required this.heightPercent,
  });

  final int weekNumber;
  final double tonnageKg;
  final bool isCurrentWeek;
  final double heightPercent; // 0.08..1.0
}

class MonthlyVolumeSummary {
  const MonthlyVolumeSummary({
    required this.tonnageKg,
    required this.workoutCount,
    required this.monthName,
  });

  final double tonnageKg;
  final int workoutCount;
  final String monthName;
}

class MonthlyNutritionSummary {
  const MonthlyNutritionSummary({
    required this.totalEnergyKcal,
    required this.daysCount,
    required this.averageDailyKcal,
    required this.monthName,
  });

  final double totalEnergyKcal;
  final int daysCount;
  final double averageDailyKcal;
  final String monthName;
}

class MonthlyMetricPoint {
  const MonthlyMetricPoint({required this.month, required this.value});
  final DateTime month;
  final double? value;
  String get label => '${formaMonths[month.month]} ${month.year}';
}

List<MonthlyMetricPoint> calculateMonthlyVolumeHistory(
  WorkoutLibrary library, {
  required DateTime now,
}) => List.generate(12, (i) {
  final month = DateTime(now.year, now.month - 11 + i);
  final summary = calculateMonthlyVolume(library, now: month);
  return MonthlyMetricPoint(
    month: month,
    value: summary.workoutCount > 0 ? summary.tonnageKg : null,
  );
});

class MonthlyStreak {
  const MonthlyStreak({
    required this.year,
    required this.month,
    required this.monthName,
    required this.totalDays,
    required this.trainedDays,
    required this.totalWorkouts,
  });

  final int year;
  final int month;
  final String monthName;
  final int totalDays;
  final Set<int> trainedDays;
  final int totalWorkouts;
}

class PersonalRecord {
  const PersonalRecord({
    required this.exerciseKey,
    required this.exerciseName,
    required this.exercise,
    required this.day,
    required this.formattedDate,
    required this.metric,
    required this.score,
    this.deltaText,
    this.isMain = false,
  });

  final String exerciseKey;
  final String exerciseName;
  final ExerciseSnapshot exercise;
  final String day;
  final String formattedDate;
  final String metric;
  final double score;
  final String? deltaText;
  final bool isMain;
}

enum MuscleZoneId {
  shoulders('Shoulders', true, true),
  chest('Chest', true, false),
  arms('Arms', true, true),
  abs('Abs', true, false),
  quads('Quads', true, false),
  calves('Calves', true, true),
  back('Back', false, true),
  trapezius('Trapezius', true, true),
  glutes('Glutes', false, true),
  hamstrings('Hamstrings', false, true);

  const MuscleZoneId(this.label, this.isFront, this.isBack);
  final String label;
  final bool isFront;
  final bool isBack;
}

class MuscleLoadInfo {
  const MuscleLoadInfo({
    required this.zone,
    required this.setHits,
    this.exercises = const [],
  });
  final MuscleZoneId zone;
  final int setHits;
  final List<({String name, int sets})> exercises;
}

// ==========================================
// ANALYTICS HELPERS
// ==========================================

String formatDayMonth(String diaryDateStr, {DateTime? now}) {
  try {
    final d = parseDay(diaryDateStr);
    if (now != null && d.year != now.year) {
      return '${formaMonths[d.month]} ${d.day}, ${d.year}';
    }
    return '${formaMonths[d.month]} ${d.day}';
  } catch (_) {
    return diaryDateStr;
  }
}

/// Compute body weight summary (latest weight, delta vs previous, chart points).
WeightSummary calculateWeightSummary(List<ProgressEntry> entries) {
  final weightEntries =
      entries
          .where((e) => e.kind == ProgressKind.weight && e.value != null)
          .toList()
        ..sort((a, b) {
          final c = a.day.compareTo(b.day);
          if (c != 0) return c;
          final time = (a.createdAt ?? '').compareTo(b.createdAt ?? '');
          if (time != 0) return time;
          return a.id.compareTo(b.id);
        });

  if (weightEntries.isEmpty) {
    return const WeightSummary();
  }

  final points = <WeightPoint>[];
  for (final e in weightEntries) {
    final kg = (e.value! / e.kind.scale * 10).round() / 10;
    points.add(
      WeightPoint(
        id: e.id,
        day: e.day,
        kg: kg,
        mg: e.value!,
        note: e.note,
        revision: e.revision,
      ),
    );
  }

  final latest = points.last;
  WeightPoint? previous;
  if (points.length >= 2) {
    previous = points[points.length - 2];
  }

  double? delta;
  String? deltaText;
  if (previous != null) {
    delta = ((latest.kg - previous.kg) * 10).round() / 10;
    final diff = latest.kg - previous.kg;
    final sign = diff > 0 ? '+' : (diff < 0 ? '−' : '');
    final absDiff = formaNumber(diff.abs(), decimals: 1, trimFraction: false);
    if (diff == 0) {
      deltaText = 'No change';
    } else {
      deltaText = '$sign$absDiff kg';
    }
  }

  final historyDesc = points.reversed.toList();

  return WeightSummary(
    latestKg: latest.kg,
    previousKg: previous?.kg,
    previousDay: previous?.day,
    deltaKg: delta,
    deltaText: deltaText,
    points: points,
    historyDesc: historyDesc,
  );
}

Map<String, String> _workoutSessionDays(WorkoutLibrary library) => {
  for (final session in library.history) session.id: session.day,
  if (library.active case final active?) active.id: active.day,
};

String _workoutSetDay(CompletedWorkoutSet set, Map<String, String> days) =>
    days[set.sessionId] ??
    (set.completedAt.length >= 10 ? set.completedAt.substring(0, 10) : '');

MonthlyVolumeSummary calculateMonthlyVolume(
  WorkoutLibrary library, {
  required DateTime now,
}) {
  final monthStr = '${now.year}-${now.month.toString().padLeft(2, '0')}';
  final days = _workoutSessionDays(library);
  double totalKg = 0;
  final sessionIdsInMonth = <String>{};
  for (final set in library.recordedSets) {
    if (_workoutSetDay(set, days).startsWith(monthStr)) {
      if (set.exercise.kind == ResultKind.loadReps &&
          set.actual.loadMg != null &&
          set.actual.reps != null) {
        sessionIdsInMonth.add(set.sessionId);
        totalKg += (set.actual.loadMg! / 1000000.0) * set.actual.reps!;
      }
    }
  }

  return MonthlyVolumeSummary(
    tonnageKg: totalKg,
    workoutCount: sessionIdsInMonth.length,
    monthName: formaMonths[now.month],
  );
}

/// Compute latest body measurements (waist, chest, hips, custom).
List<BodyMeasurement> calculateMeasurements(List<ProgressEntry> entries) {
  final nonWeight =
      entries
          .where((e) => e.kind != ProgressKind.weight && e.value != null)
          .toList()
        ..sort((a, b) {
          final c = a.day.compareTo(b.day);
          if (c != 0) return c;
          final time = (a.createdAt ?? '').compareTo(b.createdAt ?? '');
          if (time != 0) return time;
          return a.id.compareTo(b.id);
        });

  final byKind = <String, List<ProgressEntry>>{};
  for (final e in nonWeight) {
    final key = e.kind == ProgressKind.other
        ? (e.customName ?? 'other')
        : e.kind.name;
    (byKind[key] ??= []).add(e);
  }

  final result = <BodyMeasurement>[];
  for (final entryList in byKind.values) {
    if (entryList.isEmpty) continue;
    final latest = entryList.last;
    final currentCm = (latest.value! / latest.kind.scale * 10).round() / 10;

    double? prevCm;
    double? deltaCm;
    String? deltaText;

    if (entryList.length >= 2) {
      final prev = entryList[entryList.length - 2];
      prevCm = (prev.value! / prev.kind.scale * 10).round() / 10;
      deltaCm = currentCm - prevCm;
      final sign = deltaCm > 0 ? '+' : (deltaCm < 0 ? '−' : '');
      final absVal = formaNumber(
        deltaCm.abs(),
        decimals: 1,
        trimFraction: false,
      );
      if (deltaCm == 0) {
        deltaText = 'No change';
      } else {
        deltaText = '$sign$absVal cm';
      }
    }

    result.add(
      BodyMeasurement(
        id: latest.id,
        kind: latest.kind,
        title: latest.title,
        currentCm: currentCm,
        day: latest.day,
        previousCm: prevCm,
        deltaCm: deltaCm,
        deltaText: deltaText,
        revision: latest.revision,
      ),
    );
  }

  result.sort((a, b) => a.title.compareTo(b.title));
  return result;
}

/// Wellbeing and note entries sorted newest first.
List<ProgressEntry> calculateWellbeingEntries(List<ProgressEntry> entries) {
  final list = entries.where((e) => e.kind == ProgressKind.wellbeing).toList()
    ..sort((a, b) {
      final c = b.day.compareTo(a.day);
      if (c != 0) return c;
      final time = (b.createdAt ?? '').compareTo(a.createdAt ?? '');
      if (time != 0) return time;
      return b.id.compareTo(a.id);
    });
  return list;
}

/// ISO week number for a calendar date.
int isoWeekNumber(DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  final thursday = d.add(Duration(days: DateTime.thursday - d.weekday));
  final firstOfYear = DateTime.utc(thursday.year, 1, 1);
  return (thursday.difference(firstOfYear).inDays ~/ 7) + 1;
}

/// Compute weekly tonnage for the last [weeksCount] weeks (default 7).
List<WeeklyVolume> calculateWeeklyVolumes(
  WorkoutLibrary library, {
  DateTime? now,
  int weeksCount = 7,
}) {
  final current = now ?? DateTime.now();
  // Compute current Monday in UTC to avoid DST shifts.
  final currentMonday = DateTime.utc(
    current.year,
    current.month,
    current.day - (current.weekday - 1),
  );

  final mondays = <DateTime>[
    for (int i = weeksCount - 1; i >= 0; i--)
      DateTime.utc(
        currentMonday.year,
        currentMonday.month,
        currentMonday.day - i * 7,
      ),
  ];

  final days = _workoutSessionDays(library);
  final dayTonnage = <String, double>{};
  for (final set in library.recordedSets) {
    if (set.exercise.kind == ResultKind.loadReps &&
        set.actual.loadMg != null &&
        set.actual.reps != null) {
      final day = _workoutSetDay(set, days);
      final kg = (set.actual.loadMg! / 1000000.0) * set.actual.reps!;
      dayTonnage[day] = (dayTonnage[day] ?? 0) + kg;
    }
  }

  final volumes = <WeeklyVolume>[];
  double maxTonnage = 0.0;

  for (final mon in mondays) {
    final sun = DateTime.utc(mon.year, mon.month, mon.day + 6);
    final monStr = diaryDate(mon);
    final sunStr = diaryDate(sun);

    double weekTonnage = 0.0;
    dayTonnage.forEach((day, t) {
      if (day.compareTo(monStr) >= 0 && day.compareTo(sunStr) <= 0) {
        weekTonnage += t;
      }
    });

    if (weekTonnage > maxTonnage) {
      maxTonnage = weekTonnage;
    }

    final isCurrent =
        mon.year == currentMonday.year &&
        mon.month == currentMonday.month &&
        mon.day == currentMonday.day;

    volumes.add(
      WeeklyVolume(
        weekNumber: isoWeekNumber(mon),
        tonnageKg: weekTonnage,
        isCurrentWeek: isCurrent,
        heightPercent: 0.08, // adjusted after computing maxTonnage
      ),
    );
  }

  return volumes.map((v) {
    double pct = 0.08;
    if (maxTonnage > 0) {
      pct = 0.12 + 0.88 * (v.tonnageKg / maxTonnage);
      if (v.tonnageKg == 0) pct = 0.08;
    }
    return WeeklyVolume(
      weekNumber: v.weekNumber,
      tonnageKg: v.tonnageKg,
      isCurrentWeek: v.isCurrentWeek,
      heightPercent: pct.clamp(0.08, 1.0),
    );
  }).toList();
}

/// Compute training consistency for the current month.
MonthlyStreak calculateMonthlyStreak(WorkoutLibrary library, {DateTime? now}) {
  final current = now ?? DateTime.now();
  return calculateMonthlyStreakForMonth(
    library,
    year: current.year,
    month: current.month,
  );
}

/// Compute training consistency for a specific year and month.
MonthlyStreak calculateMonthlyStreakForMonth(
  WorkoutLibrary library, {
  required int year,
  required int month,
}) {
  final totalDays = DateTime(year, month + 1, 0).day;

  final prefix =
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-';
  final trainedDays = <int>{};

  for (final session in library.history) {
    if (session.status != 'abandoned' && session.day.startsWith(prefix)) {
      final dayNum = int.tryParse(session.day.substring(8));
      if (dayNum != null && dayNum >= 1 && dayNum <= totalDays) {
        trainedDays.add(dayNum);
      }
    }
  }

  return MonthlyStreak(
    year: year,
    month: month,
    monthName: formaMonths[month],
    totalDays: totalDays,
    trainedDays: trainedDays,
    totalWorkouts: trainedDays.length,
  );
}

/// Compute personal records for every logged exercise.
List<PersonalRecord> calculatePersonalRecords(WorkoutLibrary library) {
  final days = _workoutSessionDays(library);
  final recordsMap = <String, PersonalRecord>{};
  final exerciseSets = <String, List<CompletedWorkoutSet>>{};

  for (final set in library.recordedSets) {
    (exerciseSets[set.exercise.key] ??= []).add(set);
  }

  for (final entry in exerciseSets.entries) {
    final sets = entry.value;
    if (sets.isEmpty) continue;

    CompletedWorkoutSet? bestSet;
    double bestScore = -1.0;
    CompletedWorkoutSet? prevBestSet;

    // Sort sets chronologically.
    sets.sort((a, b) => a.completedAt.compareTo(b.completedAt));

    for (final s in sets) {
      // A completed load/reps set may intentionally omit load. It remains a
      // diary fact, but cannot establish an estimated-strength record.
      if (s.incompleteLoad) continue;
      try {
        validateActual(s.actual, s.exercise.kind);
      } catch (_) {
        continue;
      }
      double score = 0.0;
      if (s.exercise.kind == ResultKind.loadReps) {
        final load = (s.actual.loadMg ?? 0) / 1000000.0;
        final reps = (s.actual.reps ?? 0).toDouble();
        // Epley estimated 1RM: load * (1 + reps / 30).
        score = reps > 0 ? load * (1.0 + reps / 30.0) : load;
      } else if (s.exercise.kind == ResultKind.reps) {
        score = (s.actual.reps ?? 0).toDouble();
      } else if (s.exercise.kind == ResultKind.duration) {
        score = (s.actual.durationMs ?? 0) / 1000.0;
      } else if (s.exercise.kind == ResultKind.durationDistance) {
        score = (s.actual.distanceMm ?? 0) / 1000.0;
      } else if (s.exercise.kind == ResultKind.assistedReps) {
        final assistance = (s.actual.assistanceMg ?? 0) / 1000000.0;
        final reps = (s.actual.reps ?? 0).toDouble();
        score = reps * 1000.0 - assistance;
      }

      if (score > bestScore) {
        prevBestSet = bestSet;
        bestScore = score;
        bestSet = s;
      }
    }

    if (bestSet != null) {
      String metricStr = '';
      if (bestSet.exercise.kind == ResultKind.loadReps) {
        final kg = formaNumber(bestSet.actual.loadMg! / 1000000, decimals: 6);
        final reps = bestSet.actual.reps ?? 0;
        metricStr = '$kg × ${formaNumber(reps, decimals: 0)}';
      } else if (bestSet.exercise.kind == ResultKind.reps) {
        final reps = bestSet.actual.reps ?? 0;
        metricStr = formaCount(reps, 'rep');
      } else if (bestSet.exercise.kind == ResultKind.duration) {
        final sec = (bestSet.actual.durationMs ?? 0) ~/ 1000;
        metricStr = formaTime(sec * 1000);
      } else if (bestSet.exercise.kind == ResultKind.durationDistance) {
        final m = (bestSet.actual.distanceMm ?? 0) / 1000.0;
        metricStr = '${formaNumber(m, decimals: 3)} m';
      } else {
        final reps = bestSet.actual.reps ?? 0;
        metricStr = formaCount(reps, 'rep');
      }

      String? deltaText;
      if (prevBestSet != null && bestSet.exercise.kind == ResultKind.loadReps) {
        final curLoad = (bestSet.actual.loadMg ?? 0) / 1000000.0;
        final prevLoad = (prevBestSet.actual.loadMg ?? 0) / 1000000.0;
        final diff = curLoad - prevLoad;
        if (diff > 0) {
          deltaText =
              '+${formaNumber(diff, decimals: 1, trimFraction: false)} kg vs previous';
        }
      }

      final day = _workoutSetDay(bestSet, days);

      recordsMap[bestSet.exercise.key] = PersonalRecord(
        exerciseKey: bestSet.exercise.key,
        exerciseName: bestSet.exercise.name,
        exercise: bestSet.exercise,
        day: day,
        formattedDate: formatDayMonth(day),
        metric: metricStr,
        score: bestScore,
        deltaText: deltaText,
      );
    }
  }

  final recordsList = recordsMap.values.toList();
  int kindPriority(ResultKind kind) => switch (kind) {
    ResultKind.loadReps => 0,
    ResultKind.reps => 1,
    ResultKind.assistedReps => 2,
    ResultKind.duration => 3,
    ResultKind.durationDistance => 4,
  };
  // Never mix incompatible units across exercise kinds: prioritize comparable
  // strength records first, then rank by score within each kind.
  recordsList.sort((a, b) {
    final kindCmp = kindPriority(a.exercise.kind)
        .compareTo(kindPriority(b.exercise.kind));
    if (kindCmp != 0) return kindCmp;
    return b.score.compareTo(a.score);
  });

  if (recordsList.isNotEmpty) {
    final main = recordsList.first;
    recordsList[0] = PersonalRecord(
      exerciseKey: main.exerciseKey,
      exerciseName: main.exerciseName,
      exercise: main.exercise,
      day: main.day,
      formattedDate: main.formattedDate,
      metric: main.metric,
      score: main.score,
      deltaText: main.deltaText,
      isMain: true,
    );
  }

  return recordsList;
}

/// Compute muscle group load over the last [days] days (default 7).
Map<MuscleZoneId, MuscleLoadInfo> calculateMuscleLoad(
  WorkoutLibrary library, {
  DateTime? now,
  int days = 7,
}) {
  final current = now ?? DateTime.now();
  final span = days < 1 ? 1 : days;
  final periodStart = DateTime.utc(
    current.year,
    current.month,
    current.day - (span - 1),
  );
  final periodStartStr = diaryDate(periodStart);
  final todayStr = diaryDate(current);
  final sessionDays = _workoutSessionDays(library);

  final hits = <MuscleZoneId, int>{for (final z in MuscleZoneId.values) z: 0};
  final byExercise = <MuscleZoneId, Map<String, int>>{
    for (final z in MuscleZoneId.values) z: <String, int>{},
  };

  for (final set in library.recordedSets) {
    final day = _workoutSetDay(set, sessionDays);
    if (day.compareTo(periodStartStr) >= 0 && day.compareTo(todayStr) <= 0) {
      final touched = muscleZones(set.exercise.muscles);
      for (final zone in touched) {
        hits[zone] = (hits[zone] ?? 0) + 1;
        final map = byExercise[zone]!;
        map[set.exercise.name] = (map[set.exercise.name] ?? 0) + 1;
      }
    }
  }

  final result = <MuscleZoneId, MuscleLoadInfo>{};

  for (final zone in MuscleZoneId.values) {
    final exercises = [
      for (final e in byExercise[zone]!.entries) (name: e.key, sets: e.value),
    ]..sort((a, b) => b.sets.compareTo(a.sets));
    result[zone] = MuscleLoadInfo(
      zone: zone,
      setHits: hits[zone] ?? 0,
      exercises: exercises,
    );
  }
  return result;
}

Set<MuscleZoneId> muscleZones(Iterable<String> muscles) {
  final touched = <MuscleZoneId>{};
  for (final m in muscles) {
    final ml = m.toLowerCase();
    if (ml.contains('chest') || ml.contains('pec')) {
      touched.add(MuscleZoneId.chest);
    }
    if (ml.contains('shoulder') || ml.contains('delt')) {
      touched.add(MuscleZoneId.shoulders);
    }
    if (ml.contains('forearm') ||
        ml.contains('grip') ||
        ml.contains('bicep') ||
        ml.contains('tricep') ||
        ml.contains('arm')) {
      touched.add(MuscleZoneId.arms);
    }
    if (ml.contains('hamstring')) {
      touched.add(MuscleZoneId.hamstrings);
    }
    if (ml.contains('posterior chain')) {
      touched.addAll(const [
        MuscleZoneId.hamstrings,
        MuscleZoneId.glutes,
        MuscleZoneId.back,
      ]);
    }
    if (ml.contains('abs') ||
        ml.contains('core') ||
        ml.contains('abdomin') ||
        ml.contains('oblique')) {
      touched.add(MuscleZoneId.abs);
    }
    if (ml.contains('quad') ||
        ml.contains('adductor') ||
        ml.contains('groin')) {
      touched.add(MuscleZoneId.quads);
    }
    if (ml.contains('legs')) {
      touched.addAll(const [MuscleZoneId.quads, MuscleZoneId.hamstrings]);
    }
    if (ml.contains('calf') || ml.contains('calves')) {
      touched.add(MuscleZoneId.calves);
    }
    if (ml.contains('upper back')) {
      touched.addAll(const [MuscleZoneId.back, MuscleZoneId.trapezius]);
    }
    if (ml.contains('back') || ml.contains('lat')) {
      touched.add(MuscleZoneId.back);
    }
    if (ml.contains('trapezius') || ml.contains('trap')) {
      touched.add(MuscleZoneId.trapezius);
    }
    if (ml.contains('glute') || ml.contains('hip')) {
      touched.add(MuscleZoneId.glutes);
    }
  }
  return touched;
}

enum RecordAxis {
  chest('Chest', {MuscleZoneId.chest}),
  shoulders('Shoulders', {MuscleZoneId.shoulders}),
  arms('Arms', {MuscleZoneId.arms}),
  core('Core', {MuscleZoneId.abs}),
  legs('Legs', {
    MuscleZoneId.quads,
    MuscleZoneId.hamstrings,
    MuscleZoneId.glutes,
    MuscleZoneId.calves,
  }),
  back('Back', {MuscleZoneId.back, MuscleZoneId.trapezius});

  const RecordAxis(this.label, this.zones);
  final String label;
  final Set<MuscleZoneId> zones;
}

class RecordGrowth {
  const RecordGrowth(this.axis, this.percent, this.exerciseCount);
  final RecordAxis axis;

  /// Null means no exercise measured on at least two distinct diary days.
  final double? percent;
  final int exerciseCount;
}

/// Compare each exercise only against its own first day's best. Different
/// units never mix: axes average relative improvements, not absolute scores.
List<RecordGrowth> calculateRecordGrowth(WorkoutLibrary library) {
  final days = _workoutSessionDays(library);
  final groups = <String, List<CompletedWorkoutSet>>{};
  for (final set in library.recordedSets) {
    if (_recordGrowthScore(set) == null) continue;
    (groups['${set.exercise.key}:${set.exercise.kind.name}'] ??= []).add(set);
  }
  final gains = {for (final axis in RecordAxis.values) axis: <double>[]};
  for (final sets in groups.values) {
    sets.sort(
      (a, b) => _workoutSetDay(a, days).compareTo(_workoutSetDay(b, days)),
    );
    final firstDay = _workoutSetDay(sets.first, days);
    if (_workoutSetDay(sets.last, days) == firstDay) continue;
    double baseline = 0, best = 0;
    for (final set in sets) {
      final score = _recordGrowthScore(set)!;
      if (score > best) best = score;
      if (_workoutSetDay(set, days) == firstDay && score > baseline) {
        baseline = score;
      }
    }
    if (baseline <= 0) continue;
    final percent = (best / baseline - 1) * 100;
    final zones = muscleZones(sets.last.exercise.muscles);
    for (final axis in RecordAxis.values) {
      if (axis.zones.any(zones.contains)) gains[axis]!.add(percent);
    }
  }
  return [
    for (final axis in RecordAxis.values)
      RecordGrowth(
        axis,
        gains[axis]!.isEmpty
            ? null
            : gains[axis]!.reduce((a, b) => a + b) / gains[axis]!.length,
        gains[axis]!.length,
      ),
  ];
}

double? _recordGrowthScore(CompletedWorkoutSet set) {
  if (set.incompleteLoad) return null;
  try {
    validateActual(set.actual, set.exercise.kind);
  } catch (_) {
    return null;
  }
  final actual = set.actual;
  final score = switch (set.exercise.kind) {
    ResultKind.loadReps => actual.loadMg! / 1000000 * (1 + actual.reps! / 30),
    ResultKind.reps => actual.reps!.toDouble(),
    ResultKind.duration => actual.durationMs! / 1000,
    // Assistance is not a strength score; distance alone ignores duration.
    _ => null,
  };
  return score != null && score > 0 ? score : null;
}
