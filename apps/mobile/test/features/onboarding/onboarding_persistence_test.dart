import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/identity/id_generator.dart';
import 'package:forma/core/profile/local_profile.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/onboarding/application/onboarding_provider.dart';

import 'account_profile_test.dart' show profilePayload;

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

void main() {
  test('failed local commit rolls back setup, target and weight; retry succeeds idempotently', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final clock = _TestClock(), ids = _TestIds();
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
        idGeneratorProvider.overrideWithValue(ids),
      ],
    );

    await db.customStatement(
      "CREATE TRIGGER fail_initial_weight BEFORE INSERT ON progress_entries BEGIN SELECT RAISE(ABORT, 'injected storage failure'); END",
    );
    await expectLater(
      container.read(onboardingSaveProvider)(
        localProfileId,
        Map.of(profilePayload),
        'UTC',
      ),
      throwsA(anything),
    );
    expect(await db.select(db.workoutSetup).get(), isEmpty);
    expect(await db.select(db.nutritionTargets).get(), isEmpty);
    expect(await db.select(db.progressEntries).get(), isEmpty);

    await db.customStatement('DROP TRIGGER fail_initial_weight');
    await container.read(onboardingSaveProvider)(
      localProfileId,
      Map.of(profilePayload),
      'UTC',
    );
    expect(
      (await container.read(workoutSetupProvider.future))?['completed'],
      true,
    );
    expect(await db.select(db.nutritionTargets).get(), hasLength(1));
    expect(await db.select(db.progressEntries).get(), hasLength(1));

    await container.read(onboardingSaveProvider)(
      localProfileId,
      Map.of(profilePayload),
      'UTC',
    );
    expect(await db.select(db.progressEntries).get(), hasLength(1));

    container.dispose();
    await db.close();
  });
}
