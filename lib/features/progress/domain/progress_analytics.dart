import '../../../core/formatters.dart';
import '../../../core/time/clock.dart';
import '../../workouts/domain/workout_plan.dart';
import 'progress_entry.dart';
import 'progress_models.dart';

export 'progress_models.dart';

/// Epley 1RM estimate; exact load at 1 rep avoids inflating 1RM by +3.3%.
double _epley1Rm(double loadKg, int reps) {
  if (reps <= 1) return loadKg;
  return loadKg * (1.0 + reps / 30.0);
}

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

  if (weightEntries.isEmpty) return const WeightSummary();

  final points = <WeightPoint>[
    for (final e in weightEntries)
      WeightPoint(
        id: e.id,
        day: e.day,
        kg: (e.value! / e.kind.scale * 10).round() / 10,
        mg: e.value!,
        note: e.note,
        revision: e.revision,
      ),
  ];

  final latest = points.last;
  final previous = points.length >= 2 ? points[points.length - 2] : null;

  double? delta;
  String? deltaText;
  if (previous != null) {
    delta = ((latest.kg - previous.kg) * 10).round() / 10;
    final sign = delta > 0 ? '+' : (delta < 0 ? '−' : '');
    final absDiff = formaNumber(delta.abs(), decimals: 1, trimFraction: false);
    deltaText = delta == 0 ? 'No change' : '$sign$absDiff kg';
  }

  return WeightSummary(
    latestKg: latest.kg,
    previousKg: previous?.kg,
    previousDay: previous?.day,
    deltaKg: delta,
    deltaText: deltaText,
    points: points,
    historyDesc: points.reversed.toList(),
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
    if (_workoutSetDay(set, days).startsWith(monthStr) &&
        set.exercise.kind == ResultKind.loadReps &&
        set.actual.loadMg != null &&
        set.actual.reps != null) {
      sessionIdsInMonth.add(set.sessionId);
      totalKg += (set.actual.loadMg! / 1000000.0) * set.actual.reps!;
    }
  }

  return MonthlyVolumeSummary(
    tonnageKg: totalKg,
    workoutCount: sessionIdsInMonth.length,
    monthName: formaMonths[now.month],
  );
}

