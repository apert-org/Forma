import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/database/app_database.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/settings/application/data_transfer_service.dart';
import 'package:forma/features/settings/data/data_transfer_store.dart';
import 'package:forma/features/settings/domain/export_archive.dart';

void main() {
  for (final previousVersion in [1, 2, 4]) {
    test(
      'migrate real v$previousVersion rows to v5, preserve linked facts and reject obsolete file archives after reopen',
      () async {
        final dir = await Directory.systemTemp.createTemp(
          'forma_agent_migration_',
        );
        final file = File('${dir.path}/db.sqlite');
        var db = AppDatabase(
          NativeDatabase(
            file,
            setup: (raw) {
              raw.execute(
                File('test/core/database/fixtures/schema_v1.sql')
                    .readAsStringSync(),
              );
              if (previousVersion >= 2) {
                raw.execute(
                  'CREATE TABLE assistant_operations (id TEXT NOT NULL PRIMARY KEY, account_id TEXT NOT NULL REFERENCES local_profiles(id) ON DELETE CASCADE, tool TEXT NOT NULL, request_json TEXT NOT NULL, result_json TEXT NOT NULL, state TEXT NOT NULL, created_at TEXT NOT NULL)',
                );
              }
              if (previousVersion >= 4) {
                raw.execute(
                  'CREATE TABLE nutrition_product_photos (product_id TEXT NOT NULL PRIMARY KEY, bytes BLOB NOT NULL CHECK (length(bytes) <= 2097152), FOREIGN KEY (product_id) REFERENCES nutrition_products(id) ON DELETE CASCADE)',
                );
                raw.execute(
                  'CREATE TABLE diary_sync_state (account_id TEXT NOT NULL PRIMARY KEY REFERENCES local_profiles(id) ON DELETE CASCADE, revision INTEGER NOT NULL CHECK (revision >= 0), baseline TEXT NOT NULL, pending TEXT)',
                );
              }
              raw.execute('PRAGMA user_version=$previousVersion');
              raw.execute(
                "INSERT INTO local_profiles VALUES ('a',NULL,'now','now')",
              );
              raw.execute(
                "INSERT INTO workout_sessions(id,payload,created_at,updated_at) VALUES ('s','{}','now','now')",
              );
              raw.execute(
                "INSERT INTO workout_sets(id,session_id,exercise_id,position,payload,created_at,updated_at) VALUES ('f','s','e',0,'{}','now','now')",
              );
              raw.execute(
                "INSERT INTO nutrition_diary_entries(id,diary_date,zone_id,offset_minutes,meal,name_snapshot,grams,created_at,updated_at) VALUES ('n','2026-11-01','Europe/Moscow',180,'lunch','Unknown',200,'now','now')",
              );
            },
          ),
        );
        try {
          expect((await db.select(db.workoutSets).get()).single.sessionId, 's');
          expect(
            (await db.select(db.nutritionDiaryEntries).get()).single.energyKcal,
            isNull,
          );
          expect(await db.select(db.assistantOperations).get(), isEmpty);
          expect(await db.select(db.nutritionProductPhotos).get(), isEmpty);
          expect(await db.select(db.assistantThreads).get(), isEmpty);
          expect(await db.select(db.assistantThreadPhotos).get(), isEmpty);
          expect(
            (await db.customSelect('PRAGMA user_version').getSingle())
                .read<int>('user_version'),
            6,
          );
          final service = DataTransferService(
            DataTransferStore(db, const SystemClock()),
          );
          final export = await service.exportBackup();
          expect(export.workoutSets, 1);
          await expectLater(
            service.importBackupJson(
              export.json.replaceFirst(
                '"schema_version": 5',
                '"schema_version": 1',
              ),
            ),
            throwsA(isA<BackupValidationException>()),
          );
          await db.close();
          db = AppDatabase(NativeDatabase(file));
          expect((await db.select(db.workoutSets).get()).single.id, 'f');
          expect(
            (await db.customSelect('PRAGMA foreign_keys').getSingle())
                .read<int>('foreign_keys'),
            1,
          );
        } finally {
          await db.close();
          await dir.delete(recursive: true);
        }
      },
    );
  }
}
