import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../app/app_version.dart';
import '../../../core/database/app_database.dart' hide LocalProfile;
import '../../../core/profile/local_profile.dart';
import '../../../core/time/clock.dart';
import '../../nutrition/domain/food_product.dart';
import '../domain/export_archive.dart';

class DataTransferStore {
  DataTransferStore(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;
  void Function()? ensureActive;

  static const int currentExportVersion = 1;
  static const int currentSchemaVersion = 5;
  static const int maxBackupSizeBytes = 50 * 1024 * 1024; // 50 MB

  /// Export all local data into a single portable archive structure.
  Future<Map<String, dynamic>> exportData() => _db.transaction(() async {
    ensureActive?.call();
    final profileRow = await (_db.select(_db.localProfiles)).getSingleOrNull();
    final diaryPrefsRow = await (_db.select(_db.diaryPreferences))
        .getSingleOrNull();
    final restPrefsRow = await (_db.select(_db.workoutRestPreferences))
        .getSingleOrNull();
    final setupRow = await (_db.select(_db.workoutSetup)).getSingleOrNull();

    final programs = await (_db.select(_db.workoutPrograms)).get();
    final customExercises = await (_db.select(_db.workoutCustomExercises))
        .get();
    final occurrences = await (_db.select(_db.workoutOccurrences)).get();
    final sessions = await (_db.select(_db.workoutSessions)).get();
    final sets = await (_db.select(_db.workoutSets)).get();
    final workoutFavorites = await (_db.select(_db.workoutFavorites)).get();
    final workoutSelection = await (_db.select(_db.workoutSelection)).get();

    final products = await (_db.select(_db.nutritionProducts)).get();
    final nutritionFavorites = await (_db.select(_db.nutritionFavorites)).get();
    final recipes = await (_db.select(_db.nutritionRecipes)).get();
    final diaryEntries = await (_db.select(_db.nutritionDiaryEntries)).get();
    final waterEntries = await (_db.select(_db.nutritionWaterEntries)).get();
    final targets = await (_db.select(_db.nutritionTargets)).get();

    final progress = await (_db.select(_db.progressEntries)).get();
    ensureActive?.call();

    return {
      'forma_export_version': currentExportVersion,
      'schema_version': currentSchemaVersion,
      'app_version': appVersion,
      'exported_at': _clock.timestampUtc(),
      'account_id': profileRow?.id,
      'profile': profileRow != null
          ? {
              'id': profileRow.id,
              'display_name': profileRow.displayName,
              'created_at': profileRow.createdAt,
              'updated_at': profileRow.updatedAt,
            }
          : null,
      'preferences': diaryPrefsRow != null
          ? {
              'food_enabled': diaryPrefsRow.foodEnabled != 0,
              'water_enabled': diaryPrefsRow.waterEnabled != 0,
              'quick_water_ml': diaryPrefsRow.quickWaterMl,
            }
          : null,
      'settings': restPrefsRow != null
          ? jsonDecode(restPrefsRow.payload)
          : null,
      'setup': setupRow != null ? jsonDecode(setupRow.payload) : null,
      'workouts': {
        'programs': programs
            .map(
              (p) => {
                'id': p.id,
                'payload': p.payload,
                'created_at': p.createdAt,
                'updated_at': p.updatedAt,
                'deleted_at': p.deletedAt,
              },
            )
            .toList(),
        'custom_exercises': customExercises
            .map(
              (e) => {
                'id': e.id,
                'payload': e.payload,
                'created_at': e.createdAt,
                'updated_at': e.updatedAt,
                'deleted_at': e.deletedAt,
              },
            )
            .toList(),
        'occurrences': occurrences
            .map(
              (o) => {
                'id': o.id,
                'payload': o.payload,
                'created_at': o.createdAt,
                'updated_at': o.updatedAt,
                'deleted_at': o.deletedAt,
              },
            )
            .toList(),
        'sessions': sessions
            .map(
              (s) => {
                'id': s.id,
                'payload': s.payload,
                'created_at': s.createdAt,
                'updated_at': s.updatedAt,
                'deleted_at': s.deletedAt,
              },
            )
            .toList(),
        'sets': sets
            .map(
              (st) => {
                'id': st.id,
                'session_id': st.sessionId,
                'exercise_id': st.exerciseId,
                'position': st.position,
                'payload': st.payload,
                'created_at': st.createdAt,
                'updated_at': st.updatedAt,
                'deleted_at': st.deletedAt,
              },
            )
            .toList(),
        'favorites': workoutFavorites
            .map(
              (f) => {
                'id': f.id,
                'payload': f.payload,
                'created_at': f.createdAt,
                'updated_at': f.updatedAt,
                'deleted_at': f.deletedAt,
              },
            )
            .toList(),
        'selection': workoutSelection
            .map(
              (s) => {
                'id': s.id,
                'payload': s.payload,
                'created_at': s.createdAt,
                'updated_at': s.updatedAt,
                'deleted_at': s.deletedAt,
              },
            )
            .toList(),
      },
      'nutrition': {
        'products': products
            .map(
              (p) => {
                'id': p.id,
                'payload': p.payload,
                'created_at': p.createdAt,
                'updated_at': p.updatedAt,
                'deleted_at': p.deletedAt,
              },
            )
            .toList(),
        'favorites': nutritionFavorites
            .map(
              (f) => {
                'id': f.id,
                'created_at': f.createdAt,
                'updated_at': f.updatedAt,
                'deleted_at': f.deletedAt,
              },
            )
            .toList(),
        'recipes': recipes
            .map(
              (r) => {
                'id': r.id,
                'title': r.title,
                'ingredients_payload': r.ingredientsPayload,
                'yield_grams': r.yieldGrams,
                'yield_portions': r.yieldPortions,
                'energy_kcal_per_100g': r.energyKcalPer100g,
                'protein_g_per_100g': r.proteinGPer100g,
                'fat_g_per_100g': r.fatGPer100g,
                'carbs_g_per_100g': r.carbsGPer100g,
                'created_at': r.createdAt,
                'updated_at': r.updatedAt,
                'deleted_at': r.deletedAt,
              },
            )
            .toList(),
        'diary_entries': diaryEntries
            .map(
              (e) => {
                'id': e.id,
                'diary_date': e.diaryDate,
                'zone_id': e.zoneId,
                'offset_minutes': e.offsetMinutes,
                'meal': e.meal,
                'product_id': e.productId,
                'recipe_id': e.recipeId,
                'name_snapshot': e.nameSnapshot,
                'grams': e.grams,
                'portion_name': e.portionName,
                'energy_kcal': e.energyKcal,
                'protein_g': e.proteinG,
                'fat_g': e.fatG,
                'carbs_g': e.carbsG,
                'completeness': e.completeness,
                'note': e.note,
                'created_at': e.createdAt,
                'updated_at': e.updatedAt,
                'deleted_at': e.deletedAt,
              },
            )
            .toList(),
        'water_entries': waterEntries
            .map(
              (w) => {
                'id': w.id,
                'diary_date': w.diaryDate,
                'zone_id': w.zoneId,
                'offset_minutes': w.offsetMinutes,
                'volume_ml': w.volumeMl,
                'recorded_at': w.recordedAt,
                'deleted_at': w.deletedAt,
              },
            )
            .toList(),
        'targets': targets
            .map(
              (t) => {
                'id': t.id,
                'effective_from': t.effectiveFrom,
                'effective_to': t.effectiveTo,
                'energy_kcal': t.energyKcal,
                'protein_g': t.proteinG,
                'fat_g': t.fatG,
                'carbs_g': t.carbsG,
                'water_ml': t.waterMl,
                'source': t.source,
                'created_at': t.createdAt,
                'updated_at': t.updatedAt,
                'deleted_at': t.deletedAt,
              },
            )
            .toList(),
      },
      'progress': {
        'entries': progress
            .map(
              (pr) => {
                'id': pr.id,
                'payload': pr.payload,
                'created_at': pr.createdAt,
                'updated_at': pr.updatedAt,
                'deleted_at': pr.deletedAt,
              },
            )
            .toList(),
      },
    };
  });

  /// Transactionally import backup data without replacing existing records.
  Future<ImportSummary> importData(
    Map<String, dynamic> data,
  ) => _db.transaction(() async {
    ensureActive?.call();
    int inserted = 0;
    int skipped = 0;

    final workouts = data['workouts'] as Map<String, dynamic>? ?? const {};
    final nutrition = data['nutrition'] as Map<String, dynamic>? ?? const {};
    final progress = data['progress'] as Map<String, dynamic>? ?? const {};

    Future<void> mergeEntities(
      List<dynamic>? items, {
      required Future<dynamic> Function(String id) findExisting,
      required Future<void> Function(Map<String, dynamic> item) insertRow,
      Future<bool> Function(Map<String, dynamic> item)? shouldSkip,
    }) async {
      if (items == null) return;
      for (final raw in items) {
        if (raw is! Map<String, dynamic>) continue;
        final id = raw['id'] as String?;
        if (id == null) continue;
        if (shouldSkip != null && await shouldSkip(raw)) {
          skipped++;
          continue;
        }
        final existing = await findExisting(id);
        if (existing == null) {
          await insertRow(raw);
          inserted++;
        } else {
          skipped++;
        }
      }
    }

    final now = _clock.timestampUtc();
    final profile = await _db.select(_db.localProfiles).getSingleOrNull();
    if (profile != null && data['account_id'] != profile.id) {
      throw const BackupValidationException(
        'Backup belongs to a different profile',
      );
    }
    final owner = profile?.id ?? localProfileId;
    if (profile != null &&
        profile.displayName == null &&
        data['profile'] is Map) {
      final name = (data['profile'] as Map)['display_name'] as String?;
      if (name != null && name.trim().isNotEmpty) {
        await (_db.update(_db.localProfiles)..where((t) => t.id.equals(owner)))
            .write(LocalProfilesCompanion(displayName: Value(name)));
      }
    }
    if (data['preferences'] is Map &&
        await _db.select(_db.diaryPreferences).getSingleOrNull() == null) {
      final prefs = data['preferences'] as Map;
      await _db
          .into(_db.diaryPreferences)
          .insert(
            DiaryPreferencesCompanion.insert(
              id: owner,
              foodEnabled: Value(prefs['food_enabled'] == false ? 0 : 1),
              waterEnabled: Value(prefs['water_enabled'] == false ? 0 : 1),
              quickWaterMl: Value(prefs['quick_water_ml'] as int? ?? 250),
              createdAt: now,
              updatedAt: now,
            ),
          );
    }
    if (data['setup'] is Map &&
        await _db.select(_db.workoutSetup).getSingleOrNull() == null) {
      await _db
          .into(_db.workoutSetup)
          .insert(
            WorkoutSetupCompanion.insert(
              id: 'default',
              payload: jsonEncode(data['setup']),
            ),
          );
    }
    if (data['settings'] is Map &&
        await _db.select(_db.workoutRestPreferences).getSingleOrNull() ==
            null) {
      await _db
          .into(_db.workoutRestPreferences)
          .insert(
            WorkoutRestPreferencesCompanion.insert(
              id: 'default',
              payload: jsonEncode(data['settings']),
            ),
          );
    }
    // Workouts
    await mergeEntities(
      workouts['programs'] as List?,
      findExisting: (id) => (_db.select(
        _db.workoutPrograms,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.workoutPrograms)
          .insert(
            WorkoutProgramsCompanion.insert(
              id: item['id'] as String,
              payload: item['payload'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    await mergeEntities(
      workouts['custom_exercises'] as List?,
      findExisting: (id) => (_db.select(
        _db.workoutCustomExercises,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.workoutCustomExercises)
          .insert(
            WorkoutCustomExercisesCompanion.insert(
              id: item['id'] as String,
              payload: item['payload'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    await mergeEntities(
      workouts['occurrences'] as List?,
      findExisting: (id) => (_db.select(
        _db.workoutOccurrences,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.workoutOccurrences)
          .insert(
            WorkoutOccurrencesCompanion.insert(
              id: item['id'] as String,
              payload: item['payload'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    final skippedActiveSessions = <String>{};
    await mergeEntities(
      workouts['sessions'] as List?,
      findExisting: (id) => (_db.select(
        _db.workoutSessions,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      shouldSkip: (item) async {
        final payload = item['payload'];
        if (payload is! String) return false;
        try {
          final decoded = jsonDecode(payload);
          if (decoded is Map && decoded['status'] == 'active') {
            skippedActiveSessions.add(item['id'] as String);
            return true;
          }
        } catch (_) {}
        return false;
      },
      insertRow: (item) => _db
          .into(_db.workoutSessions)
          .insert(
            WorkoutSessionsCompanion.insert(
              id: item['id'] as String,
              payload: item['payload'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    await mergeEntities(
      workouts['sets'] as List?,
      findExisting: (id) => (_db.select(
        _db.workoutSets,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      shouldSkip: (item) async {
        final sid = item['session_id'];
        if (sid is String && skippedActiveSessions.contains(sid)) return true;
        if (item['deleted_at'] != null) return false;
        final eid = item['exercise_id'];
        final pos = item['position'];
        if (sid is! String || eid is! String || pos is! int) return false;
        final slot = await _db
            .customSelect(
              'SELECT id FROM workout_sets WHERE session_id = ? AND exercise_id = ? AND position = ? AND deleted_at IS NULL LIMIT 1',
              variables: [Variable(sid), Variable(eid), Variable(pos)],
            )
            .getSingleOrNull();
        return slot != null;
      },
      insertRow: (item) => _db
          .into(_db.workoutSets)
          .insert(
            WorkoutSetsCompanion.insert(
              id: item['id'] as String,
              sessionId: item['session_id'] as String,
              exerciseId: item['exercise_id'] as String,
              position: item['position'] as int,
              payload: item['payload'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    await mergeEntities(
      workouts['favorites'] as List?,
      findExisting: (id) => (_db.select(
        _db.workoutFavorites,
      )..where((t) => t.id.equals(id))).getSingleOrNull(),
      shouldSkip: (item) async {
        final payload = item['payload'];
        if (payload is! String) return false;
        try {
          final decoded = jsonDecode(payload);
          final key = decoded is Map ? decoded['exercise_key'] : null;
          if (key is! String || key.isEmpty) return false;
          final conflict = await _db
              .customSelect(
                "SELECT id FROM workout_favorites WHERE json_extract(payload, '\$.exercise_key') = ? LIMIT 1",
                variables: [Variable(key)],
              )
              .getSingleOrNull();
          return conflict != null;
        } catch (_) {
          return false;
        }
      },
      insertRow: (item) => _db
          .into(_db.workoutFavorites)
          .insert(
            WorkoutFavoritesCompanion.insert(
              id: item['id'] as String,
              payload: item['payload'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );
    await mergeEntities(
      workouts['selection'] as List?,
      findExisting: (id) => (_db.select(
        _db.workoutSelection,
      )..where((t) => t.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.workoutSelection)
          .insert(
            WorkoutSelectionCompanion.insert(
              id: item['id'] as String,
              payload: item['payload'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );
    // Nutrition
    await mergeEntities(
      nutrition['products'] as List?,
      findExisting: (id) => (_db.select(
        _db.nutritionProducts,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) {
        if (profile != null) {
          final product = FoodProduct.fromJson(
            jsonDecode(item['payload'] as String) as Map<String, dynamic>,
          );
          if (product.id != item['id'] || product.accountId != owner) {
            throw const BackupValidationException(
              'Product belongs to a different profile',
            );
          }
        }
        return _db
            .into(_db.nutritionProducts)
            .insert(
              NutritionProductsCompanion.insert(
                id: item['id'] as String,
                payload: item['payload'] as String,
                createdAt: item['created_at'] as String,
                updatedAt: item['updated_at'] as String,
                deletedAt: Value(item['deleted_at'] as String?),
              ),
            );
      },
    );

    await mergeEntities(
      nutrition['recipes'] as List?,
      findExisting: (id) => (_db.select(
        _db.nutritionRecipes,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionRecipes)
          .insert(
            NutritionRecipesCompanion.insert(
              id: item['id'] as String,
              title: item['title'] as String,
              ingredientsPayload: item['ingredients_payload'] as String,
              yieldGrams: Value((item['yield_grams'] as num?)?.toDouble()),
              yieldPortions: Value(item['yield_portions'] as int?),
              energyKcalPer100g: Value(
                (item['energy_kcal_per_100g'] as num?)?.toDouble(),
              ),
              proteinGPer100g: Value(
                (item['protein_g_per_100g'] as num?)?.toDouble(),
              ),
              fatGPer100g: Value((item['fat_g_per_100g'] as num?)?.toDouble()),
              carbsGPer100g: Value(
                (item['carbs_g_per_100g'] as num?)?.toDouble(),
              ),
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    await mergeEntities(
      nutrition['diary_entries'] as List?,
      findExisting: (id) => (_db.select(
        _db.nutritionDiaryEntries,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionDiaryEntries)
          .insert(
            NutritionDiaryEntriesCompanion.insert(
              id: item['id'] as String,
              diaryDate: item['diary_date'] as String,
              zoneId: item['zone_id'] as String,
              offsetMinutes: item['offset_minutes'] as int,
              meal: item['meal'] as String,
              nameSnapshot: item['name_snapshot'] as String,
              grams: (item['grams'] as num).toDouble(),
              productId: Value(item['product_id'] as String?),
              recipeId: Value(item['recipe_id'] as String?),
              portionName: Value(item['portion_name'] as String?),
              note: Value(item['note'] as String?),
              energyKcal: Value((item['energy_kcal'] as num?)?.toDouble()),
              proteinG: Value((item['protein_g'] as num?)?.toDouble()),
              fatG: Value((item['fat_g'] as num?)?.toDouble()),
              carbsG: Value((item['carbs_g'] as num?)?.toDouble()),
              completeness: Value(item['completeness'] as int? ?? 1),
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    await mergeEntities(
      nutrition['water_entries'] as List?,
      findExisting: (id) => (_db.select(
        _db.nutritionWaterEntries,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionWaterEntries)
          .insert(
            NutritionWaterEntriesCompanion.insert(
              id: item['id'] as String,
              diaryDate: item['diary_date'] as String,
              zoneId: item['zone_id'] as String,
              offsetMinutes: item['offset_minutes'] as int,
              volumeMl: item['volume_ml'] as int,
              recordedAt: item['recorded_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    await mergeEntities(
      nutrition['favorites'] as List?,
      findExisting: (id) => (_db.select(
        _db.nutritionFavorites,
      )..where((t) => t.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionFavorites)
          .insert(
            NutritionFavoritesCompanion.insert(
              id: item['id'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );
    await mergeEntities(
      nutrition['targets'] as List?,
      findExisting: (id) => (_db.select(
        _db.nutritionTargets,
      )..where((t) => t.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionTargets)
          .insert(
            NutritionTargetsCompanion.insert(
              id: item['id'] as String,
              effectiveFrom: item['effective_from'] as String,
              effectiveTo: Value(item['effective_to'] as String?),
              energyKcal: (item['energy_kcal'] as num).toDouble(),
              proteinG: (item['protein_g'] as num).toDouble(),
              fatG: (item['fat_g'] as num).toDouble(),
              carbsG: (item['carbs_g'] as num).toDouble(),
              waterMl: item['water_ml'] as int,
              source: item['source'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );
    // Progress
    await mergeEntities(
      progress['entries'] as List?,
      findExisting: (id) => (_db.select(
        _db.progressEntries,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.progressEntries)
          .insert(
            ProgressEntriesCompanion.insert(
              id: item['id'] as String,
              payload: item['payload'] as String,
              createdAt: item['created_at'] as String,
              updatedAt: item['updated_at'] as String,
              deletedAt: Value(item['deleted_at'] as String?),
            ),
          ),
    );

    ensureActive?.call();
    return ImportSummary(inserted: inserted, skipped: skipped);
  });

  /// Transactionally clear all diary, settings, and assistant tables while
  /// keeping a single empty local profile row so SQLite foreign keys remain
  /// valid and the router redirects cleanly back to onboarding.
  Future<void> resetAllData() => _db.transaction(() async {
    ensureActive?.call();
    final now = _clock.timestampUtc();

    // Delete child tables before parent tables to satisfy FK constraints.
    await _db.delete(_db.assistantThreadPhotos).go();
    await _db.delete(_db.assistantThreads).go();
    await _db.delete(_db.assistantOperations).go();

    await _db.delete(_db.nutritionProductPhotos).go();
    await _db.delete(_db.nutritionRecent).go();
    await _db.delete(_db.nutritionFavorites).go();
    await _db.delete(_db.nutritionDiaryEntries).go();
    await _db.delete(_db.nutritionWaterEntries).go();
    await _db.delete(_db.nutritionTargets).go();
    await _db.delete(_db.nutritionRecipes).go();
    await _db.delete(_db.nutritionProducts).go();

    await _db.delete(_db.workoutDeviceState).go();
    await _db.delete(_db.workoutSets).go();
    await _db.delete(_db.workoutSessions).go();
    await _db.delete(_db.workoutOccurrences).go();
    await _db.delete(_db.workoutFavorites).go();
    await _db.delete(_db.workoutSelection).go();
    await _db.delete(_db.workoutCustomExercises).go();
    await _db.delete(_db.workoutPrograms).go();
    await _db.delete(_db.workoutSetup).go();
    await _db.delete(_db.workoutRestPreferences).go();

    await _db.delete(_db.diaryPreferences).go();
    await _db.delete(_db.progressEntries).go();

    await _db.delete(_db.localProfiles).go();
    await _db
        .into(_db.localProfiles)
        .insert(
          LocalProfilesCompanion.insert(
            id: localProfileId,
            displayName: const Value(null),
            createdAt: now,
            updatedAt: now,
          ),
        );
    ensureActive?.call();
  });
}
