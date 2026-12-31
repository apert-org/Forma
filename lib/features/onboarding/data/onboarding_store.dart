import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../core/database/app_database.dart';
import '../../../core/time/clock.dart';

class OnboardingStore {
  OnboardingStore(this.db, this.clock, [this.id = 'default']);

  final AppDatabase db;
  final Clock clock;
  final String id;

  Future<Map<String, dynamic>?> load() async {
    final row = await (db.select(
      db.workoutSetup,
    )..where((r) => r.id.equals(id))).getSingleOrNull();
    return row == null ? null : jsonDecode(row.payload) as Map<String, dynamic>;
  }

  Future<void> save(Map<String, dynamic> payload) => db.transaction(() async {
    await db
        .into(db.workoutSetup)
        .insertOnConflictUpdate(
          WorkoutSetupCompanion.insert(id: id, payload: jsonEncode(payload)),
        );
    final profile = await (db.select(
      db.localProfiles,
    )..limit(1)).getSingleOrNull();
    if (profile != null) {
      await (db.update(
        db.localProfiles,
      )..where((r) => r.id.equals(profile.id))).write(
        LocalProfilesCompanion(
          displayName: !payload.containsKey('name')
              ? const Value.absent()
              : Value(
                  (payload['name'] as String?)?.trim().isEmpty != false
                      ? null
                      : (payload['name'] as String).trim(),
                ),
          updatedAt: Value(clock.timestampUtc()),
        ),
      );
    }
  });
}
