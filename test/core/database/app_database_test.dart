import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/core/time/clock.dart';

import '../../support/test_helpers.dart';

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

  test('database enables foreign keys, WAL mode, and busy timeout', () async {
    final fk = await db.customSelect('PRAGMA foreign_keys').getSingle();
    expect(fk.read<int>('foreign_keys'), 1);

    final journal = await db.customSelect('PRAGMA journal_mode').getSingle();
    expect(journal.read<String>('journal_mode').toLowerCase(), 'wal');

    final timeout = await db.customSelect('PRAGMA busy_timeout').getSingle();
    expect(timeout.read<int>('timeout'), 5000);
  });

  test('fresh schema creates v6 performance indexes', () async {
    final rows = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'index'")
        .get();
    final names = rows.map((r) => r.read<String>('name')).toSet();
    expect(names, contains('progress_entries_deleted_idx'));
    expect(names, contains('assistant_operations_lookup_idx'));
    expect(names, contains('nutrition_targets_effective_deleted_idx'));
  });

  test('migrates frozen schema_v1.sql cleanly to schema v6', () async {
    final v1File = File('${directory.path}/forma_v1.sqlite');
    final schemaSql = File('test/core/database/fixtures/schema_v1.sql')
        .readAsStringSync();
    final seedDb = NativeDatabase(
      v1File,
      setup: (raw) {
        raw.execute(schemaSql);
        raw.execute('PRAGMA user_version = 1');
      },
    );
    final migrated = AppDatabase(seedDb);
    try {
      expect(migrated.schemaVersion, 6);
      final version = await migrated
          .customSelect('PRAGMA user_version')
          .getSingle();
      expect(version.read<int>('user_version'), 6);

      final tables =
          (await migrated
                  .customSelect(
                    "SELECT name FROM sqlite_master WHERE type = 'table'",
                  )
                  .get())
              .map((r) => r.read<String>('name'))
              .toSet();
      expect(tables, contains('assistant_operations'));
      expect(tables, contains('nutrition_product_photos'));
      expect(tables, contains('assistant_threads'));
      expect(tables, contains('assistant_thread_photos'));

      final indexes =
          (await migrated
                  .customSelect(
                    "SELECT name FROM sqlite_master WHERE type = 'index'",
                  )
                  .get())
              .map((r) => r.read<String>('name'))
              .toSet();
      expect(indexes, contains('progress_entries_deleted_idx'));
      expect(indexes, contains('assistant_operations_lookup_idx'));
      expect(indexes, contains('nutrition_targets_effective_deleted_idx'));
    } finally {
      await migrated.close();
    }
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
