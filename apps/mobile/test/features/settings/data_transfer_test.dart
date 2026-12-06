import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/settings/application/data_transfer_service.dart';
import 'package:forma/features/settings/data/data_transfer_store.dart';
import 'package:forma/features/settings/domain/export_archive.dart';

class FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 11, 1, 12);
}

void main() {
  group('DataTransferStore & Service Integration', () {
    late Directory tempDir;
    late AppDatabase db;
    late Clock clock;
    late DataTransferStore transferStore;
    late DataTransferService transferService;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp(
        'forma_data_transfer_test_',
      );
      db = AppDatabase(NativeDatabase(File('${tempDir.path}/test.sqlite')));
      clock = FixedClock();
      transferStore = DataTransferStore(db, clock);
      transferService = DataTransferService(transferStore);

      await db
          .into(db.localProfiles)
          .insert(
            LocalProfilesCompanion.insert(
              id: localProfileId,
              displayName: const Value('Alex Carter'),
              createdAt: '2026-11-01T10:00:00Z',
              updatedAt: '2026-11-01T10:00:00Z',
            ),
          );

      await db
          .into(db.workoutPrograms)
          .insert(
            WorkoutProgramsCompanion.insert(
              id: 'prog-1',
              payload: jsonEncode({'name': 'Strength split'}),
              createdAt: '2026-11-01T10:00:00Z',
              updatedAt: '2026-11-01T10:00:00Z',
            ),
          );

      await db
          .into(db.workoutSessions)
          .insert(
            WorkoutSessionsCompanion.insert(
              id: 'sess-1',
              payload: jsonEncode({'status': 'finished'}),
              createdAt: '2026-11-02T12:00:00Z',
              updatedAt: '2026-11-02T12:00:00Z',
            ),
          );

      await db
          .into(db.workoutSets)
          .insert(
            WorkoutSetsCompanion.insert(
              id: 'set-1',
              sessionId: 'sess-1',
              exerciseId: 'wg-bench-press',
              position: 0,
              payload: jsonEncode({'weight': 80, 'reps': 10}),
              createdAt: '2026-11-02T12:10:00Z',
              updatedAt: '2026-11-02T12:10:00Z',
            ),
          );

      await db
          .into(db.nutritionProducts)
          .insert(
            NutritionProductsCompanion.insert(
              id: 'prod-1',
              payload: jsonEncode({
                'id': 'prod-1',
                'account_id': localProfileId,
                'name': 'Rolled oats',
                'nutrients_per_100g': {'energy_mkcal': 360000},
              }),
              createdAt: '2026-11-01T08:00:00Z',
              updatedAt: '2026-11-01T08:00:00Z',
            ),
          );
    });

    tearDown(() async {
      await db.close();
      await tempDir.delete(recursive: true);
    });

    test('exportData includes all entities in manifest and payload', () async {
      final export = await transferStore.exportData();

      expect(export['forma_export_version'], 1);
      final workouts = export['workouts'] as Map<String, dynamic>;
      final nutrition = export['nutrition'] as Map<String, dynamic>;
      expect((workouts['programs'] as List).length, 1);
      expect((workouts['sessions'] as List).length, 1);
      expect((workouts['sets'] as List).length, 1);
      expect((nutrition['products'] as List).length, 1);
    });

    test(
      'import accepts the current archive and rejects invalid JSON',
      () async {
        final validJson = jsonEncode({
          'forma_export_version': 1,
          'schema_version': 4,
          'app_version': '1.0.0',
          'exported_at': '2026-11-01T12:00:00Z',
          'account_id': localProfileId,
          'workouts': <String, dynamic>{},
          'nutrition': <String, dynamic>{},
          'progress': <String, dynamic>{},
        });

        final result = await transferService.importBackupJson(validJson);
        expect(result.inserted, 0);
        await expectLater(
          transferService.importBackupJson('{invalid json'),
          throwsA(isA<BackupValidationException>()),
        );
      },
    );

    test('malformed row rolls back earlier rows in the same import', () async {
      final archive = await transferStore.exportData();
      final workouts = archive['workouts'] as Map<String, dynamic>;
      final first =
          (workouts['programs'] as List).first as Map<String, dynamic>;
      workouts['programs'] = [
        {...first, 'id': 'must-rollback'},
        {'id': 'invalid-row'},
      ];
      await expectLater(
        transferService.importBackupJson(jsonEncode(archive)),
        throwsA(isA<TypeError>()),
      );
      expect((await db.select(db.workoutPrograms).get()).map((row) => row.id), [
        'prog-1',
      ]);
    });

    test(
      'export and import roundtrip restores data into a clean database',
      () async {
        final exportJson = (await transferService.exportBackup()).json;

        final cleanDir = await Directory.systemTemp.createTemp('clean_db_');
        final cleanDb = AppDatabase(
          NativeDatabase(File('${cleanDir.path}/clean.sqlite')),
        );
        final cleanService = DataTransferService(
          DataTransferStore(cleanDb, clock),
        );

        final summary = await cleanService.importBackupJson(exportJson);
        expect(summary.inserted, greaterThan(0));

        final programs = await cleanDb.select(cleanDb.workoutPrograms).get();
        expect(programs.length, 1);
        expect(programs.first.id, 'prog-1');

        final sets = await cleanDb.select(cleanDb.workoutSets).get();
        expect(sets.length, 1);
        expect(sets.first.exerciseId, 'wg-bench-press');

        await cleanDb.close();
        await cleanDir.delete(recursive: true);
      },
    );

    test('resetAllData clears diary, settings, and assistant tables while keeping valid local profile', () async {
      await db
          .into(db.workoutSetup)
          .insert(
            WorkoutSetupCompanion.insert(
              id: 'default',
              payload: jsonEncode({'completed': true, 'name': 'Alex'}),
            ),
          );
      await db
          .into(db.workoutRestPreferences)
          .insert(
            WorkoutRestPreferencesCompanion.insert(
              id: 'default',
              payload: jsonEncode({'theme': 'dark'}),
            ),
          );
      await db
          .into(db.assistantThreads)
          .insert(
            AssistantThreadsCompanion.insert(
              id: 'thread-1',
              accountId: localProfileId,
              title: 'Chat',
              messagesJson: '[]',
              itemsJson: '[]',
              createdAt: '2026-11-01T10:00:00Z',
              updatedAt: '2026-11-01T10:00:00Z',
            ),
          );
      await db
          .into(db.assistantOperations)
          .insert(
            AssistantOperationsCompanion.insert(
              id: 'op-1',
              accountId: localProfileId,
              tool: 'read_day',
              requestJson: '{}',
              resultJson: '{}',
              state: 'completed',
              createdAt: '2026-11-01T10:00:00Z',
            ),
          );
      await db
          .into(db.progressEntries)
          .insert(
            ProgressEntriesCompanion.insert(
              id: 'p-1',
              payload: jsonEncode({'id': 'p-1'}),
              createdAt: '2026-11-01T10:00:00Z',
              updatedAt: '2026-11-01T10:00:00Z',
            ),
          );

      await transferService.resetAllData();

      expect(await db.select(db.workoutPrograms).get(), isEmpty);
      expect(await db.select(db.workoutSessions).get(), isEmpty);
      expect(await db.select(db.workoutSets).get(), isEmpty);
      expect(await db.select(db.workoutSetup).get(), isEmpty);
      expect(await db.select(db.workoutRestPreferences).get(), isEmpty);
      expect(await db.select(db.nutritionProducts).get(), isEmpty);
      expect(await db.select(db.progressEntries).get(), isEmpty);
      expect(await db.select(db.assistantThreads).get(), isEmpty);
      expect(await db.select(db.assistantOperations).get(), isEmpty);

      final profiles = await db.select(db.localProfiles).get();
      expect(profiles, hasLength(1));
      expect(profiles.single.id, localProfileId);
      expect(profiles.single.displayName, isNull);

      final fkErrors = await db.customSelect('PRAGMA foreign_key_check').get();
      expect(fkErrors, isEmpty);
    });
  });
}
