import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/assistant/data/assistant_api.dart';
import 'package:forma/features/assistant/data/food_web_search.dart';
import 'package:forma/features/assistant/domain/ai_settings.dart';
import 'package:forma/features/assistant/domain/assistant.dart';

void main() {
  test('ByokAgentApi sends OpenAI-compatible payload with system prompt, tools, and inline image', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    Map<String, dynamic>? seenPayload;
    String? seenAuth;
    String? seenPath;

    server.listen((request) async {
      seenPath = request.uri.path;
      seenAuth = request.headers.value(HttpHeaders.authorizationHeader);
      final body = await utf8.decoder.bind(request).join();
      seenPayload = jsonDecode(body) as Map<String, dynamic>;
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'choices': [
            {
              'message': {
                'role': 'assistant',
                'content': 'Looks like a bowl of oatmeal.',
              },
            },
          ],
        }),
      );
      await request.response.close();
    });

    final api = ByokAgentApi(
      readSettings: () => AiSettings(
        providerPreset: AiProviderPreset.custom,
        baseUrl: 'http://127.0.0.1:${server.port}/v1/',
        model: 'test-vision-model',
        apiKey: 'sk-local-test',
        webSearchEnabled: true,
      ),
    );
    addTearDown(api.close);

    final reply = await api.turn('2026-12-31', [
      AgentMessage(
        role: 'user',
        content: 'What is in this photo?',
        image: 'data:image/png;base64,iVBORw0KGgo=',
      ),
    ]);

    expect(reply.content, 'Looks like a bowl of oatmeal.');
    expect(seenPath, '/v1/chat/completions');
    expect(seenAuth, 'Bearer sk-local-test');
    expect(seenPayload!['model'], 'test-vision-model');
    expect(seenPayload!['tool_choice'], 'auto');

    final messages = seenPayload!['messages'] as List;
    expect(messages.first['role'], 'system');
    expect(messages.first['content'], contains('2026-12-31'));
    expect(messages.first['content'], contains('Open Food Facts'));

    final userContent = messages[1]['content'] as List;
    expect(userContent[0]['type'], 'text');
    expect(userContent[1]['type'], 'image_url');
    expect(
      userContent[1]['image_url']['url'],
      'data:image/png;base64,iVBORw0KGgo=',
    );

    final toolNames = (seenPayload!['tools'] as List)
        .map((t) => (t as Map)['function']['name'])
        .toList();
    expect(toolNames, contains('web_search_food'));
    expect(toolNames, contains('preview_program'));
    expect(toolNames, contains('preview_photo_food'));
  });

  test('ByokAgentApi executes web_search_food loop internally and reports webSearch activity', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    var round = 0;
    Map<String, dynamic>? secondRequest;
    server.listen((request) async {
      round++;
      final body = await utf8.decoder.bind(request).join();
      final decoded = jsonDecode(body) as Map<String, dynamic>;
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
                      'id': 'search-1',
                      'type': 'function',
                      'function': {
                        'name': 'web_search_food',
                        'arguments': '{"query":"greek yogurt 2%"}',
                      },
                    },
                  ],
                },
              },
            ],
          }),
        );
      } else {
        secondRequest = decoded;
        request.response.write(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'role': 'assistant',
                  'content': 'Found it on Open Food Facts: 73 kcal per 100 g.',
                },
              },
            ],
          }),
        );
      }
      await request.response.close();
    });

    final webSearch = FoodWebSearchClient(
      httpHandler:
          ({required method, required uri, required headers, body}) async =>
              FoodSearchHttpResponse(
                statusCode: 200,
                body: jsonEncode({
                  'products': [
                    {
                      'product_name': 'Greek Yogurt 2%',
                      'nutriments': {
                        'energy-kcal_100g': 73,
                        'proteins_100g': 10,
                      },
                    },
                  ],
                }),
              ),
    );

    final api = ByokAgentApi(
      readSettings: () => AiSettings(
        providerPreset: AiProviderPreset.ollama,
        baseUrl: 'http://127.0.0.1:${server.port}/v1',
        model: 'llama3.2',
        webSearchEnabled: true,
      ),
      webSearchClient: webSearch,
    );
    addTearDown(api.close);

    final activities = <AgentActivity>[];
    final reply = await api.turn('2026-12-31', [
      AgentMessage(role: 'user', content: 'Calories in Greek yogurt 2%?'),
    ], onActivity: activities.add);

    expect(round, 2);
    expect(activities, contains(AgentActivity.webSearch));
    expect(activities, contains(AgentActivity.writing));
    expect(reply.content, contains('73 kcal'));

    final secondMessages = secondRequest!['messages'] as List;
    final toolMsg = secondMessages.last as Map<String, dynamic>;
    expect(toolMsg['role'], 'tool');
    expect(toolMsg['tool_call_id'], 'search-1');
    final toolJson =
        jsonDecode(toolMsg['content'] as String) as Map<String, dynamic>;
    expect(toolJson['source'], 'open_food_facts');
  });

  test(
    'ByokAgentApi maps unconfigured, auth, rate limit, and malformed responses',
    () async {
      final unconfigured = ByokAgentApi(
        readSettings: () => const AiSettings(apiKey: ''),
      );
      addTearDown(unconfigured.close);
      await expectLater(
        unconfigured.turn('2026-12-31', [
          AgentMessage(role: 'user', content: 'Hello'),
        ]),
        throwsA(
          isA<AgentFailure>().having((e) => e.code, 'code', 'not_configured'),
        ),
      );

      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      var status = 401;
      var body = '{"error":{"message":"invalid key"}}';
      String? seenAuth;
      server.listen((request) async {
        seenAuth = request.headers.value(HttpHeaders.authorizationHeader);
        await request.drain<void>();
        request.response.statusCode = status;
        request.response.write(body);
        await request.response.close();
      });

      final ollamaApi = ByokAgentApi(
        readSettings: () => AiSettings(
          providerPreset: AiProviderPreset.ollama,
          baseUrl: 'http://127.0.0.1:${server.port}/v1',
          model: 'llama3.2',
          apiKey: '',
        ),
      );
      addTearDown(ollamaApi.close);

      for (final (code, payload, expected) in [
        (401, '{"error":{"message":"bad key"}}', 'invalid_api_key'),
        (403, '{"error":{"message":"forbidden"}}', 'invalid_api_key'),
        (429, '{"error":{"message":"rate limit"}}', 'provider_limited'),
        (503, '{}', 'assistant_unavailable'),
        (200, 'not json', 'invalid_response'),
        (200, '{"choices":[]}', 'invalid_response'),
      ]) {
        status = code;
        body = payload;
        await expectLater(
          ollamaApi.turn('2026-12-31', [
            AgentMessage(role: 'user', content: 'Test'),
          ]),
          throwsA(isA<AgentFailure>().having((e) => e.code, 'code', expected)),
        );
        expect(seenAuth, isNull);
      }
    },
  );
}
