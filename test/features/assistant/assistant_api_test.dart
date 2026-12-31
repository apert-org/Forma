import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/assistant/data/assistant_http.dart';
import 'package:forma/features/assistant/data/byok_agent_api.dart';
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

  test('ByokAgentApi returns tool calls in a single round and synthesizes missing call IDs', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));

    var round = 0;
    server.listen((request) async {
      round++;
      await request.drain<void>();
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'choices': [
            {
              'message': {
                'role': 'assistant',
                'content': null,
                'tool_calls': [
                  {
                    'type': 'function',
                    'function': {
                      'name': 'web_search_food',
                      'arguments': '{"query":"greek yogurt 2%"}',
                    },
                  },
                  {
                    'id': '',
                    'type': 'function',
                    'function': {
                      'name': 'search_food',
                      'arguments': '{"query":"yogurt"}',
                    },
                  },
                ],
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
        baseUrl: 'http://127.0.0.1:${server.port}/v1',
        model: 'llama3.2',
        webSearchEnabled: true,
      ),
    );
    addTearDown(api.close);

    final reply = await api.turn('2026-12-31', [
      AgentMessage(role: 'user', content: 'Calories in Greek yogurt 2%?'),
    ]);

    expect(round, 1);
    expect(reply.calls, hasLength(2));
    expect(reply.calls[0].name, 'web_search_food');
    expect(reply.calls[0].id, isNotEmpty);
    expect(reply.calls[1].name, 'search_food');
    expect(reply.calls[1].id, isNotEmpty);
    expect(reply.calls[0].id, isNot(reply.calls[1].id));
  });

  test('ByokAgentApi maps unconfigured, auth, rate limit, 404 detail, and malformed responses', () async {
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
        providerPreset: AiProviderPreset.custom,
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
      (404, '{"error":{"message":"model missing"}}', 'assistant_unavailable'),
      (400, '{"error":{"message":["non-string"]}}', 'invalid_request'),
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

    status = 404;
    body = '{"error":{"message":"model \'bad-name\' not found"}}';
    await expectLater(
      ollamaApi.turn('2026-12-31', [
        AgentMessage(role: 'user', content: 'Test'),
      ]),
      throwsA(
        isA<AgentFailure>().having(
          (e) => e.userMessage,
          'userMessage',
          contains('bad-name'),
        ),
      ),
    );
  });

  group('testAiProviderConnection HTTP probes', () {
    test('succeeds on GET /models 200 and falls back to POST /chat/completions on 404', () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      var modelsStatus = 200;
      var chatStatus = 200;
      final seenRequests = <String>[];
      server.listen((request) async {
        seenRequests.add('${request.method} ${request.uri.path}');
        await request.drain<void>();
        request.response.statusCode = request.uri.path.endsWith('/models')
            ? modelsStatus
            : chatStatus;
        request.response.write('{}');
        await request.response.close();
      });

      final settings = AiSettings(
        providerPreset: AiProviderPreset.custom,
        baseUrl: 'http://127.0.0.1:${server.port}/v1',
        model: 'llama3.2',
      );

      final okModels = await testAiProviderConnection(settings);
      expect(okModels.ok, isTrue);
      expect(okModels.latencyMs, isNotNull);
      expect(seenRequests, ['GET /v1/models']);

      seenRequests.clear();
      modelsStatus = 404;
      chatStatus = 200;
      final okFallback = await testAiProviderConnection(settings);
      expect(okFallback.ok, isTrue);
      expect(seenRequests, ['GET /v1/models', 'POST /v1/chat/completions']);

      seenRequests.clear();
      modelsStatus = 401;
      final badAuth = await testAiProviderConnection(settings);
      expect(badAuth.ok, isFalse);
      expect(badAuth.message, contains('API key'));
      expect(seenRequests, ['GET /v1/models']);
    });
  });
}
