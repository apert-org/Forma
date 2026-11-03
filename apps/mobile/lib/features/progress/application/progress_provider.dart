import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../../design_system/formatters.dart';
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

/// Body weight summary (latest weight, delta vs previous, chart points).
final weightSummaryProvider = Provider<WeightSummary>((ref) {
  final entries = ref.watch(progressEntriesProvider).value ?? const [];
  return calculateWeightSummary(entries);
});

/// Body measurements (waist, chest, hips, custom).
final bodyMeasurementsProvider = Provider<List<BodyMeasurement>>((ref) {
  final entries = ref.watch(progressEntriesProvider).value ?? const [];
  return calculateMeasurements(entries);
});

/// Wellbeing and general progress notes.
final wellbeingEntriesProvider = Provider<List<ProgressEntry>>((ref) {
  final entries = ref.watch(progressEntriesProvider).value ?? const [];
  return calculateWellbeingEntries(entries);
});

/// Weekly training volume (tonnage over the last 7 weeks).
final weeklyVolumeProvider = Provider<List<WeeklyVolume>>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  final now = ref.watch(clockProvider).nowUtc().toLocal();
  return calculateWeeklyVolumes(library, now: now);
});

/// Monthly tonnage summary (total lifted weight in kg).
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

/// Total logged nutrition calories for the current month.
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
            ),
          );
    }, retry: (_, _) => null);

/// Training consistency for the current month.
final monthlyStreakProvider = Provider<MonthlyStreak>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  final now = ref.watch(clockProvider).nowUtc().toLocal();
  return calculateMonthlyStreak(library, now: now);
});

/// Training consistency for a selected month (calendar navigation).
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

/// Personal records across all logged exercises.
final personalRecordsProvider = Provider<List<PersonalRecord>>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  return calculatePersonalRecords(library);
});

/// Muscle group load over the last 7 days.
final muscleLoadProvider = Provider<Map<MuscleZoneId, MuscleLoadInfo>>((ref) {
  final library =
      ref.watch(workoutLibraryProvider).value ?? const WorkoutLibrary();
  final now = ref.watch(clockProvider).nowUtc().toLocal();
  return calculateMuscleLoad(library, now: now);
});

/// Muscle group load over a custom number of days.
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
