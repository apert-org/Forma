import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/assistant/data/ai_settings_store.dart';
import 'package:forma/features/assistant/domain/ai_settings.dart';

import '../../support/test_helpers.dart';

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

    test('exposes only DeepSeek, OpenRouter, and Custom with legacy fromId mapping', () {
      expect(AiProviderPreset.values, [
        AiProviderPreset.deepseek,
        AiProviderPreset.openrouter,
        AiProviderPreset.custom,
      ]);
      expect(AiProviderPreset.deepseek.recommended, isTrue);
      expect(AiProviderPreset.openrouter.recommended, isFalse);
      expect(AiProviderPreset.custom.recommended, isFalse);

      expect(AiProviderPreset.fromId('openai'), AiProviderPreset.custom);
      expect(AiProviderPreset.fromId('OPENAI'), AiProviderPreset.custom);
      expect(AiProviderPreset.fromId('ollama'), AiProviderPreset.custom);
      expect(AiProviderPreset.fromId('ollama '), AiProviderPreset.custom);
      expect(
        AiProviderPreset.fromId('openrouter'),
        AiProviderPreset.openrouter,
      );
      expect(AiProviderPreset.fromId('custom'), AiProviderPreset.custom);
      expect(AiProviderPreset.fromId(null), AiProviderPreset.deepseek);
      expect(AiProviderPreset.fromId(''), AiProviderPreset.deepseek);
      expect(AiProviderPreset.fromId('unknown'), AiProviderPreset.deepseek);
    });

    test(
      'remote HTTPS custom endpoint requires API key while local hosts do not',
      () {
        const remoteCustom = AiSettings(
          providerPreset: AiProviderPreset.custom,
          baseUrl: 'https://ollama.example.com/v1',
          model: 'llama3.2',
          apiKey: '',
        );
        expect(remoteCustom.isLocalEndpoint, isFalse);
        expect(remoteCustom.requiresApiKey, isTrue);
        expect(remoteCustom.isConfigured, isFalse);
        expect(remoteCustom.validationError, contains('API key'));

        expect(
          remoteCustom.copyWith(apiKey: 'ollama-token').isConfigured,
          isTrue,
        );
      },
    );

    test('remote HTTP is rejected while localhost, LAN, and IPv6 ULA/link-local HTTP are allowed without key', () {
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
        'http://[fd12:3456:789a::1]:11434/v1',
        'http://[fe80::1%eth0]:11434/v1',
      ]) {
        final settings = AiSettings(
          providerPreset: AiProviderPreset.custom,
          baseUrl: localUrl,
          model: 'llama3.2',
        );
        expect(settings.isLocalEndpoint, isTrue, reason: localUrl);
        expect(settings.hasValidBaseUrl, isTrue, reason: localUrl);
        expect(settings.requiresApiKey, isFalse, reason: localUrl);
        expect(settings.isConfigured, isTrue, reason: localUrl);
      }
    });

    test('endpointUri preserves base query parameters for gateways', () {
      const azure = AiSettings(
        providerPreset: AiProviderPreset.custom,
        baseUrl: 'https://my-gateway.openai.azure.com/openai/deployments/gpt4o?api-version=2024-10-01',
        model: 'gpt4o',
        apiKey: 'azure-key',
      );
      expect(
        azure.endpointUri('/chat/completions').toString(),
        'https://my-gateway.openai.azure.com/openai/deployments/gpt4o/chat/completions?api-version=2024-10-01',
      );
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
          providerPreset: AiProviderPreset.custom,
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
        providerPreset: AiProviderPreset.custom,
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
    test('saves, reloads, scopes consent to provider+host, and clears consent on clear()', () async {
      final memory = MemoryKeyValueStore();
      final store = AiSettingsStore(storage: memory);

      final initial = await store.load();
      expect(initial.providerPreset, AiProviderPreset.deepseek);
      expect(initial.baseUrl, AiProviderPreset.deepseek.defaultBaseUrl);
      expect(initial.model, AiProviderPreset.deepseek.defaultModel);
      expect(initial.apiKey, isEmpty);
      expect(initial.webSearchEnabled, isTrue);
      expect(await store.hasConsentFor(initial), isFalse);

      const localCustom = AiSettings(
        providerPreset: AiProviderPreset.custom,
        baseUrl: 'http://localhost:11434/v1',
        model: 'llama3.2',
      );
      const openRouter = AiSettings(
        providerPreset: AiProviderPreset.openrouter,
        baseUrl: 'https://openrouter.ai/api/v1/',
        model: 'openai/gpt-4o-mini',
        apiKey: '  sk-or-test-key  ',
        webSearchEnabled: false,
      );
      const differentHost = AiSettings(
        providerPreset: AiProviderPreset.openrouter,
        baseUrl: 'https://proxy.example.com/v1',
        model: 'openai/gpt-4o-mini',
        apiKey: 'sk-or-test-key',
      );

      await store.save(localCustom);
      await store.writeConsentFor(localCustom);
      expect(await store.hasConsentFor(localCustom), isTrue);

      // Switching from local custom endpoint to remote OpenRouter invalidates consent.
      await store.save(openRouter);
      final loaded = await store.load();
      expect(loaded.providerPreset, AiProviderPreset.openrouter);
      expect(loaded.baseUrl, 'https://openrouter.ai/api/v1');
      expect(loaded.model, 'openai/gpt-4o-mini');
      expect(loaded.apiKey, 'sk-or-test-key');
      expect(loaded.webSearchEnabled, isFalse);
      expect(await store.hasConsentFor(loaded), isFalse);

      await store.writeConsentFor(loaded);
      expect(await store.hasConsentFor(loaded), isTrue);
      // Same preset but different host also requires re-consent.
      expect(await store.hasConsentFor(differentHost), isFalse);

      // Clearing settings also clears consent.
      await store.clear();
      final reset = await store.load();
      expect(reset.providerPreset, AiProviderPreset.deepseek);
      expect(reset.apiKey, isEmpty);
      expect(reset.webSearchEnabled, isTrue);
      expect(await store.hasConsentFor(loaded), isFalse);
      expect(await store.hasConsentFor(reset), isFalse);
    });
  });
}
