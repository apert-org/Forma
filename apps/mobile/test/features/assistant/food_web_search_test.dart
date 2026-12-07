import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:forma/features/assistant/data/food_web_search.dart';
import 'package:forma/features/assistant/domain/ai_settings.dart';

void main() {
  test('uses DeepSeek native search when configured for api.deepseek.com', () async {
    final calls = <Uri>[];
    String? seenAuth;
    final client = FoodWebSearchClient(
      httpHandler:
          ({required method, required uri, required headers, body}) async {
            calls.add(uri);
            seenAuth = headers['authorization'];
            final req = jsonDecode(body!) as Map<String, dynamic>;
            expect(req['query'], 'greek yogurt 2% nutrition');
            expect(req['count'], 5);
            expect(req['need_content'], false);
            return FoodSearchHttpResponse(
              statusCode: 200,
              body: jsonEncode({
                'results': [
                  {
                    'title': 'Greek Yogurt 2%',
                    'site_name': 'USDA FoodData Central',
                    'url': 'https://fdc.nal.usda.gov/food/123',
                    'summary':
                        '73 kcal, 10 g protein, 2 g fat, 3.6 g carbs per 100g',
                    'authority': 5,
                    'rerank_score': 0.94,
                  },
                  {
                    'title': 'Bad URL entry',
                    'url': 'javascript:alert(1)',
                    'snippet': 'Fallback snippet text',
                  },
                ],
              }),
            );
          },
    );

    const settings = AiSettings(
      providerPreset: AiProviderPreset.deepseek,
      baseUrl: 'https://api.deepseek.com/v1',
      model: 'deepseek-chat',
      apiKey: 'sk-ds-test',
    );
    final raw = await client.search(
      settings,
      jsonEncode({'query': 'greek yogurt 2% nutrition'}),
    );
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    expect(calls.single.host, 'api.deepseek.com');
    expect(calls.single.path, '/v1/tools/search');
    expect(seenAuth, 'Bearer sk-ds-test');
    expect(decoded['status'], 'ok');
    expect(decoded['source'], 'deepseek');
    expect(decoded['untrusted_web_data'], isTrue);
    final results = decoded['results'] as List;
    expect(results, hasLength(2));
    expect(results[0]['title'], 'Greek Yogurt 2%');
    expect(results[0]['site_name'], 'USDA FoodData Central');
    expect(results[1]['summary'], 'Fallback snippet text');
    expect(results[1].containsKey('url'), isFalse);
  });

  test(
    'falls back to Open Food Facts when DeepSeek search fails or returns empty',
    () async {
      final hosts = <String>[];
      final client = FoodWebSearchClient(
        httpHandler:
            ({required method, required uri, required headers, body}) async {
              hosts.add(uri.host);
              if (uri.host == 'api.deepseek.com') {
                return const FoodSearchHttpResponse(
                  statusCode: 503,
                  body: '{}',
                );
              }
              expect(uri.host, 'world.openfoodfacts.org');
              expect(uri.queryParameters['search_terms'], 'rolled oats');
              return FoodSearchHttpResponse(
                statusCode: 200,
                body: jsonEncode({
                  'products': [
                    {
                      'product_name': 'Organic Rolled Oats',
                      'brands': 'Example Oats Co',
                      'serving_size': '40 g',
                      'quantity': '500 g',
                      'url': 'https://world.openfoodfacts.org/product/12345',
                      'nutriments': {
                        'energy-kcal_100g': 389,
                        'proteins_100g': 16.9,
                        'fat_100g': '6,9',
                        'carbohydrates_100g': null,
                      },
                    },
                    {'product_name': ''},
                  ],
                }),
              );
            },
      );

      const settings = AiSettings(
        providerPreset: AiProviderPreset.deepseek,
        baseUrl: 'https://api.deepseek.com/v1',
        model: 'deepseek-chat',
        apiKey: 'sk-ds-test',
      );
      final raw = await client.search(
        settings,
        jsonEncode({'query': 'rolled oats'}),
      );
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      expect(hosts, ['api.deepseek.com', 'world.openfoodfacts.org']);
      expect(decoded['status'], 'ok');
      expect(decoded['source'], 'open_food_facts');
      final results = decoded['results'] as List;
      expect(results, hasLength(1));
      final item = results.single as Map<String, dynamic>;
      expect(item['product_name'], 'Organic Rolled Oats');
      expect(item['brands'], 'Example Oats Co');
      expect(item['per_100g']['energy_kcal'], 389.0);
      expect(item['per_100g']['protein_g'], 16.9);
      expect(item['per_100g']['fat_g'], 6.9);
      expect(item['per_100g']['carbs_g'], isNull);
    },
  );

  test('queries Open Food Facts directly for local Ollama and rejects invalid arguments', () async {
    final hosts = <String>[];
    final client = FoodWebSearchClient(
      httpHandler:
          ({required method, required uri, required headers, body}) async {
            hosts.add(uri.host);
            return const FoodSearchHttpResponse(
              statusCode: 200,
              body: '{"products":[]}',
            );
          },
    );

    const ollama = AiSettings(
      providerPreset: AiProviderPreset.ollama,
      baseUrl: 'http://localhost:11434/v1',
      model: 'llama3.2',
    );
    expect(
      await client.search(ollama, '{"query":""}'),
      '{"status":"invalid_arguments"}',
    );
    expect(
      await client.search(ollama, '{"unknown":true}'),
      '{"status":"invalid_arguments"}',
    );
    expect(hosts, isEmpty);

    final raw = await client.search(ollama, '{"query":"almonds"}');
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    expect(hosts, ['world.openfoodfacts.org']);
    expect(decoded['status'], 'ok');
    expect(decoded['source'], 'open_food_facts');
  });
}
