import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../data/food_store.dart';
import '../domain/food_library.dart';

final foodStoreProvider = FutureProvider<FoodStore>((ref) async {
  final profile = await ref.watch(activeProfileProvider.future);
  final db = ref.watch(databaseProvider), clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  return FoodStore(db, clock, ids, profile.id);
}, retry: (_, _) => null);

final foodLibraryProvider = StreamProvider<FoodLibrary>(
  (ref) => ref
      .watch(foodStoreProvider.future)
      .asStream()
      .asyncExpand((store) => store.watch()),
  retry: (_, _) => null,
);

final foodPhotoProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, id) async {
    ref.watch(foodLibraryProvider);
    final store = await ref.watch(foodStoreProvider.future);
    return store.loadPhoto(id);
  },
);
