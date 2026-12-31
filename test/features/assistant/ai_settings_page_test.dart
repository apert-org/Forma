import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/assistant/application/ai_settings_provider.dart';
import 'package:forma/features/assistant/data/ai_settings_store.dart';
import 'package:forma/features/assistant/presentation/ai_settings_page.dart';

import '../../support/test_helpers.dart';

void main() {
  setUpAll(loadFormaTestFonts);

  for (final dark in [true, false]) {
    testWidgets(
      'AiSettingsPage switches presets, saves, tests connection, clears, and handles 320px at 200% text dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        final memory = MemoryKeyValueStore();
        final store = AiSettingsStore(storage: memory);
        AiSettings? testedSettings;
        var nextResult = const AiConnectionResult(
          ok: true,
          message: 'Connected to Ollama.',
          latencyMs: 42,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              aiSettingsStoreProvider.overrideWithValue(store),
              aiConnectionTesterProvider.overrideWithValue((settings) async {
                testedSettings = settings;
                return nextResult;
              }),
            ],
            child: MaterialApp(
              theme: dark ? FormaTheme.dark : FormaTheme.light,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  size: const Size(320, 640),
                  textScaler: const TextScaler.linear(2),
                  disableAnimations: true,
                ),
                child: child!,
              ),
              home: const AiSettingsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('AI Assistant'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('ai-preset-deepseek')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('ai-preset-openrouter')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('ai-preset-custom')), findsOneWidget);
        expect(find.byKey(const ValueKey('ai-preset-openai')), findsNothing);
        expect(find.byKey(const ValueKey('ai-preset-ollama')), findsNothing);
        expect(
          find.byKey(const ValueKey('ai-preset-recommended-badge')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // Select Custom preset and configure a local endpoint (no API key required).
        await tester.tap(find.byKey(const ValueKey('ai-preset-custom')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('ai-preset-recommended-badge')),
          findsNothing,
        );

        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('ai-base-url-field')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(
          find.byKey(const ValueKey('ai-base-url-field')),
          'http://localhost:11434/v1',
        );
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('ai-model-field')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.enterText(
          find.byKey(const ValueKey('ai-model-field')),
          'llama3.2',
        );
        await tester.pumpAndSettle();

        // Scroll to Test Connection and run it.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('ai-test-btn')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('ai-test-btn')));
        await tester.pumpAndSettle();

        expect(testedSettings?.providerPreset, AiProviderPreset.custom);
        expect(testedSettings?.baseUrl, 'http://localhost:11434/v1');
        expect(find.textContaining('Connected to Ollama.'), findsOneWidget);

        // Save settings and verify persistence.
        await tester.tap(find.byKey(const ValueKey('ai-save-btn')));
        await tester.pumpAndSettle();
        expect(find.text('AI settings saved on this device.'), findsOneWidget);

        final saved = await store.load();
        expect(saved.providerPreset, AiProviderPreset.custom);
        expect(saved.baseUrl, 'http://localhost:11434/v1');
        expect(saved.model, 'llama3.2');

        // Failure state from Test Connection renders cleanly.
        nextResult = const AiConnectionResult(
          ok: false,
          message: 'Invalid API key or insufficient permissions.',
        );
        await tester.tap(find.byKey(const ValueKey('ai-test-btn')));
        await tester.pumpAndSettle();
        expect(
          find.text('Invalid API key or insufficient permissions.'),
          findsOneWidget,
        );

        // Clear resets back to defaults after confirmation.
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('ai-clear-btn')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('ai-clear-btn')));
        await tester.pumpAndSettle();
        final confirmClear = find.text('Clear').last;
        await tester.ensureVisible(confirmClear);
        await tester.pumpAndSettle();
        await tester.tap(confirmClear);
        await tester.pumpAndSettle();

        final cleared = await store.load();
        expect(cleared.providerPreset, AiProviderPreset.deepseek);
        expect(cleared.apiKey, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
