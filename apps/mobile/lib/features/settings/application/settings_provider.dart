import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/local_storage.dart';
import '../../../core/profile/local_profile_provider.dart';
import '../data/settings_store.dart';
import '../domain/settings_preferences.dart';

final settingsStoreProvider = FutureProvider<SettingsStore>((ref) async {
  final profileFuture = ref.watch(activeProfileProvider.future);
  final db = ref.watch(databaseProvider);
  await profileFuture;
  return SettingsStore(db);
}, retry: (_, _) => null);

// The app observes this at startup. Theme is derived from the same persisted
// stream as settings, including imports and local reset.
final settingsPreferencesProvider = StreamProvider<SettingsPreferences>((ref) {
  final storeFuture = ref.watch(settingsStoreProvider.future);
  return storeFuture.asStream().asyncExpand((store) => store.watch());
}, retry: (_, _) => null);

class SettingsController {
  SettingsController(this._ref);

  final Ref _ref;

  Future<void> update(
    SettingsPreferences Function(SettingsPreferences current) transform,
  ) async {
    final store = await _ref.read(settingsStoreProvider.future);
    final current = await store.load();
    final updated = transform(current);
    await store.save(updated);
  }

  Future<void> setTheme(AppThemePreference theme) =>
      update((current) => current.copyWith(theme: theme));
}

final settingsControllerProvider = Provider<SettingsController>((ref) {
  return SettingsController(ref);
});
