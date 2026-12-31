import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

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

class SavedBackupFile {
  const SavedBackupFile({
    required this.name,
    required this.path,
    required this.sizeBytes,
    required this.modifiedAt,
  });

  final String name;
  final String path;
  final int sizeBytes;
  final DateTime modifiedAt;
}

class DataTransferService {
  DataTransferService(this._store, {this._backupsDirectory});

  final DataTransferStore _store;
  final Future<Directory> Function()? _backupsDirectory;

  /// Safe clipboard limit (Android Binder IPC caps transactions near 1 MB).
  static const int maxClipboardBytes = 900 * 1024;

  Future<Directory> _resolveBackupsDir() async {
    final provider = _backupsDirectory;
    if (provider != null) {
      final dir = await provider();
      if (!dir.existsSync()) {
        await dir.create(recursive: true);
      }
      return dir;
    }
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/backups');
    if (!dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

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

  /// Atomically writes [archive] as a `.json` file inside the app backups
  /// directory using a `.tmp` sibling and rename so partial writes never
  /// corrupt a saved backup.
  Future<SavedBackupFile> saveBackupFile(
    BackupExport archive, {
    DateTime? timestampUtc,
  }) async {
    _checkSize(archive.sizeBytes);
    final dir = await _resolveBackupsDir();
    final now = (timestampUtc ?? DateTime.now().toUtc());
    String pad(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${now.year}${pad(now.month)}${pad(now.day)}-${pad(now.hour)}${pad(now.minute)}${pad(now.second)}';
    final fileName = 'forma-backup-$stamp.json';
    final target = File('${dir.path}/$fileName');
    final temp = File('${dir.path}/$fileName.tmp');
    try {
      await temp.writeAsString(archive.json, encoding: utf8, flush: true);
      final moved = await temp.rename(target.path);
      final stat = await moved.stat();
      return SavedBackupFile(
        name: fileName,
        path: moved.path,
        sizeBytes: stat.size,
        modifiedAt: stat.modified,
      );
    } finally {
      if (temp.existsSync()) {
        try {
          await temp.delete();
        } catch (_) {}
      }
    }
  }

  Future<List<SavedBackupFile>> listBackupFiles() async {
    final dir = await _resolveBackupsDir();
    if (!dir.existsSync()) return const [];
    final files = <SavedBackupFile>[];
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      final stat = await entity.stat();
      final sep = entity.path.lastIndexOf(Platform.pathSeparator);
      final name = sep >= 0 ? entity.path.substring(sep + 1) : entity.path;
      files.add(
        SavedBackupFile(
          name: name,
          path: entity.path,
          sizeBytes: stat.size,
          modifiedAt: stat.modified,
        ),
      );
    }
    files.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return files;
  }

  Future<ImportSummary> importBackupFile(String path) async {
    final file = File(path);
    if (!file.existsSync()) {
      throw const BackupValidationException('Backup file not found');
    }
    final size = await file.length();
    _checkSize(size);
    final source = await file.readAsString(encoding: utf8);
    return importBackupJson(source);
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
