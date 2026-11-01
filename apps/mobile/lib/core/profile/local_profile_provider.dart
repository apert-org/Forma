import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/local_storage.dart';
import '../database/app_database.dart' hide LocalProfile;
import '../time/clock.dart';
import 'local_profile.dart';

export 'local_profile.dart';

final activeProfileProvider =
    AsyncNotifierProvider<LocalProfileController, LocalProfile>(
      LocalProfileController.new,
      retry: (_, _) => null,
    );

class LocalProfileController extends AsyncNotifier<LocalProfile> {
  @override
  Future<LocalProfile> build() => _loadOrCreate();

  Future<LocalProfile> _loadOrCreate() async {
    final db = ref.read(databaseProvider);
    var row = await (db.select(db.localProfiles)..limit(1)).getSingleOrNull();
    if (row == null) {
      final now = ref.read(clockProvider).timestampUtc();
      await db
          .into(db.localProfiles)
          .insert(
            LocalProfilesCompanion.insert(
              id: localProfileId,
              createdAt: now,
              updatedAt: now,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      row = await (db.select(db.localProfiles)..limit(1)).getSingle();
    }
    return LocalProfile(id: row.id, displayName: row.displayName);
  }

  Future<void> ensureExists() async {
    final profile = await _loadOrCreate();
    state = AsyncData(profile);
  }

  Future<void> updateDisplayName(String? name) async {
    final db = ref.read(databaseProvider);
    final now = ref.read(clockProvider).timestampUtc();
    final trimmed = name?.trim();
    final normalized = (trimmed == null || trimmed.isEmpty) ? null : trimmed;

    await db.transaction(() async {
      var row = await (db.select(db.localProfiles)..limit(1)).getSingleOrNull();
      if (row == null) {
        await db
            .into(db.localProfiles)
            .insert(
              LocalProfilesCompanion.insert(
                id: localProfileId,
                displayName: Value(normalized),
                createdAt: now,
                updatedAt: now,
              ),
              mode: InsertMode.insertOrIgnore,
            );
      } else {
        await (db.update(
          db.localProfiles,
        )..where((t) => t.id.equals(row.id))).write(
          LocalProfilesCompanion(
            displayName: Value(normalized),
            updatedAt: Value(now),
          ),
        );
      }
    });

    final updated = await _loadOrCreate();
    state = AsyncData(updated);
  }
}
