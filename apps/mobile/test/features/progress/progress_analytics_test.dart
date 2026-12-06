import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/progress/domain/progress_entry.dart';
import 'package:forma/features/workouts/domain/exercise.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

void main() {
  test('tonnage belongs to diary month once across UTC boundary; unknown load is absent', () {
    final exercise = ExerciseSnapshot(
      key: 'dumbbell',
      name: 'Dumbbells',
      kind: ResultKind.loadReps,
      muscles: [],
    );
    final fact = CompletedWorkoutSet(
      id: 'set',
      sessionId: 'session',
      exerciseId: 'dumbbell',
      position: 0,
      exercise: exercise,
      planned: const PlannedSet(),
      actual: const PlannedSet(loadMg: 12500000, reps: 8),
      completedAt: '2026-11-01T00:01:00Z',
      localRevision: 1,
    );
    final library = WorkoutLibrary(
      historySets: [fact],
      history: [
        WorkoutStart(
          id: 'session',
          day: '2026-10-31',
          zoneId: 'America/New_York',
          offsetMinutes: -240,
          startedAt: '2026-10-31T23:30:00Z',
          status: 'completed',
          template: SessionTemplate(
            id: 'template',
            title: 'Strength',
            exercises: [],
          ),
        ),
      ],
    );
    expect(
      calculateMonthlyVolume(library, now: DateTime(2026, 10)).tonnageKg,
      100,
    );
    expect(
      calculateMonthlyVolume(library, now: DateTime(2026, 11)).tonnageKg,
      0,
    );
    final points = calculateMonthlyVolumeHistory(
      library,
      now: DateTime(2026, 11),
    );
    expect(points.length, 12);
    expect(points[10].value, 100);
    expect(points[11].value, isNull);
    expect(points[0].month, DateTime(2025, 12));
  });

  test('unknown load never creates a zero record; known distance and time stay readable', () {
    CompletedWorkoutSet fact(String id, ResultKind kind, PlannedSet actual) =>
        CompletedWorkoutSet(
          id: id,
          sessionId: 'session',
          exerciseId: id,
          position: 0,
          exercise: ExerciseSnapshot(key: id, name: id, kind: kind),
          actual: actual,
          planned: const PlannedSet(),
          completedAt: '2026-11-02T10:00:00Z',
          localRevision: 1,
        );
    final unknown = fact(
      'unknown',
      ResultKind.loadReps,
      const PlannedSet(reps: 12),
    );
    expect(
      calculatePersonalRecords(WorkoutLibrary(historySets: [unknown])),
      isEmpty,
    );
    final records = calculatePersonalRecords(
      WorkoutLibrary(
        historySets: [
          unknown,
          fact(
            'distance',
            ResultKind.durationDistance,
            const PlannedSet(distanceMm: 1450500, durationMs: 90000),
          ),
          fact(
            'timer',
            ResultKind.duration,
            const PlannedSet(durationMs: 90000),
          ),
        ],
      ),
    );
    expect(
      records.singleWhere((r) => r.exerciseKey == 'distance').metric,
      '1,450.5 m',
    );
    expect(
      records.singleWhere((r) => r.exerciseKey == 'timer').metric,
      '01:30',
    );
  });

  group('Progress Analytics Domain Tests', () {
    test('calculateWeightSummary returns empty on empty list', () {
      final summary = calculateWeightSummary([]);
      expect(summary.isEmpty, isTrue);
      expect(summary.latestKg, isNull);
      expect(summary.deltaKg, isNull);
      expect(summary.points, isEmpty);
    });

    test('calculateWeightSummary calculates latest and delta correctly', () {
      final entries = [
        const ProgressEntry(
          id: 'w1',
          day: '2026-10-24',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.weight,
          value: 77100000, // 77.1 kg
        ),
        const ProgressEntry(
          id: 'w2',
          day: '2026-10-28',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.weight,
          value: 76600000, // 76.6 kg
        ),
        const ProgressEntry(
          id: 'w3',
          day: '2026-10-31',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.weight,
          value: 76200000, // 76.2 kg
          note: 'morning, fasted',
        ),
      ];

      final summary = calculateWeightSummary(entries);
      expect(summary.isEmpty, isFalse);
      expect(summary.latestKg, 76.2);
      expect(summary.previousKg, 76.6);
      expect(summary.deltaText, '−0.4 kg');
      expect(summary.points.length, 3);
      expect(summary.points.first.kg, 77.1);
      expect(summary.points.last.kg, 76.2);
      expect(summary.historyDesc.first.id, 'w3');
    });

    test('calculateMeasurements groups by kind and computes deltas', () {
      final entries = [
        const ProgressEntry(
          id: 'm1',
          day: '2026-09-28',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.waist,
          value: 840, // 84 cm
        ),
        const ProgressEntry(
          id: 'm2',
          day: '2026-10-28',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.waist,
          value: 820, // 82 cm
        ),
        const ProgressEntry(
          id: 'm3',
          day: '2026-10-28',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.chest,
          value: 1030, // 103 cm
        ),
      ];

      final list = calculateMeasurements(entries);
      expect(list.length, 2);

      final waist = list.firstWhere((m) => m.kind == ProgressKind.waist);
      expect(waist.currentCm, 82.0);
      expect(waist.deltaText, '−2.0 cm');

      final chest = list.firstWhere((m) => m.kind == ProgressKind.chest);
      expect(chest.currentCm, 103.0);
      expect(chest.deltaText, isNull); // only 1 measurement
    });

    test('calculateWeeklyVolumes calculates 7 weeks tonnage', () {
      final benchPress = ExerciseSnapshot(
        key: 'bench',
        name: 'Bench Press',
        kind: ResultKind.loadReps,
        muscles: ['Chest', 'Triceps'],
      );

      final now = DateTime(2026, 11, 3);
      final set1 = CompletedWorkoutSet(
        id: 's1',
        sessionId: 'sess1',
        exerciseId: 'bench',
        position: 0,
        exercise: benchPress,
        actual: const PlannedSet(
          loadMg: 80000000,
          reps: 10,
        ), // 80kg * 10 = 800 kg
        planned: const PlannedSet(loadMg: 80000000, reps: 10),
        completedAt: '2026-11-02T10:00:00Z',
        localRevision: 1,
      );

      final library = WorkoutLibrary(
        completedSets: [set1],
        history: [
          WorkoutStart(
            id: 'sess1',
            day: '2026-11-02',
            zoneId: 'UTC',
            offsetMinutes: 0,
            startedAt: '2026-11-02T10:00:00Z',
            template: SessionTemplate(id: 't1', title: 'Press', exercises: []),
          ),
        ],
      );

      final volumes = calculateWeeklyVolumes(library, now: now);
      expect(volumes.length, 7);
      expect(volumes.last.isCurrentWeek, isTrue);
      expect(volumes.last.tonnageKg, 800.0);
      expect(volumes.last.heightPercent, 1.0);
    });

    test('calculateMonthlyStreak returns trained days of month', () {
      final now = DateTime(2026, 10, 31);
      final library = WorkoutLibrary(
        history: [
          WorkoutStart(
            id: 'sess1',
            day: '2026-10-05',
            zoneId: 'UTC',
            offsetMinutes: 0,
            startedAt: '2026-10-05T10:00:00Z',
            template: SessionTemplate(id: 't1', title: 'Day 1', exercises: []),
          ),
          WorkoutStart(
            id: 'sess2',
            day: '2026-10-12',
            zoneId: 'UTC',
            offsetMinutes: 0,
            startedAt: '2026-10-12T10:00:00Z',
            template: SessionTemplate(id: 't2', title: 'Day 2', exercises: []),
          ),
          WorkoutStart(
            id: 'sess3',
            day: '2026-10-31',
            zoneId: 'UTC',
            offsetMinutes: 0,
            startedAt: '2026-10-31T10:00:00Z',
            template: SessionTemplate(id: 't3', title: 'Day 3', exercises: []),
          ),
          // Abandoned workouts are excluded.
          WorkoutStart(
            id: 'sess4',
            day: '2026-10-20',
            zoneId: 'UTC',
            offsetMinutes: 0,
            startedAt: '2026-10-20T10:00:00Z',
            status: 'abandoned',
            template: SessionTemplate(
              id: 't4',
              title: 'Abandoned',
              exercises: [],
            ),
          ),
        ],
      );

      final streak = calculateMonthlyStreak(library, now: now);
      expect(streak.month, 10);
      expect(streak.monthName, 'October');
      expect(streak.totalDays, 31);
      expect(streak.trainedDays, {5, 12, 31});
      expect(streak.totalWorkouts, 3);
    });

    test(
      'calculatePersonalRecords finds max set and designates main record',
      () {
        final deadlift = ExerciseSnapshot(
          key: 'deadlift',
          name: 'Deadlift',
          kind: ResultKind.loadReps,
          muscles: ['Back', 'Glutes'],
        );
        final bench = ExerciseSnapshot(
          key: 'bench',
          name: 'Bench Press',
          kind: ResultKind.loadReps,
          muscles: ['Chest'],
        );

        final library = WorkoutLibrary(
          completedSets: [
            CompletedWorkoutSet(
              id: 's1',
              sessionId: 'sess1',
              exerciseId: 'deadlift',
              position: 0,
              exercise: deadlift,
              actual: const PlannedSet(
                loadMg: 130000000,
                reps: 3,
              ), // 130 kg x 3
              planned: const PlannedSet(),
              completedAt: '2026-10-20T10:00:00Z',
              localRevision: 1,
            ),
            CompletedWorkoutSet(
              id: 's2',
              sessionId: 'sess2',
              exerciseId: 'deadlift',
              position: 0,
              exercise: deadlift,
              actual: const PlannedSet(
                loadMg: 140000000,
                reps: 3,
              ), // 140 kg x 3
              planned: const PlannedSet(),
              completedAt: '2026-10-28T10:00:00Z',
              localRevision: 1,
            ),
            CompletedWorkoutSet(
              id: 's3',
              sessionId: 'sess3',
              exerciseId: 'bench',
              position: 0,
              exercise: bench,
              actual: const PlannedSet(loadMg: 85000000, reps: 4), // 85 kg x 4
              planned: const PlannedSet(),
              completedAt: '2026-10-30T10:00:00Z',
              localRevision: 1,
            ),
          ],
        );

        final records = calculatePersonalRecords(library);
        expect(records.length, 2);
        expect(records.first.isMain, isTrue);
        expect(records.first.exerciseName, 'Deadlift');
        expect(records.first.metric, '140 × 3');
        expect(records.first.deltaText, '+10.0 kg vs previous');
        expect(records[1].exerciseName, 'Bench Press');
        expect(records[1].isMain, isFalse);
      },
    );

    test('calculateMuscleLoad maps muscles to zones and returns load info', () {
      final chestEx = ExerciseSnapshot(
        key: 'chestEx',
        name: 'Press',
        kind: ResultKind.loadReps,
        muscles: ['Chest', 'Hamstrings'],
      );

      final library = WorkoutLibrary(
        completedSets: [
          for (int i = 0; i < 5; i++)
            CompletedWorkoutSet(
              id: 'set_$i',
              sessionId: 'sess_$i',
              exerciseId: 'chestEx',
              position: 0,
              exercise: chestEx,
              actual: const PlannedSet(loadMg: 50000000, reps: 10),
              planned: const PlannedSet(),
              completedAt: '2026-11-02T10:00:00Z',
              localRevision: 1,
            ),
        ],
      );

      final load = calculateMuscleLoad(library, now: DateTime(2026, 11, 3));
      expect(load[MuscleZoneId.chest]?.setHits, 5);
      expect(load[MuscleZoneId.abs]?.setHits, 0);
      expect(load[MuscleZoneId.hamstrings]?.setHits, 5);
      expect(load[MuscleZoneId.arms]?.setHits, 0);
    });

    test('calculateWeightSummary sorts multiple entries on the same day by createdAt (40 -> 80 -> 90 kg)', () {
      final entries = [
        const ProgressEntry(
          id: 'z_id',
          day: '2026-11-07',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.weight,
          value: 40000000, // 40.0 kg
          createdAt: '2026-11-07T10:00:00Z',
        ),
        const ProgressEntry(
          id: 'a_id',
          day: '2026-11-07',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.weight,
          value: 80000000, // 80.0 kg
          createdAt: '2026-11-07T10:05:00Z',
        ),
        const ProgressEntry(
          id: 'm_id',
          day: '2026-11-07',
          zoneId: 'UTC',
          offsetMinutes: 0,
          kind: ProgressKind.weight,
          value: 90000000, // 90.0 kg
          createdAt: '2026-11-07T10:10:00Z',
        ),
      ];

      final summary = calculateWeightSummary(entries);
      expect(summary.latestKg, 90.0);
      expect(summary.previousKg, 80.0);
      expect(summary.deltaText, '+10.0 kg');
      expect(summary.points.map((p) => p.kg).toList(), [40.0, 80.0, 90.0]);
    });

    test('calculateMonthlyVolume sums tonnage for current month', () {
      final benchPress = ExerciseSnapshot(
        key: 'bench',
        name: 'Bench Press',
        kind: ResultKind.loadReps,
      );
      final library = WorkoutLibrary(
        history: [
          WorkoutStart(
            id: 'sess1',
            day: '2026-11-03',
            zoneId: 'UTC',
            offsetMinutes: 0,
            startedAt: '2026-11-03T10:00:00Z',
            template: SessionTemplate(id: 't1', title: 'Chest', exercises: []),
          ),
        ],
        completedSets: [
          CompletedWorkoutSet(
            id: 's1',
            sessionId: 'sess1',
            exerciseId: 'bench',
            position: 0,
            exercise: benchPress,
            actual: const PlannedSet(loadMg: 80000000, reps: 10), // 800 kg
            planned: const PlannedSet(),
            completedAt: '2026-11-03T10:15:00Z',
            localRevision: 1,
          ),
          CompletedWorkoutSet(
            id: 's2',
            sessionId: 'sess1',
            exerciseId: 'bench',
            position: 1,
            exercise: benchPress,
            actual: const PlannedSet(loadMg: 100000000, reps: 5), // 500 kg
            planned: const PlannedSet(),
            completedAt: '2026-11-03T10:20:00Z',
            localRevision: 1,
          ),
        ],
      );

      final monthly = calculateMonthlyVolume(
        library,
        now: DateTime(2026, 11, 7),
      );
      expect(monthly.tonnageKg, 1300.0);
      expect(monthly.workoutCount, 1);
      expect(monthly.monthName, 'November');
    });

    test('isoWeekNumber follows ISO-8601 week boundaries', () {
      expect(isoWeekNumber(DateTime(2025, 12, 29)), 1);
      expect(isoWeekNumber(DateTime(2026, 12, 31)), 53);
      expect(isoWeekNumber(DateTime(2021, 1, 1)), 53);
      expect(isoWeekNumber(DateTime(2024, 1, 1)), 1);
    });

    test('muscleZones maps catalog muscle labels accurately', () {
      expect(muscleZones(['Forearms']), {MuscleZoneId.arms});
      expect(muscleZones(['Grip']), {MuscleZoneId.arms});
      expect(muscleZones(['Glutes']), {MuscleZoneId.glutes});
      expect(muscleZones(['Upper Back']), {
        MuscleZoneId.back,
        MuscleZoneId.trapezius,
      });
      expect(muscleZones(['Lower Back']), {MuscleZoneId.back});
      expect(muscleZones(['Posterior Chain']), {
        MuscleZoneId.hamstrings,
        MuscleZoneId.glutes,
        MuscleZoneId.back,
      });
      expect(muscleZones(['Rear Delts']), {MuscleZoneId.shoulders});
      expect(muscleZones(['Adductors']), {MuscleZoneId.quads});
    });
  });
}
