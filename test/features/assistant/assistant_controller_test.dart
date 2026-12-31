import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:forma/app/local_storage.dart';
import 'package:forma/core/database/app_database.dart' hide LocalProfile;
import 'package:forma/core/diagnostics/app_diagnostics.dart';
import 'package:forma/core/profile/local_profile_provider.dart';
import 'package:forma/core/time/clock.dart';
import 'package:forma/features/assistant/application/ai_settings_provider.dart';
import 'package:forma/features/assistant/application/assistant_provider.dart';
import 'package:forma/features/assistant/data/ai_settings_store.dart';
import 'package:forma/features/assistant/data/assistant_history_store.dart';
import 'package:forma/features/assistant/data/assistant_tools.dart';
import 'package:forma/features/assistant/data/byok_agent_api.dart';
import 'package:forma/features/assistant/data/food_web_search.dart';
import 'package:forma/features/assistant/domain/assistant.dart';
import 'package:forma/features/nutrition/data/food_store.dart';
import 'package:forma/features/nutrition/data/nutrition_diary_store.dart';
import 'package:forma/features/nutrition/domain/food_product.dart';
import 'package:forma/features/workouts/data/exercise_catalog.dart';
import 'package:forma/features/workouts/data/workout_store.dart';

import '../../support/test_helpers.dart';

