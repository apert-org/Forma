import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart' hide ProgressEntry;
import '../../../core/database/app_database.dart' as rows show ProgressEntry;
import '../../../core/identity/id_generator.dart';
import '../../../core/time/clock.dart';
import '../domain/progress_entry.dart';

class ProgressStore {
  ProgressStore(this.db, this.clock, this.ids);

  final AppDatabase db;
  final Clock clock;
  final IdGenerator ids;
  void Function()? ensureActive;

  SimpleSelectStatement<ProgressEntries, rows.ProgressEntry> _query() =>
      db.select(db.progressEntries);

  Stream<List<ProgressEntry>> watch() =>
      (_query()..where((r) => r.deletedAt.isNull())).watch().map((rows) {
        final entries = rows
            .map(
              (r) => ProgressEntry.fromJson(
                jsonDecode(r.payload) as Map<String, dynamic>,
                0,
                r.createdAt,
              ),
            )
            .toList();
        entries.sort((a, b) {
          final day = b.day.compareTo(a.day);
          if (day != 0) return day;
          final time = (b.createdAt ?? '').compareTo(a.createdAt ?? '');
          return time != 0 ? time : b.id.compareTo(a.id);
        });
        return entries;
      });

  Future<void> save(ProgressEntry entry, {ProgressEntry? expected}) async {
    entry.validate();
    await db.transaction(() async {
      ensureActive?.call();
      final old = await (_query()..where((r) => r.id.equals(entry.id)))
          .getSingleOrNull();
      final payload = jsonEncode(entry.toJson());
      if (old?.deletedAt != null) throw StaleProgressEdit();
      if (old?.payload == payload) return;
      if (old != null && jsonDecode(old.payload)['kind'] != entry.kind.name) {
        throw ArgumentError('Entry kind cannot change');
      }
      ensureActive?.call();
      if (expected != null &&
          (old == null || !_matches(old.payload, expected))) {
        throw StaleProgressEdit();
      }
      final now = clock.timestampUtc();
      await db
          .into(db.progressEntries)
          .insertOnConflictUpdate(
            ProgressEntriesCompanion.insert(
              id: entry.id,
              payload: payload,
              createdAt: old?.createdAt ?? now,
              updatedAt: now,
            ),
          );
    });
  }

  bool _matches(String payload, ProgressEntry entry) =>
      jsonEncode(
        ProgressEntry.fromJson(jsonDecode(payload) as Map<String, dynamic>)
            .toJson(),
      ) ==
      jsonEncode(entry.toJson());

  Future<void> delete(ProgressEntry entry) => db.transaction(() async {
    ensureActive?.call();
    final row = await (_query()..where((r) => r.id.equals(entry.id)))
        .getSingleOrNull();
    if (row == null) throw StaleProgressEdit();
    if (row.deletedAt != null) return;
    ensureActive?.call();
    if (!_matches(row.payload, entry)) throw StaleProgressEdit();
    final now = clock.timestampUtc();
    await (db.update(
      db.progressEntries,
    )..where((r) => r.id.equals(entry.id))).write(
      ProgressEntriesCompanion(deletedAt: Value(now), updatedAt: Value(now)),
    );
  });
}