List<MonthlyMetricPoint> calculateMonthlyVolumeHistory(
  WorkoutLibrary library, {
  required DateTime now,
}) {
  final days = _workoutSessionDays(library);
  final tonnageByMonth = <String, double>{};
  final sessionsByMonth = <String, Set<String>>{};

  for (final set in library.recordedSets) {
    if (set.exercise.kind != ResultKind.loadReps ||
        set.actual.loadMg == null ||
        set.actual.reps == null) {
      continue;
    }
    final day = _workoutSetDay(set, days);
    if (day.length < 7) continue;
    final monthKey = day.substring(0, 7);
    (sessionsByMonth[monthKey] ??= <String>{}).add(set.sessionId);
    final kg = (set.actual.loadMg! / 1000000.0) * set.actual.reps!;
    tonnageByMonth[monthKey] = (tonnageByMonth[monthKey] ?? 0) + kg;
  }

  return List.generate(12, (i) {
    final month = DateTime(now.year, now.month - 11 + i);
    final key = '${month.year}-${month.month.toString().padLeft(2, '0')}';
    final hasWorkouts = sessionsByMonth[key]?.isNotEmpty ?? false;
    return MonthlyMetricPoint(
      month: month,
      value: hasWorkouts ? tonnageByMonth[key] : null,
    );
  });
}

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
        ? 'custom:${(e.customName ?? 'other').trim().toLowerCase()}'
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
      deltaCm = ((currentCm - prevCm) * 10).round() / 10;
      final sign = deltaCm > 0 ? '+' : (deltaCm < 0 ? '−' : '');
      final absVal = formaNumber(
        deltaCm.abs(),
        decimals: 1,
        trimFraction: false,
      );
      deltaText = deltaCm == 0 ? 'No change' : '$sign$absVal cm';
    }

    result.add(
      BodyMeasurement(
        id: latest.id,
        kind: latest.kind,
        title: latest.title.trim(),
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

int isoWeekNumber(DateTime date) {
  final d = DateTime.utc(date.year, date.month, date.day);
  final thursday = d.add(Duration(days: DateTime.thursday - d.weekday));
  final firstOfYear = DateTime.utc(thursday.year, 1, 1);
  return (thursday.difference(firstOfYear).inDays ~/ 7) + 1;
}

MonthlyStreak calculateMonthlyStreak(
  WorkoutLibrary library, {
  required DateTime now,
}) => calculateMonthlyStreakForMonth(library, year: now.year, month: now.month);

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

int _compareAssistedSets(CompletedWorkoutSet a, CompletedWorkoutSet b) {
  final repCmp = (a.actual.reps ?? 0).compareTo(b.actual.reps ?? 0);
  if (repCmp != 0) return repCmp;
  // Lower assistance weight is better at the same rep count.
  return (b.actual.assistanceMg ?? 0).compareTo(a.actual.assistanceMg ?? 0);
}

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
    double prevBestScore = 0.0;
    CompletedWorkoutSet? prevBestSet;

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

      var isBetter = false;
      double score = 0.0;
      if (s.exercise.kind == ResultKind.assistedReps) {
        score = (s.actual.reps ?? 0).toDouble();
        isBetter = bestSet == null || _compareAssistedSets(s, bestSet) > 0;
      } else {
        score = switch (s.exercise.kind) {
          ResultKind.loadReps => _epley1Rm(
            (s.actual.loadMg ?? 0) / 1000000.0,
            s.actual.reps ?? 0,
          ),
          ResultKind.reps => (s.actual.reps ?? 0).toDouble(),
          ResultKind.duration => (s.actual.durationMs ?? 0) / 1000.0,
          ResultKind.durationDistance => (s.actual.distanceMm ?? 0) / 1000.0,
          ResultKind.assistedReps => (s.actual.reps ?? 0).toDouble(),
        };
        isBetter = bestSet == null || score > bestScore;
      }

      if (isBetter) {
        prevBestSet = bestSet;
        prevBestScore = bestScore;
        bestScore = score;
        bestSet = s;
      }
    }

    if (bestSet != null) {
      final metricStr = switch (bestSet.exercise.kind) {
        ResultKind.loadReps =>
          '${formaNumber(bestSet.actual.loadMg! / 1000000, decimals: 6)} × ${formaNumber(bestSet.actual.reps ?? 0, decimals: 0)}',
        ResultKind.reps => formaCount(bestSet.actual.reps ?? 0, 'rep'),
        ResultKind.duration => formaTime(
          ((bestSet.actual.durationMs ?? 0) ~/ 1000) * 1000,
        ),
        ResultKind.durationDistance =>
          '${formaTime(((bestSet.actual.durationMs ?? 0) ~/ 1000) * 1000)} · ${formaNumber((bestSet.actual.distanceMm ?? 0) / 1000.0, decimals: 3)} m',
        ResultKind.assistedReps => () {
          final reps = formaCount(bestSet!.actual.reps ?? 0, 'rep');
          final assistanceMg = bestSet.actual.assistanceMg ?? 0;
          if (assistanceMg <= 0) return reps;
          return '$reps · −${formaNumber(assistanceMg / 1000000.0, decimals: 1)} kg';
        }(),
      };

      String? deltaText;
      if (prevBestSet != null && bestSet.exercise.kind == ResultKind.loadReps) {
        final diff = bestScore - prevBestScore;
        if (diff > 0) {
          deltaText =
              '+${formaNumber(diff, decimals: 1, trimFraction: false)} kg e1RM vs previous';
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

Map<MuscleZoneId, MuscleLoadInfo> calculateMuscleLoad(
  WorkoutLibrary library, {
  required DateTime now,
  int days = 7,
}) {
  final span = days < 1 ? 1 : days;
  final periodStart = DateTime.utc(now.year, now.month, now.day - (span - 1));
  final periodStartStr = diaryDate(periodStart);
  final todayStr = diaryDate(now);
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

  return {
    for (final zone in MuscleZoneId.values)
      zone: MuscleLoadInfo(
        zone: zone,
        setHits: hits[zone] ?? 0,
        exercises: [
          for (final e in byExercise[zone]!.entries)
            (name: e.key, sets: e.value),
        ]..sort((a, b) => b.sets.compareTo(a.sets)),
      ),
  };
}

final _latPattern = RegExp(r'\b(lat|lats|latissimus)\b');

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
    if (ml.contains('back') || _latPattern.hasMatch(ml)) {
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
    ResultKind.loadReps => _epley1Rm(actual.loadMg! / 1000000, actual.reps!),
    ResultKind.reps => actual.reps!.toDouble(),
    ResultKind.duration => actual.durationMs! / 1000,
    // Assistance is not a strength score; distance alone ignores duration.
    _ => null,
  };
  return score != null && score > 0 ? score : null;
}
