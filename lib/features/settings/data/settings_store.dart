import 'dart:convert';

import '../../../core/database/app_database.dart';
import '../domain/settings_preferences.dart';

/// Persists app appearance (`theme`) strictly without overwriting rest-timer
/// keys (`sound`, `vibration`, `notifications`) owned by `WorkoutStore`.
class SettingsStore {
  SettingsStore(this._db, [this.id = 'default']);

  final AppDatabase _db;
  final String id;

  Future<SettingsPreferences> load() async {
    final row = await (_db.select(
      _db.workoutRestPreferences,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    return _decode(row?.payload);
  }

  Stream<SettingsPreferences> watch() =>
      (_db.select(_db.workoutRestPreferences)..where((t) => t.id.equals(id)))
          .watchSingleOrNull()
          .map((row) => _decode(row?.payload));

  Future<void> save(SettingsPreferences preferences) =>
      _db.transaction(() async {
        var merged = <String, dynamic>{};
        final row = await (_db.select(
          _db.workoutRestPreferences,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (row != null) {
          try {
            final previous = jsonDecode(row.payload);
            if (previous is Map) {
              merged = Map<String, dynamic>.from(previous);
            }
          } catch (_) {}
        }
        merged['theme'] = preferences.theme.name;

        await _db
            .into(_db.workoutRestPreferences)
            .insertOnConflictUpdate(
              WorkoutRestPreferencesCompanion.insert(
                id: id,
                payload: jsonEncode(merged),
              ),
            );
      });

  static SettingsPreferences _decode(String? payload) {
    if (payload == null) return const SettingsPreferences();
    try {
      final json = jsonDecode(payload);
      if (json is Map) {
        return SettingsPreferences.fromJson(Map<String, dynamic>.from(json));
      }
      return const SettingsPreferences();
    } catch (_) {
      return const SettingsPreferences();
    }
  }
}
