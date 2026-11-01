import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../data/workout_store.dart';
import '../domain/workout_plan.dart';
import 'catalog_provider.dart';

final workoutStoreProvider = FutureProvider<WorkoutStore>((ref) async {
  final profileFuture = ref.watch(activeProfileProvider.future);
  final db = ref.watch(databaseProvider), clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  final catalogFuture = ref.watch(exerciseCatalogProvider.future);
  await profileFuture;
  return WorkoutStore(db, clock, ids, await catalogFuture);
}, retry: (_, _) => null);
final workoutLibraryProvider = StreamProvider<WorkoutLibrary>(
  (ref) => ref
      .watch(workoutStoreProvider.future)
      .asStream()
      .asyncExpand((store) => store.watch()),
  retry: (_, _) => null,
);
final deviceZoneProvider = Provider<Future<String> Function()>(
  (ref) => () async {
    final zone = await const MethodChannel('dev.forma/time')
        .invokeMethod<String>('zoneId');
    if (zone == null || zone.isEmpty) {
      throw StateError('Device zone unavailable');
    }
    return zone;
  },
);
