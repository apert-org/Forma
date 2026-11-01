import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/database/app_database.dart';
import '../core/identity/id_generator.dart';
import '../core/time/clock.dart';

final clockProvider = Provider<Clock>((ref) => const SystemClock());
final idGeneratorProvider = Provider<IdGenerator>(
  (ref) => const UuidGenerator(),
);
final databaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase(driftDatabase(name: 'forma'));
  ref.onDispose(() => unawaited(database.close()));
  return database;
});

final installationMarkerProvider = FutureProvider<String>((ref) async {
  final ids = ref.read(idGeneratorProvider);
  final directory = await getApplicationSupportDirectory();
  final file = File('${directory.path}/installation-id');
  if (await file.exists()) {
    final existing = (await file.readAsString()).trim();
    if (existing.isNotEmpty) return existing;
  }
  final marker = ids.next();
  final tmp = File('${file.path}.tmp');
  await tmp.writeAsString(marker, flush: true);
  await tmp.rename(file.path);
  return marker;
});

final localStorageProvider = FutureProvider<void>((ref) async {
  final database = ref.watch(databaseProvider);
  await database.customSelect('SELECT 1').get();
}, retry: (_, _) => null);
