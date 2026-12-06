import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart' hide ProgressEntry;
import 'package:forma/core/identity/id_generator.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/progress/data/progress_store.dart';
import 'package:forma/features/progress/domain/progress_entry.dart';
import 'package:forma/features/workouts/domain/workout_plan.dart'
    show parseQuantity;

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
  late AppDatabase db;
  late ProgressStore store;
  late Directory directory;
  late File file;
  final clock = FixedClock();
  late SequenceIds ids;

  ProgressEntry entry({
    String id = 'entry',
    int value = 70125000,
    String day = '2026-10-31',
  }) => ProgressEntry(
    id: id,
    day: day,
    zoneId: 'Europe/Moscow',
    offsetMinutes: 180,
    kind: ProgressKind.weight,
    value: value,
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('forma_progress_');
    file = File('${directory.path}/db.sqlite');
    db = AppDatabase(NativeDatabase(file));
    ids = SequenceIds();
    store = ProgressStore(db, clock, ids);
  });

  tearDown(() async {
    await db.close();
    await directory.delete(recursive: true);
  });

  test(
    'saving, editing and soft deleting progress entries survive reopen',
    () async {
      expect(parseQuantity('70,125', 1000000), 70125000);
      await store.save(entry());
      await store.save(entry(id: 'second', value: 70200000));

      // Update first entry
      await store.save(entry(value: 70300000, day: '2026-10-30'));

      await db.close();
      db = AppDatabase(NativeDatabase(file));
      store = ProgressStore(db, clock, ids);

      final entries = await store.watch().first;
      expect(entries, hasLength(2));
      final edited = entries.firstWhere((e) => e.id == 'entry');
      expect(edited.value, 70300000);
      expect(edited.day, '2026-10-30');
      expect(edited.zoneId, 'Europe/Moscow');

      // Soft delete
      await store.delete(edited);
      final remaining = await store.watch().first;
      expect(remaining, hasLength(1));
      expect(remaining.first.id, 'second');
    },
  );

  test('stale weight editor cannot overwrite or delete a newer snapshot at the same timestamp', () async {
    await store.save(entry());
    final stale = (await store.watch().first).single;
    await store.save(entry(value: 72000000), expected: stale);
    await expectLater(
      store.save(entry(value: 73000000), expected: stale),
      throwsA(isA<StaleProgressEdit>()),
    );
    await expectLater(store.delete(stale), throwsA(isA<StaleProgressEdit>()));
    expect((await store.watch().first).single.value, 72000000);
    await db.close();
    db = AppDatabase(NativeDatabase(file));
    store = ProgressStore(db, clock, ids);
    expect((await store.watch().first).single.value, 72000000);
  });

  test('validates progress entry constraints', () {
    expect(
      () => ProgressEntry(
        id: '',
        day: '2026-10-31',
        zoneId: 'UTC',
        offsetMinutes: 0,
        kind: ProgressKind.weight,
        value: 70000000,
      ).validate(),
      throwsA(isA<ArgumentError>()),
    );

    expect(
      () => ProgressEntry(
        id: '1',
        day: '2026-10-31',
        zoneId: 'UTC',
        offsetMinutes: 0,
        kind: ProgressKind.weight,
        value: -5,
      ).validate(),
      throwsA(isA<ArgumentError>()),
    );
  });
}
