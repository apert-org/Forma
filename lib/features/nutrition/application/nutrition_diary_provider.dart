import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../core/time/clock.dart';
import '../data/food_store.dart';
import '../data/nutrition_diary_store.dart';
import '../domain/food_product.dart';
import '../domain/nutrition_diary.dart';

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

/// Decoupled from [foodLibraryProvider] so unrelated recent/favorite writes
/// never reload every food BLOB photo.
final foodPhotoProvider = FutureProvider.autoDispose.family<Uint8List?, String>(
  (ref, id) async {
    final store = await ref.watch(foodStoreProvider.future);
    return store.loadPhoto(id);
  },
);

class SelectedNutritionDate extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = ref.watch(clockProvider).nowUtc().toLocal();
    return DateTime(now.year, now.month, now.day);
  }

  void set(DateTime date) => state = date;
}

final selectedNutritionDateProvider =
    NotifierProvider<SelectedNutritionDate, DateTime>(
      SelectedNutritionDate.new,
    );

final nutritionDiaryStoreProvider = FutureProvider<NutritionDiaryStore>((
  ref,
) async {
  await ref.watch(activeProfileProvider.future);
  final db = ref.watch(databaseProvider), clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  return NutritionDiaryStore(db, clock, ids);
}, retry: (_, _) => null);

final currentNutritionSummaryProvider = StreamProvider<DayNutritionSummary>((
  ref,
) {
  final storeFuture = ref.watch(nutritionDiaryStoreProvider.future);
  final selected = ref.watch(selectedNutritionDateProvider);
  final dateStr = diaryDate(selected);
  return () async* {
    yield* (await storeFuture).watchDay(dateStr);
  }();
}, retry: (_, _) => null);

final todayNutritionSummaryProvider = StreamProvider<DayNutritionSummary>((
  ref,
) {
  final storeFuture = ref.watch(nutritionDiaryStoreProvider.future);
  final todayStr = diaryDate(ref.watch(clockProvider).nowUtc().toLocal());
  return () async* {
    yield* (await storeFuture).watchDay(todayStr);
  }();
}, retry: (_, _) => null);

final weekActivityProvider = StreamProvider.family<Map<String, bool>, String>((
  ref,
  mondayStr,
) {
  final storeFuture = ref.watch(nutritionDiaryStoreProvider.future);
  final monday = parseDay(mondayStr);
  final dates = List.generate(
    21,
    (i) => diaryDate(DateTime(monday.year, monday.month, monday.day + i - 7)),
  );
  return storeFuture.asStream().asyncExpand(
    (store) => store.watchWeekActivity(dates),
  );
}, retry: (_, _) => null);
