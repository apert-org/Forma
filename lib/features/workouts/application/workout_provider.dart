import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../data/exercise_catalog.dart';
import '../data/workout_store.dart';
import '../domain/workout_plan.dart';

final exerciseCatalogProvider = FutureProvider<ExerciseCatalog>((ref) async {
  final text = await rootBundle.loadString('assets/exercises/catalog.json');
  return compute(ExerciseCatalog.decode, text);
}, retry: (_, _) => null);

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

/// Focused stream so rest-timer changes do not reload programs or history.
final workoutDeviceStateProvider = StreamProvider.autoDispose
    .family<WorkoutDeviceState?, String>(
      (ref, sessionId) => ref
          .watch(workoutStoreProvider.future)
          .asStream()
          .asyncExpand((store) => store.watchDeviceState(sessionId)),
      retry: (_, _) => null,
    );

final deviceZoneProvider = Provider<Future<String> Function()>(
  (ref) => () async {
    final zone = await const MethodChannel('app.apert.forma/time')
        .invokeMethod<String>('zoneId');
    if (zone == null || zone.isEmpty) {
      throw StateError('Device zone unavailable');
    }
    return zone;
  },
);
