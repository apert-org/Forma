import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/design_system.dart';
import '../../nutrition/application/nutrition_diary_provider.dart';
import '../../workouts/application/workout_provider.dart';
import '../../workouts/domain/workout_plan.dart';
import '../data/progress_store.dart';
import '../domain/progress_analytics.dart';
import '../domain/progress_entry.dart';

final progressStoreProvider = FutureProvider<ProgressStore>((ref) async {
  final profileFuture = ref.watch(activeProfileProvider.future);
  final db = ref.watch(databaseProvider), clock = ref.watch(clockProvider);
  final ids = ref.watch(idGeneratorProvider);
  await profileFuture;
  return ProgressStore(db, clock, ids);
}, retry: (_, _) => null);

final progressEntriesProvider = StreamProvider<List<ProgressEntry>>(
  (ref) => ref
      .watch(progressStoreProvider.future)
      .asStream()
      .asyncExpand((store) => store.watch()),
  retry: (_, _) => null,
);

final weightSummaryProvider = Provider<WeightSummary>((ref) {
  final entries = ref.watch(progressEntriesProvider).value ?? const [];
  return calculateWeightSummary(entries);
});

final bodyMeasurementsProvider = Provider<List<BodyMeasurement>>((ref) {
  final entries = ref.watch(progressEntriesProvider).value ?? const [];
  return calculateMeasurements(entries);
});

final wellbeingEntriesProvider = Provider<List<ProgressEntry>>((ref) {
  final entries = ref.watch(progressEntriesProvider).value ?? const [];
  return calculateWellbeingEntries(entries);
});

final monthlyVolumeProvider = Provider<MonthlyVolumeSummary>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  final now = ref.watch(clockProvider).nowUtc().toLocal();
  return calculateMonthlyVolume(library, now: now);
});

final monthlyVolumeHistoryProvider = Provider<List<MonthlyMetricPoint>>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  return calculateMonthlyVolumeHistory(
    library,
    now: ref.watch(clockProvider).nowUtc().toLocal(),
  );
});

final monthlyNutritionHistoryProvider =
    StreamProvider<List<MonthlyMetricPoint>>((ref) {
      final store = ref.watch(nutritionDiaryStoreProvider.future);
      final now = ref.watch(clockProvider).nowUtc().toLocal();
      return store
          .asStream()
          .asyncExpand((store) => store.watchMonthlyHistory())
          .map(
            (history) => List.generate(12, (i) {
              final month = DateTime(now.year, now.month - 11 + i);
              final key =
                  '${month.year}-${month.month.toString().padLeft(2, '0')}';
              return MonthlyMetricPoint(
                month: month,
                value: history[key]?.totalEnergyKcal,
              );
            }),
          );
    }, retry: (_, _) => null);

final monthlyNutritionCaloriesProvider =
    StreamProvider<MonthlyNutritionSummary>((ref) {
      final storeFuture = ref.watch(nutritionDiaryStoreProvider.future);
      final now = ref.watch(clockProvider).nowUtc().toLocal();
      final monthPrefix = '${now.year}-${now.month.toString().padLeft(2, '0')}';
      final monthName = formaMonths[now.month];
      return storeFuture
          .asStream()
          .asyncExpand((store) => store.watchMonthStats(monthPrefix))
          .map(
            (stats) => MonthlyNutritionSummary(
              totalEnergyKcal: stats.totalEnergyKcal,
              daysCount: stats.daysCount,
              averageDailyKcal: stats.averageDailyKcal,
              monthName: monthName,
              isComplete: stats.isComplete,
            ),
          );
    }, retry: (_, _) => null);

final monthlyStreakProvider = Provider<MonthlyStreak>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  final now = ref.watch(clockProvider).nowUtc().toLocal();
  return calculateMonthlyStreak(library, now: now);
});

final monthlyStreakForMonthProvider =
    Provider.family<MonthlyStreak, ({int year, int month})>((ref, target) {
      final library =
          ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
      return calculateMonthlyStreakForMonth(
        library,
        year: target.year,
        month: target.month,
      );
    });

final personalRecordsProvider = Provider<List<PersonalRecord>>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  return calculatePersonalRecords(library);
});

final muscleLoadProvider = Provider<Map<MuscleZoneId, MuscleLoadInfo>>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  final now = ref.watch(clockProvider).nowUtc().toLocal();
  return calculateMuscleLoad(library, now: now);
});

final muscleLoadForDaysProvider =
    Provider.family<Map<MuscleZoneId, MuscleLoadInfo>, int>((ref, days) {
      final library =
          ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
      final now = ref.watch(clockProvider).nowUtc().toLocal();
      return calculateMuscleLoad(library, now: now, days: days);
    });

final recordGrowthProvider = Provider<List<RecordGrowth>>(
  (ref) => calculateRecordGrowth(
    ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary(),
  ),
);
