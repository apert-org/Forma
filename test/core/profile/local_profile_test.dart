import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/core/time/clock.dart';

class _FixedClock implements Clock {
  @override
  DateTime nowUtc() => DateTime.utc(2026, 12, 31, 12);
}

void main() {
  test('activeProfileProvider creates and persists local profile', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(_FixedClock()),
      ],
    );
    addTearDown(container.dispose);

    final initial = await container.read(activeProfileProvider.future);
    expect(initial.id, localProfileId);
    expect(initial.displayName, isNull);

    await container
        .read(activeProfileProvider.notifier)
        .updateDisplayName('  Alex  ');
    final updated = await container.read(activeProfileProvider.future);
    expect(updated.id, localProfileId);
    expect(updated.displayName, 'Alex');

    await container
        .read(activeProfileProvider.notifier)
        .updateDisplayName('   ');
    final cleared = await container.read(activeProfileProvider.future);
    expect(cleared.displayName, isNull);

    await container.read(activeProfileProvider.notifier).ensureExists();
    final rows = await db.select(db.localProfiles).get();
    expect(rows, hasLength(1));
    expect(rows.single.id, localProfileId);
  });
}