void main() {
  late Directory dir;
  late AppDatabase db;
  late ProviderContainer container;
  late AssistantTools tools;
  late HttpServer server;
  late ByokAgentApi agentApi;
  late AiSettingsStore settingsStore;
  late Future<void> Function(HttpRequest) handle;
  late List<List<dynamic>> histories;
  final clock = FixedClock();
  late SequenceIds ids;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('forma_agent_byok_');
    db = AppDatabase(NativeDatabase(File('${dir.path}/db.sqlite')));
    ids = SequenceIds();
    await db
        .into(db.localProfiles)
        .insert(
          LocalProfilesCompanion.insert(
            id: localProfileId,
            createdAt: clock.timestampUtc(),
            updatedAt: clock.timestampUtc(),
          ),
        );
    final foods = FoodStore(db, clock, ids, localProfileId);
    final nutrition = NutritionDiaryStore(db, clock, ids);
    await foods.save(
      FoodProduct(
        id: 'food',
        name: 'Cottage Cheese',
        accountId: localProfileId,
        nutrientsPer100g: FoodNutrients(energyMkcal: 121000, proteinMg: 16000),
      ),
      expectedRevision: 0,
    );
    tools = AssistantTools(
      db: db,
      clock: clock,
      ids: ids,
      accountId: localProfileId,
      foods: foods,
      nutrition: nutrition,
      workouts: WorkoutStore(
        db,
        clock,
        ids,
        ExerciseCatalog.decode(
          File('assets/exercises/catalog.json').readAsStringSync(),
        ),
      ),
      zoneId: 'UTC',
      offsetMinutes: 0,
    );
    histories = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((r) async {
      try {
        await handle(r);
      } finally {
        await r.response.close();
      }
    });
    settingsStore = AiSettingsStore(storage: MemoryKeyValueStore());
    final settings = AiSettings(
      providerPreset: AiProviderPreset.custom,
      baseUrl: 'http://127.0.0.1:${server.port}/v1',
      model: 'llama3.2',
      apiKey: '',
    );
    await settingsStore.save(settings);
    agentApi = ByokAgentApi(readSettings: () => settings);

    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        aiSettingsStoreProvider.overrideWithValue(settingsStore),
        assistantToolsProvider.overrideWith((ref) async => tools),
        agentApiProvider.overrideWithValue(agentApi),
        clockProvider.overrideWithValue(clock),
        idGeneratorProvider.overrideWithValue(ids),
      ],
    );
    await container.read(activeProfileProvider.future);
    await container.read(aiSettingsProvider.future);
    container.read(agentControllerProvider);
  });

  tearDown(() async {
    container.dispose();
    agentApi.close();
    await server.close(force: true);
    await db.close();
    await dir.delete(recursive: true);
  });

  Future<List<dynamic>> read(HttpRequest request) async {
    final body = jsonDecode(
      await utf8.decoder.bind(request).join(),
    ) as Map<String, dynamic>;
    final messages = (body['messages'] as List<dynamic>)
        .where((m) => (m as Map)['role'] != 'system')
        .toList();
    histories.add(messages);
    return messages;
  }

  void reply(HttpRequest request, Map<String, dynamic> message) {
    request.response.headers.contentType = ContentType.json;
    request.response.write(
      jsonEncode({
        'choices': [
          {'message': message},
        ],
      }),
    );
  }

  test('no model or tools are called before data sharing consent', () async {
    await container.read(agentControllerProvider.notifier).send('My day');
    expect(histories, isEmpty);
    expect(container.read(agentControllerProvider).items, isEmpty);
    expect(
      container.read(agentControllerProvider).error,
      const AgentFailure('consent_required').message,
    );
    expect(await db.select(db.assistantOperations).get(), isEmpty);
  });

  test('photo remains attached without consent; model cannot add food directly; image survives retry', () async {
    final c = container.read(agentControllerProvider.notifier);
    var n = 0;
    handle = (request) async {
      final messages = await read(request);
      n++;
      final userContent = messages.first['content'] as List;
      expect(
        userContent[1]['image_url']['url'],
        startsWith('data:image/png;base64,'),
      );
      if (n == 1) {
        reply(request, {
          'role': 'assistant',
          'tool_calls': [
            {
              'id': 'unsafe-photo-add',
              'type': 'function',
              'function': {
                'name': 'add_food',
                'arguments': jsonEncode({
                  'product_id': 'food',
                  'grams': 100,
                  'date': '2026-11-03',
                  'meal': 'lunch',
                }),
              },
            },
          ],
        });
      } else if (n == 2) {
        expect(
          jsonDecode(messages.last['content'] as String)['status'],
          'error',
        );
        request.response.statusCode = 503;
        request.response.write('{}');
      } else {
        expect(messages, histories[1]);
        reply(request, {
          'role': 'assistant',
          'content': 'Review the items before saving.',
        });
      }
    };
    c.attachPhoto(AgentPhoto(Uint8List.fromList([1, 2, 3]), 'image/png'));
    await c.send();
    expect(container.read(agentControllerProvider).photo, isNotNull);
    expect(n, 0);

    await container.read(aiConsentProvider.notifier).grant();
    await c.send();
    expect(container.read(agentControllerProvider).retryable, isTrue);
    expect(
      container.read(agentControllerProvider).items.first.photo,
      isNotNull,
    );
    expect((await tools.nutrition.loadDay('2026-11-03')).entries, isEmpty);

    await c.retry();
    expect(container.read(agentControllerProvider).error, isNull);
    expect((await tools.nutrition.loadDay('2026-11-03')).entries, isEmpty);
  });

  test(
    'photo confirmation remains local when final model reply is lost',
    () async {
      await container.read(aiConsentProvider.notifier).grant();
      var n = 0;
      handle = (request) async {
        await read(request);
        n++;
        if (n == 1) {
          reply(request, {
            'role': 'assistant',
            'tool_calls': [
              {
                'id': 'photo-preview',
                'type': 'function',
                'function': {
                  'name': 'preview_photo_food',
                  'arguments': jsonEncode({
                    'date': '2026-11-03',
                    'meal': 'snack',
                    'items': [
                      {
                        'name': 'Cottage Cheese',
                        'product_id': 'food',
                        'grams': 100,
                      },
                    ],
                  }),
                },
              },
            ],
          });
        } else {
          request.response.statusCode = 503;
          request.response.write('{}');
        }
      };
      final c = container.read(agentControllerProvider.notifier);
      c.attachPhoto(AgentPhoto(Uint8List.fromList([1, 2, 3]), 'image/png'));
      await c.send();
      final state = container.read(agentControllerProvider);
      expect(state.retryable, isTrue);
      final preview = state.items.lastWhere(
        (i) => i.result?['photo_food'] != null,
      );
      await c.updatePhoto(preview.operationId!, {
        'date': '2026-11-03',
        'meal': 'dinner',
        'items': [
          {'name': 'Cottage Cheese', 'product_id': 'food', 'grams': 150},
        ],
      });
      await c.confirm(preview.operationId!, true);
      await c.confirm(preview.operationId!, true);
      expect(container.read(agentControllerProvider).error, isNull);
      expect(n, 2);
      expect(
        (await tools.nutrition.loadDay('2026-11-03')).entries.single.grams,
        150,
      );
    },
  );

  test('HTTP loss after local food commit retries continuation without duplicating tool', () async {
    await container.read(aiConsentProvider.notifier).grant();
    var n = 0;
    handle = (request) async {
      final messages = await read(request);
      n++;
      if (n == 1) {
        reply(request, {
          'role': 'assistant',
          'content': 'Premature text',
          'tool_calls': [
            {
              'id': 'food-call',
              'type': 'function',
              'function': {
                'name': 'add_food',
                'arguments': jsonEncode({
                  'product_id': 'food',
                  'grams': 200,
                  'date': '2026-11-03',
                  'meal': 'lunch',
                }),
              },
            },
          ],
        });
      } else if (n == 2) {
        request.response.statusCode = 503;
        request.response.write('{}');
      } else {
        expect(messages.last['role'], 'tool');
        expect(messages.last['tool_call_id'], 'food-call');
        expect(messages.where((m) => m['role'] == 'user').length, 1);
        expect(messages.last['content'], isNot(contains('_snapshot')));
        reply(request, {
          'role': 'assistant',
          'content': 'Added. Totals updated.',
        });
      }
    };
    final c = container.read(agentControllerProvider.notifier);
    await c.send('Add 200 g cottage cheese to lunch');
    expect(container.read(agentControllerProvider).retryable, isTrue);
    expect(
      container
          .read(agentControllerProvider)
          .items
          .where((i) => i.role == 'assistant'),
      isEmpty,
    );
    expect((await tools.nutrition.loadDay('2026-11-03')).entries.length, 1);
    c.draft('Next question');
    await c.retry();
    expect(container.read(agentControllerProvider).error, isNull);
    expect(container.read(agentControllerProvider).draft, 'Next question');
    expect(
      container.read(agentControllerProvider).items.last.text,
      'Added. Totals updated.',
    );
    expect((await tools.nutrition.loadDay('2026-11-03')).entries.length, 1);
    expect(histories[1], histories[2]);
  });

  test('threads persist locally with photos, strip stale media on next turn, and coalesce action notes', () async {
    await container.read(aiConsentProvider.notifier).grant();
    var step = 0;
    handle = (request) async {
      final messages = await read(request);
      step++;
      if (step == 1) {
        reply(request, {
          'role': 'assistant',
          'reasoning_content': 'internal trace',
          'tool_calls': [
            {
              'id': 'preview-1',
              'type': 'function',
              'function': {
                'name': 'preview_photo_food',
                'arguments': jsonEncode({
                  'date': '2026-11-03',
                  'meal': 'snack',
                  'items': [
                    {
                      'name': 'Cottage Cheese',
                      'product_id': 'food',
                      'grams': 150,
                    },
                  ],
                }),
              },
            },
          ],
        });
      } else if (step == 2) {
        reply(request, {
          'role': 'assistant',
          'content': 'Prepared cottage cheese.',
        });
      } else {
        expect(messages.first['content'], isA<String>());
        expect(
          messages
              .where((m) => m['role'] == 'assistant')
              .any(
                (m) => (m as Map<Object?, Object?>).containsKey(
                  'reasoning_content',
                ),
              ),
          isFalse,
        );
        expect(
          messages.last['content'],
          contains('Result of my button tap in the app'),
        );
        reply(request, {'role': 'assistant', 'content': 'Enjoy your meal!'});
      }
    };
    final c = container.read(agentControllerProvider.notifier);
    c.attachPhoto(AgentPhoto(Uint8List.fromList([1, 2, 3, 4]), 'image/png'));
    await c.send('Log this photo');
    final preview = container
        .read(agentControllerProvider)
        .items
        .lastWhere((i) => i.operationId != null);
    await c.confirm(preview.operationId!, true);

    final store = await container.read(assistantHistoryStoreProvider.future);
    final savedList = await store.watchThreads().first;
    expect(savedList, hasLength(1));
    final threadId = savedList.single.id;
    expect(savedList.single.title, 'Log this photo');

    c.startNewThread();
    expect(container.read(agentControllerProvider).items, isEmpty);
    await c.openThread(threadId);
    final reopened = container.read(agentControllerProvider);
    expect(reopened.threadId, threadId);
    expect(reopened.items.first.photo?.bytes, [1, 2, 3, 4]);

    await c.send('Thanks!');
    expect(
      container.read(agentControllerProvider).items.last.text,
      'Enjoy your meal!',
    );
  });

  test('invalid_api_key surfaces without retry and long dialogs compact cleanly', () async {
    await container.read(aiConsentProvider.notifier).grant();
    final hugeMessages = <AgentMessage>[
      for (var i = 0; i < 65; i++) ...[
        AgentMessage(role: 'user', content: 'Question $i'),
        AgentMessage(
          role: 'assistant',
          content: '',
          calls: [
            AgentCall(
              id: 'call-$i',
              name: 'search_exercises',
              arguments: '{"query":"core"}',
            ),
          ],
        ),
        AgentMessage(
          role: 'tool',
          toolCallId: 'call-$i',
          content:
              '{"exercises":${jsonEncode(List.generate(30, (j) => {'key': 'k$j', 'name': 'Exercise $j'}))}}',
        ),
        AgentMessage(role: 'assistant', content: 'Answer $i'),
      ],
      AgentMessage(role: 'user', content: 'Latest question'),
    ];
    final wire = buildWireMessages(hugeMessages);
    expect(wire.first.role, 'user');
    expect(wire.last.content, 'Latest question');
    expect(wire.length, lessThanOrEqualTo(180));

    handle = (request) async {
      await read(request);
      request.response.statusCode = 401;
      request.response.write('{"error":{"message":"invalid key"}}');
    };
    await container.read(agentControllerProvider.notifier).send('Hello');
    final state = container.read(agentControllerProvider);
    expect(state.retryable, isFalse);
    expect(state.error, const AgentFailure('invalid_api_key').message);
  });

  test('unified web_search_food enforces maxSearchesPerTurn even when batched with search_food', () async {
    await container.read(aiConsentProvider.notifier).grant();
    var searchCalls = 0;
    final webSearch = FoodWebSearchClient(
      httpHandler:
          ({required method, required uri, required headers, body}) async {
            searchCalls++;
            return FoodSearchHttpResponse(
              statusCode: 200,
              body: jsonEncode({
                'products': [
                  {
                    'product_name': 'Greek Yogurt',
                    'nutriments': {'energy-kcal_100g': 73},
                  },
                ],
              }),
            );
          },
    );
    final scoped = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        aiSettingsStoreProvider.overrideWithValue(settingsStore),
        assistantToolsProvider.overrideWith((ref) async => tools),
        agentApiProvider.overrideWithValue(agentApi),
        foodWebSearchClientProvider.overrideWithValue(webSearch),
        clockProvider.overrideWithValue(clock),
        idGeneratorProvider.overrideWithValue(ids),
      ],
    );
    addTearDown(scoped.dispose);
    await scoped.read(activeProfileProvider.future);
    await scoped.read(aiSettingsProvider.future);

    var round = 0;
    handle = (request) async {
      round++;
      await read(request);
      request.response.headers.contentType = ContentType.json;
      if (round == 1) {
        request.response.write(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'role': 'assistant',
                  'content': null,
                  'tool_calls': [
                    {
                      'id': 'sf-1',
                      'type': 'function',
                      'function': {
                        'name': 'search_food',
                        'arguments': '{"query":"cottage"}',
                      },
                    },
                    {
                      'id': 'ws-1',
                      'type': 'function',
                      'function': {
                        'name': 'web_search_food',
                        'arguments': '{"query":"yogurt 1"}',
                      },
                    },
                    {
                      'id': 'ws-2',
                      'type': 'function',
                      'function': {
                        'name': 'web_search_food',
                        'arguments': '{"query":"yogurt 2"}',
                      },
                    },
                    {
                      'id': 'ws-3',
                      'type': 'function',
                      'function': {
                        'name': 'web_search_food',
                        'arguments': '{"query":"yogurt 3"}',
                      },
                    },
                  ],
                },
              },
            ],
          }),
        );
      } else {
        request.response.write(
          jsonEncode({
            'choices': [
              {
                'message': {'role': 'assistant', 'content': 'Done checking.'},
              },
            ],
          }),
        );
      }
    };

    await scoped
        .read(agentControllerProvider.notifier)
        .send('Check cottage cheese and yogurts');

    expect(searchCalls, FoodWebSearchClient.maxSearchesPerTurn);
    expect(histories, hasLength(2));
    final secondMsgs = histories.last.cast<Map<String, dynamic>>();
    final ws3 = secondMsgs.firstWhere((m) => m['tool_call_id'] == 'ws-3');
    expect(ws3['content'], contains('search_limit_reached'));
  });

  test('AppDiagnostics never logs toolReason, food names, or provider error detail', () async {
    AppDiagnostics.instance.clear();
    await container.read(aiConsentProvider.notifier).grant();
    var round = 0;
    handle = (request) async {
      round++;
      await read(request);
      request.response.headers.contentType = ContentType.json;
      if (round == 1) {
        request.response.write(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'role': 'assistant',
                  'content': null,
                  'tool_calls': [
                    {
                      'id': 'add-bad',
                      'type': 'function',
                      'function': {
                        'name': 'add_food',
                        'arguments': '{"product_id":"secret-oatmeal-pii","grams":100,"date":"2026-11-01","meal":"lunch"}',
                      },
                    },
                  ],
                },
              },
            ],
          }),
        );
      } else {
        request.response.statusCode = 400;
        request.response.write(
          '{"error":{"message":"user prompt echoed: sensitive diary note"}}',
        );
      }
    };

    await container
        .read(agentControllerProvider.notifier)
        .send('Log my private food');

    final exported = AppDiagnostics.instance.exportText();
    expect(exported, isNot(contains('secret-oatmeal-pii')));
    expect(exported, isNot(contains('sensitive diary note')));
    expect(exported, contains('tool_failed'));
    expect(exported, contains('turn_failed'));
    expect(
      container.read(agentControllerProvider).error,
      contains('sensitive diary note'),
    );
  });
}
