import 'package:drift/drift.dart';

part 'app_database.g.dart';

@DriftDatabase(include: {'schema.drift', 'nutrition.drift'})
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
    },
    onUpgrade: (m, from, to) => transaction(() async {
      if (from < 2) await m.createTable(assistantOperations);
      if (from < 3) await m.createTable(nutritionProductPhotos);
      if (from < 4) {
        // The retired bundled catalog may still be present on an older device.
        const bundledProducts = '''
          SELECT id FROM nutrition_products
          WHERE json_extract(payload, '\$.account_id') IS NULL
            AND json_extract(payload, '\$.workspace_id') IS NULL
        ''';
        await customStatement(
          'DELETE FROM nutrition_product_photos WHERE product_id IN ($bundledProducts)',
        );
        await customStatement(
          'DELETE FROM nutrition_recent WHERE product_id IN ($bundledProducts)',
        );
        await customStatement(
          'DELETE FROM nutrition_favorites WHERE id IN ($bundledProducts)',
        );
        await customStatement(
          'DELETE FROM nutrition_products WHERE id IN ($bundledProducts)',
        );
        await customStatement('''
          UPDATE nutrition_products
          SET payload = json_remove(
            json_set(payload, '\$.account_id', COALESCE(
              json_extract(payload, '\$.account_id'), json_extract(payload, '\$.workspace_id')
            )),
            '\$.workspace_id', '\$.source_ref', '\$.source_revision'
          )
          WHERE json_type(payload, '\$.workspace_id') IS NOT NULL
             OR json_type(payload, '\$.source_ref') IS NOT NULL
             OR json_type(payload, '\$.source_revision') IS NOT NULL
        ''');
      }
      if (from < 5) {
        await m.createTable(assistantThreads);
        await m.createTable(assistantThreadPhotos);
        await customStatement(
          'CREATE INDEX IF NOT EXISTS assistant_threads_account_updated_idx ON assistant_threads (account_id, updated_at)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS assistant_thread_photos_thread_idx ON assistant_thread_photos (thread_id)',
        );
      }
      if (from < 6) {
        await customStatement(
          'CREATE INDEX IF NOT EXISTS progress_entries_deleted_idx ON progress_entries (deleted_at)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS assistant_operations_lookup_idx ON assistant_operations (account_id, tool, state)',
        );
        await customStatement(
          'CREATE INDEX IF NOT EXISTS nutrition_targets_effective_deleted_idx ON nutrition_targets (effective_from, deleted_at)',
        );
      }
    }),
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA journal_mode = WAL');
      await customStatement('PRAGMA busy_timeout = 5000');
    },
  );
}
