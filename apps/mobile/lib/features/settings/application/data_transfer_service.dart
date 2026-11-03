import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../data/data_transfer_store.dart';
import '../domain/export_archive.dart';

final dataTransferServiceProvider = Provider<DataTransferService>((ref) {
  ref.watch(activeProfileProvider.select((s) => s.value?.id));
  final store = DataTransferStore(
    ref.watch(databaseProvider),
    ref.watch(clockProvider),
  );
  return DataTransferService(store);
});

class DataTransferService {
  DataTransferService(this._store);

  final DataTransferStore _store;

  Future<BackupExport> exportBackup() async {
    final data = await _store.exportData();
    final json = const JsonEncoder.withIndent('  ').convert(data);
    final size = utf8.encode(json).length;
    _checkSize(size);

    int count(String section, String key) =>
        ((data[section] as Map)[key] as List).length;
    return BackupExport(
      json: json,
      sizeBytes: size,
      workoutSessions: count('workouts', 'sessions'),
      workoutSets: count('workouts', 'sets'),
      nutritionEntries: count('nutrition', 'diary_entries'),
      measurements: count('progress', 'entries'),
    );
  }

  Future<ImportSummary> importBackupJson(String source) async {
    _checkSize(source.length);
    _checkSize(utf8.encode(source).length);
    final Object? archive;
    try {
      archive = jsonDecode(source);
    } on FormatException {
      throw const BackupValidationException('Corrupted JSON');
    }
    final schemaVersion = archive is Map<String, dynamic>
        ? archive['schema_version']
        : null;
    if (archive is! Map<String, dynamic> ||
        archive['forma_export_version'] !=
            DataTransferStore.currentExportVersion ||
        (schemaVersion != 4 &&
            schemaVersion != DataTransferStore.currentSchemaVersion)) {
      throw const BackupValidationException('Unsupported backup format');
    }
    for (final key in ['workouts', 'nutrition', 'progress']) {
      final section = archive[key];
      if (section is! Map<String, dynamic> ||
          section.values.any(
            (rows) =>
                rows is! List ||
                rows.any((row) => row is! Map || row['id'] is! String),
          )) {
        throw const BackupValidationException(
          'Invalid backup record structure',
        );
      }
    }
    return _store.importData(archive);
  }

  Future<void> resetAllData() => _store.resetAllData();

  void _checkSize(int bytes) {
    if (bytes > DataTransferStore.maxBackupSizeBytes) {
      throw const BackupValidationException(
        'Backup exceeds the 50 MB size limit',
      );
    }
  }
}
