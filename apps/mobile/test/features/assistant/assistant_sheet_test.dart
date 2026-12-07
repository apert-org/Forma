import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/design_system/theme.dart';
import 'package:forma/features/assistant/application/ai_settings_provider.dart';
import 'package:forma/features/assistant/application/assistant_provider.dart';
import 'package:forma/features/assistant/application/voice_capture.dart';
import 'package:forma/features/assistant/data/assistant_history_store.dart';
import 'package:forma/features/assistant/data/food_photo_input.dart';
import 'package:forma/features/assistant/domain/assistant.dart';
import 'package:forma/features/assistant/domain/voice_input.dart';
import 'package:forma/features/assistant/presentation/assistant_activity.dart';
import 'package:forma/features/assistant/presentation/assistant_sheet.dart';

import 'voice_capture_test.dart' show FakeVoiceInput;

const _configuredSettings = AiSettings(
  providerPreset: AiProviderPreset.deepseek,
  baseUrl: 'https://api.deepseek.com/v1',
  model: 'deepseek-chat',
  apiKey: 'sk-test-123',
);

const _unconfiguredSettings = AiSettings(
  providerPreset: AiProviderPreset.deepseek,
  baseUrl: 'https://api.deepseek.com/v1',
  model: 'deepseek-chat',
  apiKey: '',
);

AgentState scene(String kind) => kind == 'empty'
    ? AgentState()
    : AgentState(
        busy: kind == 'thinking',
        draft: kind == 'preview' ? 'What if I train at home?' : '',
        error: kind == 'error'
            ? 'Could not get a response. Please try again.'
            : null,
        retryable: kind == 'error',
        items: [
          AgentItem(
            role: 'user',
            text: kind == 'preview'
                ? 'Build a 3-day workout program'
                : 'How did my week go?',
          ),
          if (kind != 'preview')
            AgentItem(
              role: 'assistant',
              text: 'Your diary has entries for three days. Averages include only logged days.',
            ),
          if (kind != 'error')
            AgentItem(
              role: 'tool',
              operationId: 'preview',
              result: {
                'status': kind == 'preview'
                    ? 'awaiting_confirmation'
                    : 'completed',
                'action_label': 'Create program',
                'card': {
                  'title': kind == 'preview'
                      ? 'New program · Full Body'
                      : 'Period in numbers',
                  'rows': kind == 'preview'
                      ? [
                          {'label': 'Days', 'value': 'Mon, Wed, Fri'},
                          {
                            'label': 'Barbell Bench Press',
                            'value': '8 reps / 8 reps / 8 reps',
                          },
                          {
                            'label': 'Barbell Squat',
                            'value': '10 reps / 10 reps',
                          },
                        ]
                      : [
                          {
                            'label': 'Workouts',
                            'value': '2 completed · 1 partial',
                          },
                          {'label': 'Nutrition', 'value': '3 of 7 days logged'},
                          {'label': 'Average calories', 'value': '2,140 kcal'},
                          {'label': 'Average protein', 'value': '118 g'},
                          {'label': 'Weight change', 'value': 'No data'},
                        ],
                },
              },
            ),
          if (kind == 'preview')
            AgentItem(
              role: 'assistant',
              text: 'Review the exercises and days. The program saves after you confirm.',
            ),
        ],
      );

class _Controller extends AgentController {
  _Controller(this.initial, {this.onOpen, this.onDelete, this.onClearAll});
  final AgentState initial;
  final void Function(String id)? onOpen, onDelete;
  final VoidCallback? onClearAll;
  @override
  AgentState build() => initial;
  void emit(AgentState next) => state = next;
  @override
  Future<void> openThread(String threadId) async => onOpen?.call(threadId);
  @override
  Future<void> deleteThread(String threadId) async => onDelete?.call(threadId);
  @override
  Future<void> clearHistory() async => onClearAll?.call();
}

class _FixtureProfile extends LocalProfileController {
  @override
  Future<LocalProfile> build() async => const LocalProfile(id: localProfileId);
}

class _FixtureAiSettings extends AiSettingsController {
  _FixtureAiSettings(this.settings);
  final AiSettings settings;
  @override
  Future<AiSettings> build() async => settings;
}

class _FixtureConsent extends AiConsentController {
  _FixtureConsent(this.initial);
  bool initial;
  @override
  Future<bool> build() async => initial;
  @override
  Future<void> grant() async {
    initial = true;
    state = const AsyncData(true);
  }
}

class _PhotoInput extends FoodPhotoInput {
  bool? pickedCamera;
  @override
  Future<AgentPhoto?> pick({required bool camera}) async {
    pickedCamera = camera;
    return null;
  }
}

