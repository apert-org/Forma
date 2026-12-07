import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/assistant/data/ai_settings_store.dart';
import 'package:forma/features/assistant/domain/ai_settings.dart';

void main() {
  group('AiSettings validation', () {
    test('remote HTTPS providers require non-empty API key and model', () {
      const missingKey = AiSettings(
        providerPreset: AiProviderPreset.deepseek,
        baseUrl: 'https://api.deepseek.com/v1',
        model: 'deepseek-chat',
        apiKey: '',
      );
      expect(missingKey.isConfigured, isFalse);
      expect(missingKey.validationError, contains('API key'));

      final configured = missingKey.copyWith(apiKey: 'sk-test-123');
      expect(configured.isConfigured, isTrue);
      expect(configured.validationError, isNull);
      expect(configured.isDeepSeekEndpoint, isTrue);
      expect(
        configured.endpointUri('/chat/completions').toString(),
        'https://api.deepseek.com/v1/chat/completions',
      );
    });

    test('remote HTTP is rejected while localhost and LAN HTTP are allowed without key', () {
      const remoteHttp = AiSettings(
        providerPreset: AiProviderPreset.custom,
        baseUrl: 'http://example.com/v1',
        model: 'my-model',
        apiKey: 'sk-123',
      );
      expect(remoteHttp.hasValidBaseUrl, isFalse);
      expect(remoteHttp.isConfigured, isFalse);
      expect(remoteHttp.validationError, contains('https://'));

      for (final localUrl in [
        'http://localhost:11434/v1',
        'http://127.0.0.1:11434/v1/',
        'http://10.0.2.2:11434/v1',
        'http://192.168.1.42:1234/v1',
        'http://10.0.0.12:8080/v1',
        'http://172.16.5.4:11434/v1',
        'http://[::1]:11434/v1',
      ]) {
        final settings = AiSettings(
          providerPreset: AiProviderPreset.ollama,
          baseUrl: localUrl,
          model: 'llama3.2',
        );
        expect(settings.isLocalEndpoint, isTrue, reason: localUrl);
        expect(settings.hasValidBaseUrl, isTrue, reason: localUrl);
        expect(settings.requiresApiKey, isFalse, reason: localUrl);
        expect(settings.isConfigured, isTrue, reason: localUrl);
      }
    });

    test(
      'custom local endpoint works without key and toString redacts secrets',
      () {
        const customLocal = AiSettings(
          providerPreset: AiProviderPreset.custom,
          baseUrl: 'http://192.168.0.10:8000/v1/',
          model: 'qwen2.5',
          apiKey: '',
        );
        expect(customLocal.normalizedBaseUrl, 'http://192.168.0.10:8000/v1');
        expect(customLocal.isConfigured, isTrue);

        const secret = 'sk-super-secret-value-999';
        const withKey = AiSettings(
          providerPreset: AiProviderPreset.openai,
          baseUrl: 'https://api.openai.com/v1',
          model: 'gpt-4o-mini',
          apiKey: secret,
        );
        expect(withKey.toString(), isNot(contains(secret)));
        expect(withKey.toString(), contains('hasKey=true'));
      },
    );

    test('missing model or invalid URL is rejected', () {
      const emptyModel = AiSettings(
        providerPreset: AiProviderPreset.ollama,
        baseUrl: 'http://localhost:11434/v1',
        model: '   ',
      );
      expect(emptyModel.isConfigured, isFalse);
      expect(emptyModel.validationError, contains('model'));

      const badUrl = AiSettings(
        providerPreset: AiProviderPreset.custom,
        baseUrl: 'ftp://localhost:11434/v1',
        model: 'llama3.2',
      );
      expect(badUrl.isConfigured, isFalse);
      expect(badUrl.validationError, isNotNull);
    });
  });

  group('AiSettingsStore', () {
    test('saves, reloads, toggles consent, and clears settings', () async {
      final memory = MemoryKeyValueStore();
      final store = AiSettingsStore(storage: memory);

      final initial = await store.load();
      expect(initial.providerPreset, AiProviderPreset.deepseek);
      expect(initial.baseUrl, AiProviderPreset.deepseek.defaultBaseUrl);
      expect(initial.model, AiProviderPreset.deepseek.defaultModel);
      expect(initial.apiKey, isEmpty);
      expect(initial.webSearchEnabled, isTrue);
      expect(await store.readConsent(), isFalse);

      const custom = AiSettings(
        providerPreset: AiProviderPreset.openrouter,
        baseUrl: 'https://openrouter.ai/api/v1/',
        model: 'openai/gpt-4o-mini',
        apiKey: '  sk-or-test-key  ',
        webSearchEnabled: false,
      );
      await store.save(custom);
      await store.writeConsent(true);

      final loaded = await store.load();
      expect(loaded.providerPreset, AiProviderPreset.openrouter);
      expect(loaded.baseUrl, 'https://openrouter.ai/api/v1');
      expect(loaded.model, 'openai/gpt-4o-mini');
      expect(loaded.apiKey, 'sk-or-test-key');
      expect(loaded.webSearchEnabled, isFalse);
      expect(await store.readConsent(), isTrue);

      await store.clear();
      final reset = await store.load();
      expect(reset.providerPreset, AiProviderPreset.deepseek);
      expect(reset.apiKey, isEmpty);
      expect(reset.webSearchEnabled, isTrue);
      // Clearing provider settings preserves the consent choice until revoked.
      expect(await store.readConsent(), isTrue);

      await store.writeConsent(false);
      expect(await store.readConsent(), isFalse);
    });
  });
}
