import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/identity/id_generator.dart';
import 'package:forma/core/profile/local_profile.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/nutrition_diary.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';

class _TestClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 11, 3, 12);
}

class _TestIds implements IdGenerator {
  int _counter = 0;
  @override
  String next() =>
      '00000000-0000-4000-8000-${(++_counter).toString().padLeft(12, '0')}';
}

const profilePayload = <String, dynamic>{
  'name': 'Test',
  'goal': 'maintain',
  'gender': 'female',
  'age': 30,
  'height': 170,
  'weight': 65.0,
  'weight_text': '65.0',
  'activity': 'moderate',
  'experience': 'beginner',
  'days': [1, 3, 5],
  'target_kcal': 2100,
  'protein_g': 120,
  'fat_g': 65,
  'carbs_g': 260,
  'water_ml': 2200,
  'completed': true,
  'step': 5,
};

void main() {
  test(
    'questionnaire survives database restart and edits preserve manual targets',
    () async {
      final dir = await Directory.systemTemp.createTemp('forma-profile-');
      final file = File('${dir.path}/data.sqlite');
      var db = AppDatabase(NativeDatabase(file));
      final clock = _TestClock(), ids = _TestIds();

      ProviderContainer container() => ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          clockProvider.overrideWithValue(clock),
          idGeneratorProvider.overrideWithValue(ids),
        ],
      );

      var scope = container();
      expect(await scope.read(workoutSetupProvider.future), isNull);

      await scope.read(onboardingSaveProvider)(
        localProfileId,
        Map.of(profilePayload),
        'UTC',
      );
      expect(
        (await scope.read(workoutSetupProvider.future))?['completed'],
        true,
      );
      expect(await db.select(db.progressEntries).get(), hasLength(1));

      // Ordinary profile edits must preserve history and manual nutrition targets.
      final store = NutritionDiaryStore(db, clock, ids);
      final saved = (await store.loadDay('2026-11-03')).target!;
      await store.saveTarget(
        DiaryNutritionTarget(
          id: 'manual',
          energyKcal: 2875,
          proteinG: saved.proteinG,
          fatG: saved.fatG,
          carbsG: saved.carbsG,
          waterMl: saved.waterMl,
          source: 'manual',
        ),
        effectiveFrom: '2026-11-03',
      );

      final edit = {
        ...(await scope.read(workoutSetupProvider.future))!,
        'name': 'Edited',
      };
      await scope.read(profileSaveProvider)(localProfileId, edit);
      expect((await store.loadDay('2026-11-03')).target!.energyKcal, 2875);
      expect(await db.select(db.progressEntries).get(), hasLength(1));

      scope.dispose();
      await db.close();

      db = AppDatabase(NativeDatabase(file));
      scope = container();
      expect(
        (await scope.read(workoutSetupProvider.future))?['name'],
        'Edited',
      );
      expect(await db.select(db.progressEntries).get(), hasLength(1));
      final targets = await db.select(db.nutritionTargets).get();
      expect(targets, hasLength(1));
      expect(targets.single.energyKcal, 2875);

      scope.dispose();
      await db.close();
      await dir.delete(recursive: true);
    },
  );

  test('unknown parameters survive restart without fabricated facts', () async {
    final dir = await Directory.systemTemp.createTemp('forma-unknown-profile-');
    final file = File('${dir.path}/data.sqlite');
    var db = AppDatabase(NativeDatabase(file));
    final clock = _TestClock(), ids = _TestIds();

    ProviderContainer container() => ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
        idGeneratorProvider.overrideWithValue(ids),
      ],
    );

    var scope = container();
    final payload = Map<String, dynamic>.of(profilePayload);
    const unknown = [
      'age',
      'height',
      'weight',
      'weight_text',
      'target_kcal',
      'protein_g',
      'fat_g',
      'carbs_g',
      'water_ml',
    ];
    for (final key in unknown) {
      payload[key] = null;
    }

    await scope.read(onboardingSaveProvider)(localProfileId, payload, 'UTC');

    Future<void> verify() async {
      final saved = await scope.read(workoutSetupProvider.future);
      expect(saved?['completed'], true);
      for (final key in unknown) {
        expect(saved![key], isNull, reason: key);
      }
      expect(await db.select(db.progressEntries).get(), isEmpty);
      expect(await db.select(db.nutritionTargets).get(), isEmpty);
    }

    await verify();
    scope.dispose();
    await db.close();

    db = AppDatabase(NativeDatabase(file));
    scope = container();
    await verify();

    scope.dispose();
    await db.close();
    await dir.delete(recursive: true);
  });
}