void main() {
  setUpAll(() async {
    await (FontLoader(
      'Onest',
    )..addFont(rootBundle.load('assets/fonts/Onest.ttf'))).load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  testWidgets(
    'unconfigured AI settings shows setup prompt and disables composer',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agentSuggestionsProvider.overrideWith((ref) async => <String>[]),
            activeProfileProvider.overrideWith(_FixtureProfile.new),
            aiSettingsProvider.overrideWith(
              () => _FixtureAiSettings(_unconfiguredSettings),
            ),
            agentControllerProvider.overrideWith(
              () => _Controller(AgentState()),
            ),
          ],
          child: MaterialApp(
            theme: FormaTheme.dark,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                size: const Size(320, 640),
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: AssistantSheet(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Set up AI Assistant'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('assistant-configure-ai-btn')),
        findsOneWidget,
      );
      expect(find.text('Configure AI Assistant'), findsOneWidget);
      final sendButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('Send message'),
          matching: find.byType(IconButton),
        ),
      );
      expect(sendButton.onPressed, isNull);
      final micButton = tester.widget<IconButton>(
        find.ancestor(
          of: find.byTooltip('Voice input'),
          matching: find.byType(IconButton),
        ),
      );
      expect(micButton.onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'photo source remains usable at 320px and 200% text; cancelled picker sends nothing',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final photos = _PhotoInput();
      final controller = _Controller(AgentState());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            activeProfileProvider.overrideWith(_FixtureProfile.new),
            aiSettingsProvider.overrideWith(
              () => _FixtureAiSettings(_configuredSettings),
            ),
            agentSuggestionsProvider.overrideWith((ref) async => <String>[]),
            agentControllerProvider.overrideWith(() => controller),
            foodPhotoInputProvider.overrideWithValue(photos),
          ],
          child: MaterialApp(
            theme: FormaTheme.light,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: true,
              ),
              child: child!,
            ),
            home: const Scaffold(body: AgentComposer()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ask or log something...'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Attach food photo'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose from gallery'));
      await tester.pumpAndSettle();
      expect(photos.pickedCamera, false);
      expect(find.text('How can I help?'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'empty actions and fullscreen preserve draft, scrolling older Markdown does not jump',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final c = _Controller(AgentState());
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agentSuggestionsProvider.overrideWith((ref) async => <String>[]),
            agentControllerProvider.overrideWith(() => c),
            activeProfileProvider.overrideWith(_FixtureProfile.new),
            aiSettingsProvider.overrideWith(
              () => _FixtureAiSettings(_configuredSettings),
            ),
          ],
          child: MaterialApp(
            theme: FormaTheme.dark,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showAssistant(context),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.text('Identify food'), findsOneWidget);
      expect(find.text('Build a workout plan'), findsOneWidget);
      final sheet = find.byType(AssistantSheet);
      final before = tester.getSize(sheet).height;
      await tester.enterText(find.byType(TextField), 'My draft');
      await tester.tap(find.byTooltip('Full screen'));
      await tester.pumpAndSettle();
      expect(tester.getSize(sheet).height, greaterThan(before));
      expect(find.text('My draft'), findsOneWidget);

      final items = List.generate(
        20,
        (i) => AgentItem(
          role: 'assistant',
          text:
              '## Reply $i\n\n**Protein** — 100 g.\n\n- First point\n- Second point\n\n![do not load](https://example.invalid/private.png)',
        ),
      );
      c.emit(AgentState(items: items, draft: 'My draft'));
      await tester.pumpAndSettle();
      final list = tester.widget<ListView>(
        find.descendant(of: sheet, matching: find.byType(ListView)).first,
      );
      list.controller!.jumpTo(160);
      await tester.pumpAndSettle();
      expect(find.byTooltip('Jump to latest message'), findsOneWidget);
      final offset = list.controller!.offset;
      c.emit(
        AgentState(
          items: [
            ...items,
            AgentItem(role: 'assistant', text: 'Late reply'),
          ],
          draft: 'My draft',
        ),
      );
      await tester.pumpAndSettle();
      expect(list.controller!.offset, offset);
      await tester.tap(find.byTooltip('Jump to latest message'));
      await tester.pumpAndSettle();
      expect(list.controller!.position.extentAfter, lessThan(1));
      await tester.tap(find.byTooltip('Exit full screen'));
      await tester.pumpAndSettle();
      expect(find.text('My draft'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final dark in [true, false]) {
    for (final viewport in [const Size(320, 640), const Size(640, 320)]) {
      testWidgets(
        'agent large text keyboard semantics dark=$dark viewport=$viewport',
        (tester) async {
          await tester.binding.setSurfaceSize(viewport);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          final semantics = tester.ensureSemantics();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                agentSuggestionsProvider.overrideWith(
                  (ref) async => <String>[],
                ),
                activeProfileProvider.overrideWith(_FixtureProfile.new),
                aiSettingsProvider.overrideWith(
                  () => _FixtureAiSettings(_configuredSettings),
                ),
                agentControllerProvider.overrideWith(
                  () => _Controller(scene('preview')),
                ),
              ],
              child: MaterialApp(
                theme: dark ? FormaTheme.dark : FormaTheme.light,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    size: viewport,
                    textScaler: const TextScaler.linear(2),
                    viewInsets: const EdgeInsets.only(bottom: 200),
                    disableAnimations: true,
                  ),
                  child: child!,
                ),
                home: const Scaffold(
                  body: Align(
                    alignment: Alignment.bottomCenter,
                    child: AssistantSheet(),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byTooltip('Close assistant'), findsOneWidget);
          expect(find.byTooltip('Send message'), findsOneWidget);
          expect(find.byTooltip('AI settings'), findsOneWidget);
          expect(tester.getSemantics(find.byType(TextField)), isNotNull);
          semantics.dispose();
        },
      );
    }
  }

  for (final dark in [true, false]) {
    testWidgets(
      'voice entry, consent, cancellation and transcript dark=$dark',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(320, 640));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final native = FakeVoiceInput();
        final controller = _Controller(scene('preview'));
        final consent = _FixtureConsent(false);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              agentSuggestionsProvider.overrideWith((ref) async => <String>[]),
              activeProfileProvider.overrideWith(_FixtureProfile.new),
              aiSettingsProvider.overrideWith(
                () => _FixtureAiSettings(_configuredSettings),
              ),
              aiConsentProvider.overrideWith(() => consent),
              agentControllerProvider.overrideWith(() => controller),
              voiceInputProvider.overrideWithValue(native),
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
              home: const Scaffold(body: AgentComposer()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Voice input'));
        await tester.pumpAndSettle();
        expect(find.text('Data sharing notice'), findsOneWidget);
        expect(native.callbacks, isEmpty);
        await tester.tap(find.text('Not now'));
        await tester.pumpAndSettle();
        expect(native.callbacks, isEmpty);

        Finder microphone() => find.descendant(
          of: find.byType(AssistantSheet),
          matching: find.byTooltip('Voice input'),
        );
        await tester.tap(microphone());
        await tester.pumpAndSettle();
        await tester.tap(find.text('Allow data sharing'));
        await tester.pumpAndSettle();
        native.emit(const VoiceEvent(VoiceEventKind.listening));
        native.emit(
          const VoiceEvent(VoiceEventKind.partial, text: 'Add yogurt'),
        );
        await tester.pump();
        expect(find.text('Add yogurt'), findsOneWidget);
        await tester.tap(find.byTooltip('Cancel recording'));
        await tester.pumpAndSettle();
        expect(find.text('What if I train at home?'), findsOneWidget);

        await tester.tap(microphone());
        await tester.pumpAndSettle();
        native.emit(
          const VoiceEvent(
            VoiceEventKind.finalText,
            text: 'Add 200 g Greek yogurt',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text('What if I train at home? Add 200 g Greek yogurt'),
          findsOneWidget,
        );
        await tester.tap(find.byTooltip('Close assistant'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('history view lists threads, selects and deletes cleanly', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    bool clearedAll = false;
    String? openedId, deletedId;
    final controller = _Controller(
      AgentState(threadId: 't-1'),
      onOpen: (id) => openedId = id,
      onDelete: (id) => deletedId = id,
      onClearAll: () => clearedAll = true,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agentSuggestionsProvider.overrideWith((ref) async => <String>[]),
          activeProfileProvider.overrideWith(_FixtureProfile.new),
          aiSettingsProvider.overrideWith(
            () => _FixtureAiSettings(_configuredSettings),
          ),
          agentControllerProvider.overrideWith(() => controller),
          assistantThreadsProvider.overrideWith(
            (ref) => Stream.value(const [
              AssistantThreadSummary(
                id: 't-1',
                title: 'How was my week?',
                preview: 'Great progress over 7 days.',
                messageCount: 2,
                createdAt: '2026-11-23T10:00:00Z',
                updatedAt: '2026-11-23T10:01:00Z',
              ),
              AssistantThreadSummary(
                id: 't-2',
                title: 'Home workout plan',
                preview: 'Three sessions per week',
                messageCount: 4,
                createdAt: '2026-11-22T09:00:00Z',
                updatedAt: '2026-11-22T09:05:00Z',
              ),
            ]),
          ),
        ],
        child: MaterialApp(
          theme: FormaTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: const Size(320, 640),
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: AssistantSheet(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Chat history'));
    await tester.pumpAndSettle();
    expect(find.text('Chat history'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Home workout plan'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete "Home workout plan"'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Delete'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(deletedId, 't-2');

    await tester.tap(find.text('Home workout plan'));
    await tester.pumpAndSettle();
    expect(openedId, 't-2');

    await tester.tap(find.byTooltip('Chat history'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Clear all'),
      150,
      scrollable: find.descendant(
        of: find.byType(ListView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Clear'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear'));
    await tester.pumpAndSettle();
    expect(clearedAll, isTrue);
  });

  testWidgets(
    'result card shows all macros inline and compacts repeated sets',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(393, 852));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = _Controller(
        AgentState(
          items: [
            AgentItem(
              role: 'tool',
              operationId: 'food-1',
              result: {
                'status': 'completed',
                'card': {
                  'title': 'Added · Breakfast',
                  'rows': [
                    {'label': 'Oatmeal with Milk', 'value': '250 g'},
                    {'label': 'Calories', 'value': '310 kcal'},
                    {'label': 'Protein', 'value': '11.5 g'},
                    {'label': 'Fat', 'value': '6.2 g'},
                    {'label': 'Carbs', 'value': '51.4 g'},
                  ],
                },
              },
            ),
            AgentItem(
              role: 'tool',
              operationId: 'prog-1',
              result: {
                'status': 'awaiting_confirmation',
                'action_label': 'Create program',
                'card': {
                  'title': 'New program · Full Body',
                  'rows': [
                    {'label': 'Days', 'value': 'Mon, Wed, Fri'},
                    {
                      'label': 'Barbell Bench Press',
                      'value': '8 reps / 8 reps / 8 reps',
                    },
                  ],
                },
              },
            ),
          ],
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            agentSuggestionsProvider.overrideWith((ref) async => <String>[]),
            activeProfileProvider.overrideWith(_FixtureProfile.new),
            aiSettingsProvider.overrideWith(
              () => _FixtureAiSettings(_configuredSettings),
            ),
            agentControllerProvider.overrideWith(() => controller),
          ],
          child: MaterialApp(
            theme: FormaTheme.dark,
            home: const Scaffold(
              body: Align(
                alignment: Alignment.bottomCenter,
                child: AssistantSheet(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('310 kcal'), findsOneWidget);
      expect(find.text('11.5 g'), findsOneWidget);
      expect(find.text('6.2 g'), findsOneWidget);
      expect(find.text('51.4 g'), findsOneWidget);
      expect(find.text('3 × 8 reps'), findsOneWidget);
      expect(find.text('Create program'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test('markdownSafePrefix keeps markdown balanced and never splits surrogates', () {
    const sample =
        'Added **cottage cheese and milk** and `120 g` [source](https://example.invalid/item) 💪\n> Quote';
    for (var len = 0; len <= sample.length; len++) {
      final cut = markdownSafePrefix(sample, len);
      expect('**'.allMatches(cut).length.isEven, isTrue);
      expect('`'.allMatches(cut).length.isEven, isTrue);
      expect(RegExp(r'\*\*[^*\n]* \*\*').hasMatch(cut), isFalse);
      expect(RegExp(r'`[^`\n]* `').hasMatch(cut), isFalse);
      expect(RegExp(r'(?:^|\n)>\s*$').hasMatch(cut), isFalse);
      expect(RegExp(r'\[[^\]]+\]\([^)\n]*$').hasMatch(cut), isFalse);
      expect(() => cut.runes.toList(), returnsNormally);
    }
    expect(markdownSafePrefix(sample, sample.length), sample);
  });

  testWidgets('agent activity stages render cleanly at 320px and 200% text', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = _Controller(
      AgentState(busy: true, activity: AgentActivity.webSearch),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          agentSuggestionsProvider.overrideWith((ref) async => <String>[]),
          activeProfileProvider.overrideWith(_FixtureProfile.new),
          aiSettingsProvider.overrideWith(
            () => _FixtureAiSettings(_configuredSettings),
          ),
          agentControllerProvider.overrideWith(() => controller),
        ],
        child: MaterialApp(
          theme: FormaTheme.dark,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: const Size(320, 640),
              textScaler: const TextScaler.linear(2),
              disableAnimations: true,
            ),
            child: child!,
          ),
          home: const Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: AssistantSheet(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(AgentActivityInputBar), findsOneWidget);
    expect(find.text('Searching online...'), findsOneWidget);

    for (final stage in AgentActivity.values) {
      controller.emit(AgentState(busy: true, activity: stage));
      await tester.pumpAndSettle();
      expect(find.text(stage.label), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });
}
