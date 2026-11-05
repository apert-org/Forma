import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../../nutrition/data/nutrition_diary_store.dart';
import '../../nutrition/domain/nutrition_diary.dart';
import '../../progress/data/progress_store.dart';
import '../../progress/domain/progress_entry.dart';
import '../../workouts/domain/workout_plan.dart' show diaryDate;
import '../data/onboarding_store.dart';

final workoutSetupProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final db = ref.watch(databaseProvider), clock = ref.watch(clockProvider);
  await ref.watch(activeProfileProvider.selectAsync((p) => p.id));
  final local = await OnboardingStore(db, clock).load();
  return local?['completed'] == true ? local : null;
}, retry: (_, _) => null);

DiaryNutritionTarget? _target(Map<String, dynamic> p, String id) {
  if ([
    'target_kcal',
    'protein_g',
    'fat_g',
    'carbs_g',
    'water_ml',
  ].any((k) => p[k] is! num)) {
    return null;
  }
  return DiaryNutritionTarget(
    id: id,
    energyKcal: (p['target_kcal'] as num).toDouble(),
    proteinG: (p['protein_g'] as num).toDouble(),
    fatG: (p['fat_g'] as num).toDouble(),
    carbsG: (p['carbs_g'] as num).toDouble(),
    waterMl: (p['water_ml'] as num).toInt(),
    source: 'manual',
  );
}

final profileSaveProvider = Provider(
  (ref) =>
      (
        String profileId,
        Map<String, dynamic> payload, {
        String? initialWeightZone,
      }) async {
        final db = ref.read(databaseProvider), clock = ref.read(clockProvider);
        final ids = ref.read(idGeneratorProvider);
        final current = await OnboardingStore(db, clock).load();
        final data = Map<String, dynamic>.of(payload)
          ..remove('_account_revision');

        await db.transaction(() async {
          await OnboardingStore(db, clock).save(data);
          if (initialWeightZone != null && current?['completed'] != true) {
            final now = clock.nowUtc().toLocal();
            final target = _target(data, ids.next());
            if (target != null) {
              await NutritionDiaryStore(
                db,
                clock,
                ids,
              ).saveTarget(target, effectiveFrom: diaryDate(now));
            }
            if (data['weight'] is num) {
              await ProgressStore(db, clock, ids).save(
                ProgressEntry(
                  id: ids.next(),
                  day: diaryDate(now),
                  zoneId: initialWeightZone,
                  offsetMinutes: now.timeZoneOffset.inMinutes,
                  kind: ProgressKind.weight,
                  value: ((data['weight'] as num) * ProgressKind.weight.scale)
                      .round(),
                  note: 'Starting weight',
                ),
              );
            }
          }
        });
        ref.invalidate(activeProfileProvider);
        ref.invalidate(workoutSetupProvider);
      },
);

final onboardingSaveProvider = Provider(
  (ref) =>
      (String profileId, Map<String, dynamic> payload, String zoneId) =>
          ref.read(profileSaveProvider)(
            profileId,
            payload,
            initialWeightZone: zoneId,
          ),
);
