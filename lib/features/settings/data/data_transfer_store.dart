import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../app/app_version.dart';
import '../../../core/database/app_database.dart' hide LocalProfile;
import '../../../core/profile/local_profile_provider.dart';
import '../../../core/time/clock.dart';
import '../domain/export_archive.dart';

class DataTransferStore {
  DataTransferStore(this._db, this._clock);

  final AppDatabase _db;
  final Clock _clock;

  static const int currentExportVersion = 1;
  static const int currentSchemaVersion = 5;
  static const int maxBackupSizeBytes = 50 * 1024 * 1024; // 50 MB

  /// Export all local data into a single portable archive structure.
  Future<Map<String, dynamic>> exportData() => _db.transaction(() async {
    final profileRow = await _db.select(_db.localProfiles).getSingleOrNull();
    final diaryPrefsRow = await _db
        .select(_db.diaryPreferences)
        .getSingleOrNull();
    final restPrefsRow = await _db
        .select(_db.workoutRestPreferences)
        .getSingleOrNull();
    final setupRow = await _db.select(_db.workoutSetup).getSingleOrNull();

    List<Map<String, dynamic>> payloadRows(
      Iterable<dynamic> rows,
      Map<String, dynamic> Function(dynamic row) map,
    ) => rows.map(map).toList();

    final programs = await _db.select(_db.workoutPrograms).get();
    final customExercises = await _db.select(_db.workoutCustomExercises).get();
    final occurrences = await _db.select(_db.workoutOccurrences).get();
    final sessions = await _db.select(_db.workoutSessions).get();
    final sets = await _db.select(_db.workoutSets).get();
    final workoutFavorites = await _db.select(_db.workoutFavorites).get();
    final workoutSelection = await _db.select(_db.workoutSelection).get();

    final products = await _db.select(_db.nutritionProducts).get();
    final nutritionFavorites = await _db.select(_db.nutritionFavorites).get();
    final recipes = await _db.select(_db.nutritionRecipes).get();
    final diaryEntries = await _db.select(_db.nutritionDiaryEntries).get();
    final waterEntries = await _db.select(_db.nutritionWaterEntries).get();
    final targets = await _db.select(_db.nutritionTargets).get();
    final progress = await _db.select(_db.progressEntries).get();

    Map<String, dynamic> standardRow(
      String id,
      String payload,
      String createdAt,
      String updatedAt,
      String? deletedAt,
    ) => {
      'id': id,
      'payload': payload,
      'created_at': createdAt,
      'updated_at': updatedAt,
      'deleted_at': deletedAt,
    };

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
        'programs': payloadRows(
          programs,
          (r) => standardRow(
            r.id as String,
            r.payload as String,
            r.createdAt as String,
            r.updatedAt as String,
            r.deletedAt as String?,
          ),
        ),
        'custom_exercises': payloadRows(
          customExercises,
          (r) => standardRow(
            r.id as String,
            r.payload as String,
            r.createdAt as String,
            r.updatedAt as String,
            r.deletedAt as String?,
          ),
        ),
        'occurrences': payloadRows(
          occurrences,
          (r) => standardRow(
            r.id as String,
            r.payload as String,
            r.createdAt as String,
            r.updatedAt as String,
            r.deletedAt as String?,
          ),
        ),
        'sessions': payloadRows(
          sessions,
          (r) => standardRow(
            r.id as String,
            r.payload as String,
            r.createdAt as String,
            r.updatedAt as String,
            r.deletedAt as String?,
          ),
        ),
        'sets': [
          for (final st in sets)
            {
              'id': st.id,
              'session_id': st.sessionId,
              'exercise_id': st.exerciseId,
              'position': st.position,
              'payload': st.payload,
              'created_at': st.createdAt,
              'updated_at': st.updatedAt,
              'deleted_at': st.deletedAt,
            },
        ],
        'favorites': payloadRows(
          workoutFavorites,
          (r) => standardRow(
            r.id as String,
            r.payload as String,
            r.createdAt as String,
            r.updatedAt as String,
            r.deletedAt as String?,
          ),
        ),
        'selection': payloadRows(
          workoutSelection,
          (r) => standardRow(
            r.id as String,
            r.payload as String,
            r.createdAt as String,
            r.updatedAt as String,
            r.deletedAt as String?,
          ),
        ),
      },
      'nutrition': {
        'products': payloadRows(
          products,
          (r) => standardRow(
            r.id as String,
            r.payload as String,
            r.createdAt as String,
            r.updatedAt as String,
            r.deletedAt as String?,
          ),
        ),
        'favorites': [
          for (final f in nutritionFavorites)
            {
              'id': f.id,
              'created_at': f.createdAt,
              'updated_at': f.updatedAt,
              'deleted_at': f.deletedAt,
            },
        ],
        'recipes': [
          for (final r in recipes)
            {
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
        ],
        'diary_entries': [
          for (final e in diaryEntries)
            {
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
        ],
        'water_entries': [
          for (final w in waterEntries)
            {
              'id': w.id,
              'diary_date': w.diaryDate,
              'zone_id': w.zoneId,
              'offset_minutes': w.offsetMinutes,
              'volume_ml': w.volumeMl,
              'recorded_at': w.recordedAt,
              'deleted_at': w.deletedAt,
            },
        ],
        'targets': [
          for (final t in targets)
            {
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
        ],
      },
      'progress': {
        'entries': payloadRows(
          progress,
          (r) => standardRow(
            r.id as String,
            r.payload as String,
            r.createdAt as String,
            r.updatedAt as String,
            r.deletedAt as String?,
          ),
        ),
      },
    };
  });

  /// Transactionally import backup data without replacing existing records.
  ///
  /// Backups exported from migrated pre-OSS installs (with a UUID profile ID)
  /// are transparently remapped onto the local profile ID so users are never
  /// locked out of restoring their own data.
  Future<ImportSummary> importData(
    Map<String, dynamic> data,
  ) => _db.transaction(() async {
    var inserted = 0;
    var skipped = 0;

    final workouts = _optMap(data['workouts']) ?? const {};
    final nutrition = _optMap(data['nutrition']) ?? const {};
    final progress = _optMap(data['progress']) ?? const {};

    Future<void> mergeEntities(
      Object? rawList, {
      required String tableName,
      required Future<dynamic> Function(String id) findExisting,
      required Future<void> Function(Map<String, dynamic> item) insertRow,
      Future<bool> Function(Map<String, dynamic> item)? shouldSkip,
    }) async {
      if (rawList == null) return;
      if (rawList is! List) {
        throw BackupValidationException('Invalid list for $tableName');
      }
      for (final raw in rawList) {
        if (raw is! Map) {
          throw BackupValidationException('Invalid row in $tableName');
        }
        final item = Map<String, dynamic>.from(raw);
        final id = _reqString(item, 'id', tableName);
        if (shouldSkip != null && await shouldSkip(item)) {
          skipped++;
          continue;
        }
        final existing = await findExisting(id);
        if (existing == null) {
          await insertRow(item);
          inserted++;
        } else {
          skipped++;
        }
      }
    }

    final now = _clock.timestampUtc();
    var profile = await _db.select(_db.localProfiles).getSingleOrNull();
    final backupProfile = _optMap(data['profile']);
    final backupDisplayName = _optString(backupProfile?['display_name']);
    if (profile == null) {
      await _db
          .into(_db.localProfiles)
          .insert(
            LocalProfilesCompanion.insert(
              id: localProfileId,
              displayName: Value(
                backupDisplayName != null && backupDisplayName.trim().isNotEmpty
                    ? backupDisplayName.trim()
                    : null,
              ),
              createdAt: now,
              updatedAt: now,
            ),
          );
      profile = await _db.select(_db.localProfiles).getSingleOrNull();
    } else if (profile.displayName == null &&
        backupDisplayName != null &&
        backupDisplayName.trim().isNotEmpty) {
      await (_db.update(_db.localProfiles)
            ..where((t) => t.id.equals(profile!.id)))
          .write(LocalProfilesCompanion(displayName: Value(backupDisplayName)));
    }
    final owner = profile!.id;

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
              quickWaterMl: Value(_optInt(prefs['quick_water_ml']) ?? 250),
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

    // Standard payload tables.
    await mergeEntities(
      workouts['programs'],
      tableName: 'workout_programs',
      findExisting: (id) => (_db.select(
        _db.workoutPrograms,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.workoutPrograms)
          .insert(
            WorkoutProgramsCompanion.insert(
              id: _reqString(item, 'id', 'workout_programs'),
              payload: _reqString(item, 'payload', 'workout_programs'),
              createdAt: _reqString(item, 'created_at', 'workout_programs'),
              updatedAt: _reqString(item, 'updated_at', 'workout_programs'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );
    await mergeEntities(
      workouts['custom_exercises'],
      tableName: 'workout_custom_exercises',
      findExisting: (id) => (_db.select(
        _db.workoutCustomExercises,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.workoutCustomExercises)
          .insert(
            WorkoutCustomExercisesCompanion.insert(
              id: _reqString(item, 'id', 'workout_custom_exercises'),
              payload: _reqString(item, 'payload', 'workout_custom_exercises'),
              createdAt: _reqString(
                item,
                'created_at',
                'workout_custom_exercises',
              ),
              updatedAt: _reqString(
                item,
                'updated_at',
                'workout_custom_exercises',
              ),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );
    await mergeEntities(
      workouts['occurrences'],
      tableName: 'workout_occurrences',
      findExisting: (id) => (_db.select(
        _db.workoutOccurrences,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.workoutOccurrences)
          .insert(
            WorkoutOccurrencesCompanion.insert(
              id: _reqString(item, 'id', 'workout_occurrences'),
              payload: _reqString(item, 'payload', 'workout_occurrences'),
              createdAt: _reqString(item, 'created_at', 'workout_occurrences'),
              updatedAt: _reqString(item, 'updated_at', 'workout_occurrences'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    final skippedActiveSessions = <String>{};
    await mergeEntities(
      workouts['sessions'],
      tableName: 'workout_sessions',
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
              id: _reqString(item, 'id', 'workout_sessions'),
              payload: _reqString(item, 'payload', 'workout_sessions'),
              createdAt: _reqString(item, 'created_at', 'workout_sessions'),
              updatedAt: _reqString(item, 'updated_at', 'workout_sessions'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    await mergeEntities(
      workouts['sets'],
      tableName: 'workout_sets',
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
              id: _reqString(item, 'id', 'workout_sets'),
              sessionId: _reqString(item, 'session_id', 'workout_sets'),
              exerciseId: _reqString(item, 'exercise_id', 'workout_sets'),
              position: _reqInt(item, 'position', 'workout_sets'),
              payload: _reqString(item, 'payload', 'workout_sets'),
              createdAt: _reqString(item, 'created_at', 'workout_sets'),
              updatedAt: _reqString(item, 'updated_at', 'workout_sets'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    await mergeEntities(
      workouts['favorites'],
      tableName: 'workout_favorites',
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
              id: _reqString(item, 'id', 'workout_favorites'),
              payload: _reqString(item, 'payload', 'workout_favorites'),
              createdAt: _reqString(item, 'created_at', 'workout_favorites'),
              updatedAt: _reqString(item, 'updated_at', 'workout_favorites'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    await mergeEntities(
      workouts['selection'],
      tableName: 'workout_selection',
      findExisting: (id) => (_db.select(
        _db.workoutSelection,
      )..where((t) => t.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.workoutSelection)
          .insert(
            WorkoutSelectionCompanion.insert(
              id: _reqString(item, 'id', 'workout_selection'),
              payload: _reqString(item, 'payload', 'workout_selection'),
              createdAt: _reqString(item, 'created_at', 'workout_selection'),
              updatedAt: _reqString(item, 'updated_at', 'workout_selection'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    // Nutrition
    await mergeEntities(
      nutrition['products'],
      tableName: 'nutrition_products',
      findExisting: (id) => (_db.select(
        _db.nutritionProducts,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) {
        final id = _reqString(item, 'id', 'nutrition_products');
        final rawPayload = _reqString(item, 'payload', 'nutrition_products');
        var normalizedPayload = rawPayload;
        try {
          final decoded = jsonDecode(rawPayload);
          if (decoded is Map) {
            final map = Map<String, dynamic>.from(decoded);
            if (map['id'] != id) {
              throw const BackupValidationException(
                'Invalid nutrition product ID',
              );
            }
            // Remap migrated pre-OSS profile IDs to the active local profile.
            if (map['account_id'] != owner) {
              map['account_id'] = owner;
              normalizedPayload = jsonEncode(map);
            }
          } else {
            throw const BackupValidationException(
              'Invalid nutrition product payload',
            );
          }
        } on FormatException {
          throw const BackupValidationException(
            'Invalid nutrition product JSON',
          );
        }
        return _db
            .into(_db.nutritionProducts)
            .insert(
              NutritionProductsCompanion.insert(
                id: id,
                payload: normalizedPayload,
                createdAt: _reqString(item, 'created_at', 'nutrition_products'),
                updatedAt: _reqString(item, 'updated_at', 'nutrition_products'),
                deletedAt: Value(
                  _optString(item['deleted_at'], field: 'deleted_at'),
                ),
              ),
            );
      },
    );

    await mergeEntities(
      nutrition['recipes'],
      tableName: 'nutrition_recipes',
      findExisting: (id) => (_db.select(
        _db.nutritionRecipes,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionRecipes)
          .insert(
            NutritionRecipesCompanion.insert(
              id: _reqString(item, 'id', 'nutrition_recipes'),
              title: _reqString(item, 'title', 'nutrition_recipes'),
              ingredientsPayload: _reqString(
                item,
                'ingredients_payload',
                'nutrition_recipes',
              ),
              yieldGrams: Value(_optDouble(item['yield_grams'])),
              yieldPortions: Value(_optInt(item['yield_portions'])),
              energyKcalPer100g: Value(
                _optDouble(item['energy_kcal_per_100g']),
              ),
              proteinGPer100g: Value(_optDouble(item['protein_g_per_100g'])),
              fatGPer100g: Value(_optDouble(item['fat_g_per_100g'])),
              carbsGPer100g: Value(_optDouble(item['carbs_g_per_100g'])),
              createdAt: _reqString(item, 'created_at', 'nutrition_recipes'),
              updatedAt: _reqString(item, 'updated_at', 'nutrition_recipes'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    await mergeEntities(
      nutrition['diary_entries'],
      tableName: 'nutrition_diary_entries',
      findExisting: (id) => (_db.select(
        _db.nutritionDiaryEntries,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionDiaryEntries)
          .insert(
            NutritionDiaryEntriesCompanion.insert(
              id: _reqString(item, 'id', 'nutrition_diary_entries'),
              diaryDate: _reqString(
                item,
                'diary_date',
                'nutrition_diary_entries',
              ),
              zoneId: _reqString(item, 'zone_id', 'nutrition_diary_entries'),
              offsetMinutes: _reqInt(
                item,
                'offset_minutes',
                'nutrition_diary_entries',
              ),
              meal: _reqString(item, 'meal', 'nutrition_diary_entries'),
              nameSnapshot: _reqString(
                item,
                'name_snapshot',
                'nutrition_diary_entries',
              ),
              grams: _reqDouble(item, 'grams', 'nutrition_diary_entries'),
              productId: Value(_optString(item['product_id'])),
              recipeId: Value(_optString(item['recipe_id'])),
              portionName: Value(_optString(item['portion_name'])),
              note: Value(_optString(item['note'])),
              energyKcal: Value(_optDouble(item['energy_kcal'])),
              proteinG: Value(_optDouble(item['protein_g'])),
              fatG: Value(_optDouble(item['fat_g'])),
              carbsG: Value(_optDouble(item['carbs_g'])),
              // Missing completeness is unknown (0), never assumed complete (1).
              completeness: Value(_optInt(item['completeness']) ?? 0),
              createdAt: _reqString(
                item,
                'created_at',
                'nutrition_diary_entries',
              ),
              updatedAt: _reqString(
                item,
                'updated_at',
                'nutrition_diary_entries',
              ),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    await mergeEntities(
      nutrition['water_entries'],
      tableName: 'nutrition_water_entries',
      findExisting: (id) => (_db.select(
        _db.nutritionWaterEntries,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionWaterEntries)
          .insert(
            NutritionWaterEntriesCompanion.insert(
              id: _reqString(item, 'id', 'nutrition_water_entries'),
              diaryDate: _reqString(
                item,
                'diary_date',
                'nutrition_water_entries',
              ),
              zoneId: _reqString(item, 'zone_id', 'nutrition_water_entries'),
              offsetMinutes: _reqInt(
                item,
                'offset_minutes',
                'nutrition_water_entries',
              ),
              volumeMl: _reqInt(item, 'volume_ml', 'nutrition_water_entries'),
              recordedAt: _reqString(
                item,
                'recorded_at',
                'nutrition_water_entries',
              ),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    await mergeEntities(
      nutrition['favorites'],
      tableName: 'nutrition_favorites',
      findExisting: (id) => (_db.select(
        _db.nutritionFavorites,
      )..where((t) => t.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionFavorites)
          .insert(
            NutritionFavoritesCompanion.insert(
              id: _reqString(item, 'id', 'nutrition_favorites'),
              createdAt: _reqString(item, 'created_at', 'nutrition_favorites'),
              updatedAt: _reqString(item, 'updated_at', 'nutrition_favorites'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    await mergeEntities(
      nutrition['targets'],
      tableName: 'nutrition_targets',
      findExisting: (id) => (_db.select(
        _db.nutritionTargets,
      )..where((t) => t.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.nutritionTargets)
          .insert(
            NutritionTargetsCompanion.insert(
              id: _reqString(item, 'id', 'nutrition_targets'),
              effectiveFrom: _reqString(
                item,
                'effective_from',
                'nutrition_targets',
              ),
              effectiveTo: Value(_optString(item['effective_to'])),
              energyKcal: _reqDouble(item, 'energy_kcal', 'nutrition_targets'),
              proteinG: _reqDouble(item, 'protein_g', 'nutrition_targets'),
              fatG: _reqDouble(item, 'fat_g', 'nutrition_targets'),
              carbsG: _reqDouble(item, 'carbs_g', 'nutrition_targets'),
              waterMl: _reqInt(item, 'water_ml', 'nutrition_targets'),
              source: _reqString(item, 'source', 'nutrition_targets'),
              createdAt: _reqString(item, 'created_at', 'nutrition_targets'),
              updatedAt: _reqString(item, 'updated_at', 'nutrition_targets'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    // Progress
    await mergeEntities(
      progress['entries'],
      tableName: 'progress_entries',
      findExisting: (id) => (_db.select(
        _db.progressEntries,
      )..where((r) => r.id.equals(id))).getSingleOrNull(),
      insertRow: (item) => _db
          .into(_db.progressEntries)
          .insert(
            ProgressEntriesCompanion.insert(
              id: _reqString(item, 'id', 'progress_entries'),
              payload: _reqString(item, 'payload', 'progress_entries'),
              createdAt: _reqString(item, 'created_at', 'progress_entries'),
              updatedAt: _reqString(item, 'updated_at', 'progress_entries'),
              deletedAt: Value(
                _optString(item['deleted_at'], field: 'deleted_at'),
              ),
            ),
          ),
    );

    return ImportSummary(inserted: inserted, skipped: skipped);
  });

  /// Transactionally clear all diary, settings, and assistant tables while
  /// keeping a single empty local profile row so SQLite foreign keys remain
  /// valid and the router redirects cleanly back to onboarding.
  Future<void> resetAllData() => _db.transaction(() async {
    final now = _clock.timestampUtc();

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
  });
}

Map<String, dynamic>? _optMap(Object? raw) =>
    raw is Map ? Map<String, dynamic>.from(raw) : null;

String _reqString(Map<String, dynamic> row, String key, String table) {
  final value = row[key];
  if (value is! String) {
    throw BackupValidationException('Invalid "$key" in $table');
  }
  return value;
}

String? _optString(Object? value, {String? field}) {
  if (value == null) return null;
  if (value is String) return value;
  throw BackupValidationException(
    field == null ? 'Invalid string field in backup' : 'Invalid "$field"',
  );
}

int _reqInt(Map<String, dynamic> row, String key, String table) {
  final value = row[key];
  if (value is! int) {
    throw BackupValidationException('Invalid "$key" in $table');
  }
  return value;
}

int? _optInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  throw const BackupValidationException('Invalid integer field in backup');
}

double _reqDouble(Map<String, dynamic> row, String key, String table) {
  final value = row[key];
  if (value is! num || !value.isFinite) {
    throw BackupValidationException('Invalid "$key" in $table');
  }
  return value.toDouble();
}

double? _optDouble(Object? value) {
  if (value == null) return null;
  if (value is num && value.isFinite) return value.toDouble();
  throw const BackupValidationException('Invalid numeric field in backup');
}
