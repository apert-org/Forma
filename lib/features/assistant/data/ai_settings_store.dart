import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/ai_settings.dart';

abstract interface class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Persists BYOK provider settings and API keys exclusively in device secure
/// storage. API keys are never logged or exported in backups.
///
/// Data-sharing consent is scoped to `(providerPreset, normalizedBaseUrl)` and
/// cleared whenever settings are cleared so switching hosts always re-prompts.
class AiSettingsStore {
  AiSettingsStore({SecureKeyValueStore? storage})
    : _storage = storage ?? FlutterSecureKeyValueStore();

  static const _keyPreset = 'forma_ai_provider_preset';
  static const _keyBaseUrl = 'forma_ai_base_url';
  static const _keyModel = 'forma_ai_model';
  static const _keyApiKey = 'forma_ai_api_key';
  static const _keyWebSearch = 'forma_ai_web_search_enabled';
  static const _keyConsentScope = 'forma_ai_consent_scope';
  static const _legacyKeyConsent = 'forma_ai_consent_granted';

  final SecureKeyValueStore _storage;

  Future<AiSettings> load() async {
    final presetRaw = await _storage.read(_keyPreset);
    final preset = AiProviderPreset.fromId(presetRaw);
    final baseUrl = await _storage.read(_keyBaseUrl);
    final model = await _storage.read(_keyModel);
    final apiKey = await _storage.read(_keyApiKey);
    final webSearchRaw = await _storage.read(_keyWebSearch);

    return AiSettings(
      providerPreset: preset,
      baseUrl: baseUrl ?? preset.defaultBaseUrl,
      model: model ?? preset.defaultModel,
      apiKey: apiKey ?? '',
      webSearchEnabled: webSearchRaw == null
          ? true
          : webSearchRaw.toLowerCase() != 'false',
    );
  }

  Future<void> save(AiSettings settings) async {
    await _storage.write(_keyPreset, settings.providerPreset.id);
    await _storage.write(_keyBaseUrl, settings.normalizedBaseUrl);
    await _storage.write(_keyModel, settings.model.trim());
    final trimmedKey = settings.apiKey.trim();
    if (trimmedKey.isEmpty) {
      await _storage.delete(_keyApiKey);
    } else {
      await _storage.write(_keyApiKey, trimmedKey);
    }
    await _storage.write(
      _keyWebSearch,
      settings.webSearchEnabled ? 'true' : 'false',
    );
  }

  Future<void> clear() async {
    await _storage.delete(_keyPreset);
    await _storage.delete(_keyBaseUrl);
    await _storage.delete(_keyModel);
    await _storage.delete(_keyApiKey);
    await _storage.delete(_keyWebSearch);
    await clearConsent();
  }

  Future<String?> readConsentScope() async => _storage.read(_keyConsentScope);

  Future<bool> hasConsentFor(AiSettings settings) async {
    final scope = await readConsentScope();
    return scope != null && scope == settings.consentScope;
  }

  Future<void> writeConsentFor(AiSettings settings) async {
    await _storage.write(_keyConsentScope, settings.consentScope);
    await _storage.delete(_legacyKeyConsent);
  }

  Future<void> clearConsent() async {
    await _storage.delete(_keyConsentScope);
    await _storage.delete(_legacyKeyConsent);
  }
}
