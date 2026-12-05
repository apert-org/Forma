import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/core/identity/id_generator.dart';
import 'package:forma/core/time/clock.dart';

class FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 11, 1, 12);
}

class SequenceIds implements IdGenerator {
  int counter = 0;
  @override
  String next() =>
      '00000000-0000-4000-8000-${(++counter).toString().padLeft(12, '0')}';
}

void main() {
  late Directory directory;
  late File file;
  late AppDatabase db;
  late SequenceIds ids;
  final clock = FixedClock();

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('forma_database_');
    file = File('${directory.path}/forma.sqlite');
    db = AppDatabase(NativeDatabase(file));
    ids = SequenceIds();
  });

  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test('database initializes schema with foreign keys enabled', () async {
    final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fk.read<int>('foreign_keys'), 1);
  });

  test('workout session and sets maintain relational consistency', () async {
    final now = clock.timestampUtc();
    final sessionId = ids.next();

    await db
        .into(db.workoutSessions)
        .insert(
          WorkoutSessionsCompanion.insert(
            id: sessionId,
            payload: '{}',
            createdAt: now,
            updatedAt: now,
          ),
        );

    final setId = ids.next();
    await db
        .into(db.workoutSets)
        .insert(
          WorkoutSetsCompanion.insert(
            id: setId,
            sessionId: sessionId,
            exerciseId: 'bench_press',
            position: 0,
            payload: '{"reps": 10}',
            createdAt: now,
            updatedAt: now,
          ),
        );

    final sets = await (db.select(
      db.workoutSets,
    )..where((t) => t.sessionId.equals(sessionId))).get();
    expect(sets.length, 1);
    expect(sets.first.payload, '{"reps": 10}');
  });
}
