import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../domain/settings_preferences.dart';

class SettingsStore {
  SettingsStore(this._db, [this.id = 'default']);

  final AppDatabase _db;
  final String id;
  void Function()? ensureActive;

  Future<SettingsPreferences> load() async {
    final row = await (_db.select(
      _db.workoutRestPreferences,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null) return const SettingsPreferences();
    try {
      final json = jsonDecode(row.payload) as Map<String, dynamic>;
      return SettingsPreferences.fromJson(json);
    } catch (_) {
      return const SettingsPreferences();
    }
  }

  Stream<SettingsPreferences> watch() {
    return (_db.select(
      _db.workoutRestPreferences,
    )..where((t) => t.id.equals(id))).watchSingleOrNull().map((row) {
      if (row == null) return const SettingsPreferences();
      try {
        final json = jsonDecode(row.payload) as Map<String, dynamic>;
        return SettingsPreferences.fromJson(json);
      } catch (_) {
        return const SettingsPreferences();
      }
    });
  }

  Future<void> save(SettingsPreferences preferences) =>
      _db.transaction(() async {
        ensureActive?.call();
        var merged = <String, dynamic>{};
        final row = await (_db.select(
          _db.workoutRestPreferences,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (row != null) {
          try {
            final previous = jsonDecode(row.payload);
            if (previous is Map<String, dynamic>) {
              merged = Map<String, dynamic>.of(previous);
            }
          } catch (_) {}
        }
        merged.addAll(preferences.toJson());

        await _db
            .into(_db.workoutRestPreferences)
            .insertOnConflictUpdate(
              WorkoutRestPreferencesCompanion.insert(
                id: id,
                payload: jsonEncode(merged),
              ),
            );
      });
}
