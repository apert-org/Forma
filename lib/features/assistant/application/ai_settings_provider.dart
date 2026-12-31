import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/ai_settings_store.dart';
import '../data/assistant_http.dart';
import '../domain/ai_settings.dart';

export '../data/assistant_http.dart'
    show AiConnectionResult, AiConnectionTester, testAiProviderConnection;
export '../domain/ai_settings.dart';

final aiSettingsStoreProvider = Provider<AiSettingsStore>(
  (ref) => AiSettingsStore(),
);

final aiConnectionTesterProvider = Provider<AiConnectionTester>(
  (ref) => testAiProviderConnection,
);

final aiSettingsProvider =
    AsyncNotifierProvider<AiSettingsController, AiSettings>(
      AiSettingsController.new,
      retry: (_, _) => null,
    );

class AiSettingsController extends AsyncNotifier<AiSettings> {
  @override
  Future<AiSettings> build() => ref.watch(aiSettingsStoreProvider).load();

  Future<void> save(AiSettings settings) async {
    final normalized = settings.copyWith(
      baseUrl: settings.normalizedBaseUrl,
      model: settings.model.trim(),
      apiKey: settings.apiKey.trim(),
    );
    await ref.read(aiSettingsStoreProvider).save(normalized);
    if (!ref.mounted) return;
    state = AsyncData(normalized);
  }

  Future<void> clear() async {
    await ref.read(aiSettingsStoreProvider).clear();
    if (!ref.mounted) return;
    state = const AsyncData(AiSettings());
    ref.invalidate(aiConsentProvider);
  }

  Future<AiConnectionResult> testConnection(AiSettings settings) =>
      ref.read(aiConnectionTesterProvider)(settings);
}

final aiConsentProvider = AsyncNotifierProvider<AiConsentController, bool>(
  AiConsentController.new,
  retry: (_, _) => null,
);

class AiConsentController extends AsyncNotifier<bool> {
  @override
  Future<bool> build() async {
    final settings = await ref.watch(aiSettingsProvider.future);
    return ref.watch(aiSettingsStoreProvider).hasConsentFor(settings);
  }

  Future<void> grant() async {
    final settings = await ref.read(aiSettingsProvider.future);
    await ref.read(aiSettingsStoreProvider).writeConsentFor(settings);
    if (!ref.mounted) return;
    state = const AsyncData(true);
  }

  Future<void> revoke() async {
    await ref.read(aiSettingsStoreProvider).clearConsent();
    if (!ref.mounted) return;
    state = const AsyncData(false);
  }
}
