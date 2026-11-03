import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../data/nutrition_diary_store.dart';
import '../domain/nutrition_diary.dart';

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
  final dateStr =
      '${selected.year}-${selected.month.toString().padLeft(2, '0')}-${selected.day.toString().padLeft(2, '0')}';
  return () async* {
    yield* (await storeFuture).watchDay(dateStr);
  }();
}, retry: (_, _) => null);

final todayNutritionSummaryProvider = StreamProvider<DayNutritionSummary>((
  ref,
) {
  final storeFuture = ref.watch(nutritionDiaryStoreProvider.future);
  final now = ref.watch(clockProvider).nowUtc().toLocal();
  final todayStr =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  return () async* {
    yield* (await storeFuture).watchDay(todayStr);
  }();
}, retry: (_, _) => null);

final weekActivityProvider = StreamProvider.family<Map<String, bool>, String>((
  ref,
  mondayStr,
) {
  final storeFuture = ref.watch(nutritionDiaryStoreProvider.future);
  final parts = mondayStr.split('-').map(int.parse).toList();
  final monday = DateTime(parts[0], parts[1], parts[2]);
  final dates = List.generate(21, (i) {
    final d = monday.add(Duration(days: i - 7));
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  });
  return storeFuture.asStream().asyncExpand(
    (store) => store.watchWeekActivity(dates),
  );
}, retry: (_, _) => null);

final nutritionRecipesProvider = StreamProvider<List<DiaryRecipe>>(
  (ref) => ref
      .watch(nutritionDiaryStoreProvider.future)
      .asStream()
      .asyncExpand((store) => store.watchRecipes()),
  retry: (_, _) => null,
);
