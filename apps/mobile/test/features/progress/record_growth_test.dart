import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/progress/domain/progress_analytics.dart';
import 'package:forma/features/workouts/domain/exercise.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart';

CompletedWorkoutSet fact(
  String id,
  String key,
  String day,
  List<String> muscles,
  ResultKind kind,
  PlannedSet actual,
) => CompletedWorkoutSet(
  id: id,
  sessionId: day,
  exerciseId: key,
  position: 0,
  exercise: ExerciseSnapshot(key: key, name: key, kind: kind, muscles: muscles),
  planned: const PlannedSet(),
  actual: actual,
  completedAt: '${day}T12:00:00Z',
  localRevision: 1,
);

void main() {
  test('radar compares exercise with itself, averages ratios, keeps missing and single days unknown', () {
    final library = WorkoutLibrary(
      historySets: [
        fact(
          'a',
          'press',
          '2026-11-01',
          ['Chest', 'Triceps'],
          ResultKind.loadReps,
          const PlannedSet(loadMg: 40000000, reps: 10),
        ),
        // First-day best is the baseline, not the weaker first warm-up.
        fact(
          'b',
          'press',
          '2026-11-01',
          ['Chest', 'Triceps'],
          ResultKind.loadReps,
          const PlannedSet(loadMg: 50000000, reps: 10),
        ),
        fact(
          'c',
          'press',
          '2026-11-02',
          ['Chest', 'Triceps'],
          ResultKind.loadReps,
          const PlannedSet(loadMg: 60000000, reps: 10),
        ),
        fact(
          'd',
          'pushup',
          '2026-11-01',
          ['Chest'],
          ResultKind.reps,
          const PlannedSet(reps: 10),
        ),
        fact(
          'e',
          'pushup',
          '2026-11-03',
          ['Chest'],
          ResultKind.reps,
          const PlannedSet(reps: 15),
        ),
        fact(
          'f',
          'leg',
          '2026-11-02',
          ['Quads'],
          ResultKind.loadReps,
          const PlannedSet(loadMg: 100000000, reps: 5),
        ),
        fact(
          'g',
          'unknown',
          '2026-11-01',
          ['Back'],
          ResultKind.loadReps,
          const PlannedSet(reps: 10),
        ),
        fact(
          'h',
          'unknown',
          '2026-11-02',
          ['Back'],
          ResultKind.loadReps,
          const PlannedSet(reps: 20),
        ),
      ],
    );
    final growth = {for (final v in calculateRecordGrowth(library)) v.axis: v};
    expect(growth[RecordAxis.chest]!.percent, closeTo(35, 1e-8));
    expect(growth[RecordAxis.chest]!.exerciseCount, 2);
    expect(growth[RecordAxis.arms]!.percent, closeTo(20, 1e-8));
    expect(growth[RecordAxis.legs]!.percent, isNull);
    expect(growth[RecordAxis.back]!.percent, isNull);
    expect(growth[RecordAxis.core]!.percent, isNull);
  });

  test('known unchanged record is zero growth; assistance and distance are not mixed into it', () {
    final values = calculateRecordGrowth(
      WorkoutLibrary(
        historySets: [
          fact(
            'a',
            'plank',
            '2026-11-01',
            ['Abs'],
            ResultKind.duration,
            const PlannedSet(durationMs: 60000),
          ),
          fact(
            'b',
            'plank',
            '2026-11-02',
            ['Abs'],
            ResultKind.duration,
            const PlannedSet(durationMs: 50000),
          ),
          fact(
            'c',
            'pull',
            '2026-11-01',
            ['Back'],
            ResultKind.assistedReps,
            const PlannedSet(assistanceMg: 10000000, reps: 10),
          ),
          fact(
            'd',
            'pull',
            '2026-11-02',
            ['Back'],
            ResultKind.assistedReps,
            const PlannedSet(assistanceMg: 5000000, reps: 10),
          ),
        ],
      ),
    );
    expect(values.firstWhere((v) => v.axis == RecordAxis.core).percent, 0);
    expect(values.firstWhere((v) => v.axis == RecordAxis.back).percent, isNull);
  });
}
